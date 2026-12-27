shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
// oak = photographed oak: luminance detail, roughness, tangent normal X and Y.
uniform sampler2D oak:repeat_enable,filter_linear_mipmap_anisotropic;
// Cached perspective render of the actual courtyard geometry; only the window samples it.
uniform sampler2D city_view:source_color,repeat_disable,filter_linear;
uniform vec3 portal_eye;
uniform vec3 portal_right;
uniform vec3 portal_up;
uniform vec3 portal_forward;
uniform vec2 portal_tan;
uniform float relit=1.;
uniform vec2 one_position;
uniform int mode;
uniform float night=0.;
varying vec3 p;
varying vec3 axis;
#include "res://atelier_room_contact.gdshaderinc"
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=abs(mat3(MODEL_MATRIX)*NORMAL);
}
float contact(vec2 q,vec2 extent){
 vec2 d=max(abs(q)-extent,vec2(0.));
 return exp(-dot(d,d)*38.);
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec2 q=axis.y>.65?p.xz:(axis.z>axis.x?p.xy:p.zy);
 vec3 tex=texture(grain,q*.51).rgb;
 float outside=0.;
 vec3 view_color=vec3(0.);
 float id=floor(UV.x+.5);
 vec3 c=COLOR.rgb;
 if(OUTPUT_IS_SRGB)c=pow(max(vec3(.00001),c),vec3(.4545));
 
 float wear=tex.r*.68+tex.g*.32;
 float gray=dot(c,vec3(.30,.58,.12));
 if(id==2.){
  c=mix(c,mode==1?vec3(.46,.51,.68):vec3(.77,.78,.70),.58);
  wear*=.85;
 }
 if(id==1.)c=mix(c,vec3(gray*1.14,gray*.91,gray*.83),.39);
 if(id==3.&&p.y<.03&&p.x>-1.71&&p.x<.9){
  c=c.b<.30?vec3(.125,.34,.34):vec3(.29,.49,.42);
  if(gray>.49)c=vec3(.88,.71,.46);
  c*=.77+.34*gray;
 }
 if(id==3.&&p.y>.66&&p.z< -1.78&&p.x<-.6 && c.r>c.g*1.3)c=vec3(.76,.52,.36);
 if(id==3.&&p.y<.70&&p.x< -1.72&&c.b>c.r)c=vec3(.19,.42,.45);
 
 float rough=.73;
 if(id==1.){
  // Align the scan along each piece, not one global projection across every plank.
  bool floor_piece=p.y<.033 && axis.y>.65;
  vec2 uvw=axis.y>.65?vec2(p.z,p.x):(axis.z>axis.x?vec2(p.y,p.x):vec2(p.y,p.z));
  if(!floor_piece && axis.y<=.65 && p.y>.15 && (p.x<-2.56 && p.z>.55))uvw=uvw.yx;
  float board=floor((p.z+2.2)*5.);
  uvw=uvw*vec2(1.36,.79)+(floor_piece?vec2(fract(board*.618),fract(board*.432)):vec2(.127,.36));
  vec4 wood=texture(oak,uvw);
  c*=.47+1.02*wood.r;
  c=mix(c,vec3(gray)*vec3(1.08,.99,.92),.10);
  rough=clamp(.33+.60*wood.g,.47,.83);
  vec3 a=axis.y>.65?vec3(0.,0.,1.):vec3(0.,1.,0.);
  vec3 b=(axis.y>.65||axis.z>axis.x)?vec3(1.,0.,0.):vec3(0.,0.,1.);
  vec3 perturb=a*(wood.b-.5)+b*(wood.a-.5);
  NORMAL=normalize(NORMAL+.27*mat3(VIEW_MATRIX)*perturb);
 }else if(id==2.){
  // Continuous limewash and a gentle plaster tooth instead of binary 'peeling' noise.
  float cloud=texture(grain,q*.34).g;
  c*=.943+.074*cloud+.042*tex.r;
  c=mix(c,vec3(.64,.595,.52),.09*(1.-smoothstep(.0,.68,p.y)));
  rough=.91;
 }else if(id==3.){
  c*=.92+.085*texture(grain,q*.87).r+.04*tex.g;
  rough=.95;
 }else if(id==4.){
  
  if(p.z < -2.29){
   // All surfaces belonging to the legacy skyline resolve to the same physical
   // glass plane. Only pixels of the pane can show the external 3D world.
   outside=1.;
   vec3 ray=-normalize(mat3(INV_VIEW_MATRIX)*VIEW);
   vec3 pane=p+ray*((-2.335-p.z)/min(-.05,ray.z));
   vec3 delta=pane-portal_eye;
   float depth=max(.01,dot(delta,portal_forward));
   vec2 ndc=vec2(dot(delta,portal_right),dot(delta,portal_up))/(depth*max(portal_tan,vec2(.001)));
   vec2 sky_uv=vec2(.5+.5*ndc.x,.5-.5*ndc.y);
   view_color=texture(city_view,clamp(sky_uv,vec2(.001),vec2(.999))).rgb;
  }else{
   vec2 co=vec2((p.x+.421)/.402,(p.y-.805)/.238);
   c=vec3(.055,.108,.18);
   if(co.y>.39 && co.x<.67)c=mix(vec3(.97,.53,.38),vec3(.32,.43,.83),co.y);
   if(co.x>.68 && mod(co.y*9.,1.)>.3)c=vec3(.21,.36,.41);
   if(co.y<.37 && co.y>.1 && fract(co.y*11.)>.18)c=fract(co.x*5.)>.07?vec3(.18,.72,.69):vec3(.044,.12,.24);
   EMISSION=c;
  }
 
  c*=.3;
 }else if(id==7. || id==8.){
  // Velvet/stitched welts use smooth macro naps; no aliased per-pixel thread glitter.
  rough=id==7.?.9:.78;
  float broad=texture(grain,q*1.3).b;
  c*=.91+.12*broad;
  float rim=pow(clamp(1.-dot(normalize(NORMAL),normalize(VIEW)),0.,1.),3.);
  c+=c*.10*rim;
 }else if(id==9.){
  rough=.45; METALLIC=.46;
 }else if(id==5.){
  rough=.27;
  METALLIC=.42;
 }else if(id==6.){
  EMISSION=vec3(1.,.63,.27)*(night+1.);
 }else{c*=.93+.09*tex.g+.045*tex.r;}
 float wall=min(3.31-abs(p.x),p.z+2.21);
 c*=.77+.23*smoothstep(.0,.46,wall);
 if(p.y<.035){
  float ao=contact(p.xz-vec2(-2.51,-.82),vec2(.51,.88));
  ao+=contact(p.xz-vec2(-.2,-1.8),vec2(.58,.12))*.6;
  ao+=contact(p.xz-vec2(2.,-1.85),vec2(1.31,.35));
  ao+=contact(p.xz-vec2(-2.86,1.22),vec2(.33,.53));
  ao+=contact(p.xz-one_position,vec2(.085,.033));
  c*=1.-min(.58,.45*ao);
 }
 float light=smoothstep(-2.24,-1.95,p.z)*(1.-smoothstep(-.25,1.65,p.z));
 float sun=1.-smoothstep(.73,1.07,abs(p.x+1.75-(p.z+2.2)*.47));
 c*=vec3(1.)+vec3(.34,.26,.14)*light*sun*(1.-night);
 
 if(p.y<.03){
   vec2 offset=p.xz-one_position;
   float ao=exp(-dot(offset*vec2(4.,6.),offset*vec2(4.,6.)));
   float soft=exp(-dot((offset-vec2(.21,-.19))*vec2(2.4,2.1),(offset-vec2(.21,-.19))*vec2(2.4,2.1)));
   c*=1.-.33*ao-.20*soft;
  }
 float sunpath=p.x+1.6-.64*(p.z+2.25)+.14*p.y;
 float cast=(1.-smoothstep(.8,1.04,abs(sunpath)))*smoothstep(-2.22,-1.88,p.z);
 cast*=.30+.7*smoothstep(.02,.095,abs(abs(sunpath)-.33));
 cast*=.35+.65*smoothstep(.08,.27,abs(p.z+.23+p.y*.46));
 float spot=exp(-length((p-vec3(-.57,1.12,-1.91))*vec3(1.6,1.6,1.3))*1.6);
 vec3 before_spill=EMISSION;
 if(mode==0){
   c*=vec3(.85,.91,.95);
   EMISSION+=vec3(.97,.56,.27)*cast*.25*c+spot*vec3(.46,.20,.10);
   EMISSION+=vec3(.16,.085,.023)*exp(-length(p-vec3(-1.72,1.54,-2.16))*.94);
 }else if(mode==1){
   float kitchen=smoothstep(.15,.83,p.x);
   c*=mix(vec3(.86,.80,.95),vec3(.41,.5,.6),kitchen);
   float glow=exp(-length(p-vec3(.15,1.36,-2.12))*1.7);
   EMISSION+=spot*vec3(.69,.26,.068)+glow*vec3(.0,.32,.38);
   EMISSION+=vec3(.33,.096,.17)*exp(-length(p-vec3(-1.74,1.21,-2.06))*1.42);
 }else{
   c=mix(c,vec3(gray)*vec3(.91,.97,.99),.10);
   if(p.x>.97&&p.z>-.25)c*=vec3(.63,.77,.81);
   if(p.x>.55&&p.z<-.21)c*=vec3(.86,.94,.9);
   EMISSION+=vec3(.94,.62,.34)*cast*.21*c;
 }
 // Baked legacy 'light' was emitted by nonsources; production uses real lamps.
 EMISSION=mix(EMISSION,before_spill+(EMISSION-before_spill)*.27,relit);
 if(p.y<.035){
  // A chair/bed support contact fades over a few centimetres, distinct from broad occlusion.
  vec2 near_leg=abs(abs(p.xz-vec2(-.267,-1.053))-vec2(.202,.188));
  float under=exp(-dot(near_leg,near_leg)*95.);
  c*=1.-.18*under;
 }
 if(p.y<.035)c*=room_support_occlusion(p.xz);
 ALBEDO=c*.91;
 if(outside>.5){ALBEDO=vec3(0.);EMISSION=view_color;rough=1.;SPECULAR=0.;}

 
 ROUGHNESS=rough;
}
