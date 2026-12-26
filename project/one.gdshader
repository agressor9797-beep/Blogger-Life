shader_type spatial;
#include "res://sunset_rim54.gdshaderinc"
global uniform float atelier_texture_bias;
render_mode cull_disabled;
#include "res://hosiery.gdshaderinc"
uniform sampler2D tex: source_color,filter_linear_mipmap;
uniform sampler2D norm: hint_normal,filter_linear_mipmap;
uniform sampler2D roughmap:filter_linear_mipmap;
uniform sampler2D skin_visibility:hint_default_white,repeat_disable,filter_linear_mipmap;
uniform sampler2D dermis:repeat_enable,filter_linear_mipmap;
uniform int kind;
uniform bool ivory=false;
uniform bool court=false;
uniform bool chunky=false;
uniform bool denim=false;
uniform bool long_jeans=false;
uniform bool under_coat=false;
uniform bool base_upper=false;
uniform bool base_lower=false;
uniform bool satin_bottom=false;
uniform vec3 tint:source_color;
uniform vec3 tips:source_color;
uniform vec3 iris:source_color;
uniform vec4 locks;
uniform float density;
uniform float face_width;
uniform int style;
uniform float length_delta;
uniform vec3 guide[66];
uniform vec4 garment;
uniform float pink_hood_depth=0.;
uniform mat4 head_in_chest;
uniform mat4 chest_pose;
varying vec3 pos;
float bell(float x){return exp(-x*x);}

vec3 strand(float lane,float row){
 int a=int(floor(lane))*6+min(4,int(floor(row)));
 float v=row-float(min(4,int(floor(row))));
 return mix(mix(guide[a],guide[a+1],v),mix(guide[a+6],guide[a+7],v),fract(lane));
}

vec3 garment_contact(vec3 p,bool front){
 float y=p.y;
 float width=1.-smoothstep(garment.z-.015,garment.z+.046,abs(p.x));
 float active_area=width*smoothstep(.98,1.09,y)*(1.-smoothstep(1.39,1.47,y));
 float shoulder=smoothstep(.085,.15,abs(p.x))*width*smoothstep(1.235,1.34,y)*(1.-smoothstep(1.365,1.43,y));
 if(front){
  float limit=mix(garment.y,.026,smoothstep(1.265,1.408,y));
  limit*=1.-.52*smoothstep(.105,.18,abs(p.x));
  p.z=mix(p.z,max(p.z,max(limit+.007,shoulder*(.063+max(0.,garment.z-.21)))),active_area);
 }else{
  float depth=mix(garment.w,garment.x,smoothstep(1.15,1.29,y))-.05*smoothstep(1.36,1.46,y);
  p.z=mix(p.z,min(p.z,-max(depth+.008,shoulder*.128)),active_area);
 }
 if(pink_hood_depth>0.){
  float x=abs(p.x);
  if(front){
   float collar=smoothstep(.075,.098,x)*(1.-smoothstep(.12,.15,x))*smoothstep(1.30,1.34,y)*(1.-smoothstep(1.40,1.44,y));
   p.z+=collar*max(0.,(.086+.8*(pink_hood_depth-.181))-p.z);
  }else{
   float hood=(1.-smoothstep(.065,.115,x))*smoothstep(1.17,1.22,y)*(1.-smoothstep(1.34,1.40,y));
   p.z-=hood*max(0.,p.z+pink_hood_depth+.006);
  }
 }
 return p;
}

void vertex(){
 pos=VERTEX;
 if(kind==1){
  bool extra=UV2.x>1.;
  float y=extra?pos.y:UV2.y;
  bool front=pos.z>-.018;
  float u=clamp((1.49-y)/(front?.186:.38),0.,1.);
  float lane=clamp(3.+3.*UV2.x/(.126+.054*sin(u*PI*.82)),0.,5.9999);
  if(front){
   float side=smoothstep(.065,.105,abs(pos.x));
   lane=pos.x<0.?7.+.9999*(1.-side):9.+.9999*side;
  }
  float fall=1.-smoothstep(1.13,1.56,y);
  VERTEX.x*=(1.+face_width*smoothstep(1.435,1.51,y))*(1.+locks.x+fall*density);
  VERTEX.z+=locks.x*pos.z;
  if(extra){
   u=UV2.y;
   lane=3.;
   if(style==1)VERTEX.y+=u*u*length_delta;
  }else{
   VERTEX.y+=fall*length_delta*((style==1 || style==4) && !front?0.:1.);
   if(!front && (style==1 || style==4))u=0.;
  }
  if(extra && style==4)u=0.;
  vec3 bend=strand(lane,u*5.)*smoothstep(0.,.20,u);
  VERTEX+=bend;
  vec3 p=(head_in_chest*vec4(VERTEX,1.)).xyz;
  if(u>0.)p=garment_contact(p,front);
  VERTEX=(chest_pose*vec4(p,1.)).xyz;
  mat3 frame=mat3(chest_pose)*mat3(head_in_chest);
  // Rotate the shading frame along the bent centreline.
  vec3 slope=(strand(lane,max(0.,u*5.-.5))-strand(lane,min(5.,u*5.+.5)))
    *smoothstep(0.,.35,u)/(front?.0372:.076);
  slope=clamp(slope,vec3(-.55),vec3(.55));
  NORMAL=normalize(frame*vec3(NORMAL.x,NORMAL.y-dot(NORMAL,slope),NORMAL.z));
  TANGENT=normalize(frame*(TANGENT+slope*TANGENT.y));
  BINORMAL=normalize(frame*(BINORMAL+slope*BINORMAL.y));
 }
 window55=vec4(0.);
 if(room_rim54>.001 && kind==0)window55=sample_window55((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,mat3(VIEW_MATRIX));
}
uniform bool portrait=false;
uniform bool bath_towel_cover=false;
uniform sampler2D eye_uv:filter_linear,repeat_disable;
uniform vec4 look;

vec3 sample_face(vec2 p,vec2 fallback,vec2 ddx,vec2 ddy){
 vec2 uv=texture(eye_uv,(p+vec2(100.5,-9.5))/vec2(200.,80.)).rg;
 return textureGrad(tex,uv.x<.05?fallback:uv,ddx,ddy).rgb;
}
vec3 expression_color(vec3 base,vec2 p,vec2 original,vec2 ddx,vec2 ddy){
 float x=abs(p.x);
 float y=p.y;
 if(y>15. && y<72. && x>12. && x<96.){
  float d=(x-50.)/31.;
  float blink=look.z;
  // Keep the eye globe/painted iris stationary while the lids travel over it.
  // Source #62 warped its UVs vertically to 6% and squeezed the iris on a blink.
  // Eyebrows and the original face outline are outside this local correction.
  float coverage=smoothstep(15.,24.,x)*(1.-smoothstep(80.,88.,x));
  float zone=coverage*smoothstep(18.,26.,y)*(1.-smoothstep(63.,67.,y));
  float sy=y;
  vec2 q=p;
  vec3 color=base;
  float inside=1.-smoothstep(.82,1.,length(vec2(d,(sy-41.)/13.)));
  vec2 moved=q-look.xy*inside;
  vec3 shifted=sample_face(moved,original,ddx,ddy);
  color=mix(color,shifted,inside*smoothstep(.01,.2,length(look.xy)));

  // Catchlights follow the pupil and close with the lid.
  vec2 pupil=vec2(abs(moved.x)-48.,moved.y-40.);
  float opening=inside*(1.-smoothstep(.15,.83,blink));
  float iris_mask=opening*(1.-smoothstep(12.,16.,length(pupil)));
  vec2 glint=vec2(pupil.x*sign(p.x),pupil.y);
  // Soft rectangular sky reflection, filtered as the face recedes.
  float pixel65=clamp(fwidth(p.y),.4,4.);
  vec2 pane65=abs(glint-vec2(-4.3,3.8));
  float reflection=.93*(1.-smoothstep(.64,2.2+pixel65*.38,length(pane65*vec2(.88,1.))));
  reflection+=.18*bell(length(pane65)/3.7);
  reflection+=.48*(1.-smoothstep(.15,1.35,length(glint-vec2(4.,-2.))));
  float radius=length(pupil);
  float limbus=smoothstep(8.5,11.8,radius)*(1.-smoothstep(11.8,14.,radius));
  color*=1.-.26*opening*limbus;
  color+=vec3(.11,.076,.042)*iris_mask*bell((radius-8.)/2.5)*smoothstep(0.,6.,-pupil.y);
  // Radial detail follows the painted pupil, with a smooth fade at gameplay scale.
  float ring65=iris_mask*smoothstep(4.,7.,radius)*(1.-smoothstep(10.,13.,radius));
  float strand65=0.;
  if(ring65>.001 && pixel65<1.8){
   float angle65=atan(pupil.y,pupil.x);
   strand65=(.5*sin(29.*angle65+radius*.33)+.5*sin(43.*angle65-radius*.17))*(1.-smoothstep(.55,1.8,pixel65));
  }
  color*=1.-.17*iris_mask*smoothstep(-1.,8.,pupil.y);
  color+=ring65*mix(vec3(.092,.055,.022),iris*.115,.54)*(.75+.28*strand65);
  color*=1.-.30*iris_mask*(1.-smoothstep(3.2,5.6,radius));
  color+=iris_mask*(vec3(.086,.048,.024)*bell((pupil.y+6.)/3.)+.10*iris*bell((radius-10.)/1.5)*smoothstep(1.,8.,-pupil.y));
  // Preserve luminance of the authored amber gradient when choosing a new hue.
  if(min(iris.r,min(iris.g,iris.b))<.99){
   float level65=dot(color,vec3(.45,.44,.11));
   vec3 dye65=iris/max(.01,max(iris.r,max(iris.g,iris.b)));
   color=mix(color,level65*(.22+1.23*dye65),opening*(1.-smoothstep(13.,17.,radius)));
  }
  color+=iris_mask*vec3(.98,.96,.89)*reflection;
  float liner=1.-smoothstep(.3,1.5,abs(sy-(51.-7.*d*d+1.6*d)));
  color=mix(color,vec3(.031,.009,.007),liner*coverage*.10*(1.-blink));
  // Bounds measured in the original face UV lookup, not a circle chosen
  // from the iris. At x=56 mm the painted upper/lower lashes are at 61/26 mm.
  float ed=(x-55.6)/30.8;
  float arch=sqrt(max(0.,1.-ed*ed));
  float roof=44.5+17.2*arch+2.*ed;
  float floor_y=44.5-18.1*arch+2.*ed;
  float closed=43.4-9.4*arch+1.6*ed;
  float aa=clamp(fwidth(p.y)*.65,.45,1.3);
  float fold=1.-smoothstep(.0,2.4,abs(y-roof-3.4));
  color*=1.-.03*fold*arch;
  if(blink>.001 && abs(ed)<1.07){
   float upper=mix(roof,closed,blink);
   float lower=mix(floor_y,closed,blink);
   // y=69 and y=18 lie outside both painted lashes, pupils and eyebrows.
   // Source sampling *on* the upper edge creates brown vertical lash streaks.
   vec3 skin_top=sample_face(vec2(p.x,69.),original,ddx,ddy);
   vec3 skin_bottom=sample_face(vec2(p.x,18.),original,ddx,ddy);
   float upper_fill=smoothstep(upper-aa,upper+aa,y)*(1.-smoothstep(roof+2.,roof+7.,y));
   float lower_fill=(1.-smoothstep(lower-aa,lower+aa,y))*smoothstep(floor_y-5.,floor_y-1.,y);
   float strength=smoothstep(.002,.20,blink)*(1.-smoothstep(.95,1.08,abs(ed)));
   vec3 lid=mix(skin_bottom,skin_top,smoothstep(floor_y,roof,y));
   float subtone=1.-.08*(1.-smoothstep(0.,5.,abs(y-upper)));
   color=mix(color,lid*subtone,strength*max(upper_fill,lower_fill));
   float lash=(1.-smoothstep(.16,1.0+aa,abs(y-upper)))*smoothstep(.0,.48,arch);
   color=mix(color,vec3(.09,.036,.022),lash*strength*.85);
  }
  return mix(base,color,zone);
 }
 return base;
}
void fragment(){
 // Body rest-space clipping is limited to the part under the opaque wrap.
 // Head, shoulder caps, arms and lower legs are not affected.
 if(bath_towel_cover && kind==0 && !portrait && UV2.x<.201 && UV2.y>.705 && UV2.y<1.292)discard;
 if(kind==0 && !portrait && chunky && UV2.y<.103)discard;
 if(kind==0 && long_jeans && !portrait && UV2.y>.158 && UV2.y<1.028)discard;
 if(kind==0 && denim && !portrait && UV2.y>.855 && UV2.y<1.028) discard;
 vec3 c=texture(tex,UV,atelier_texture_bias).rgb;
 // One's neutral albedo, normal and roughness atlases are shared by every outfit.
 if(kind==0 && !portrait){
  // Keep the subtle warm flush on elbows and knees tied to the rest mesh.
  float joint=bell((UV2.y-.515)/.042)+bell((UV2.x-.35)/.044)*smoothstep(1.24,1.30,UV2.y);
  c*=vec3(1.+.014*joint,1.-.028*joint,1.-.021*joint);
 }
 vec2 atlas_dx=dFdx(UV),atlas_dy=dFdy(UV);
 if(portrait && pos.z>.04)c=expression_color(c,UV2,UV,atlas_dx,atlas_dy);
 vec3 k=tint;
 if(kind==1){
  // Suppress desaturated streaks baked into the rear UV islands.
  float streak=(1.-smoothstep(.055,.122,c.r-c.b))*smoothstep(.265,.405,c.b);
  c=mix(c,vec3(.395,.275,.232),streak*(1.-smoothstep(-.085,-.04,pos.z)));
  // Soften the mirrored crown and fill isolated black texels at the fringe.
  c=max(c,vec3(.31,.18,.125)*smoothstep(1.60,1.64,pos.y));
  c*=1.+.12*smoothstep(1.693,1.72,pos.y)*bell(pos.x/.0028);
  float gradient=1.-smoothstep(1.15,1.56,UV2.y);
  if(style==1 || style==4)gradient*=.13;
  if(UV2.x>1.){
   gradient=smoothstep(.04,.94,UV.y);
   if(style==1 && UV.y<.14)gradient=0.;
   float thread=cos(UV.x*75.+UV.y*2.);
   c=vec3(.397,.276,.226)*(.90+.09*thread+.07*sin(UV2.x*89.));
   if(style==1 && UV.y>.103 && UV.y<.143)c*=.32;
  }
  // Retain original pigment at white, compensate the warm base for dyed ends.
  vec3 pigment=tips/max(vec3(.48),vec3(.69,.51,.48));
  k=mix(k,pigment,locks.w*gradient);
  k*=1.-locks.z*smoothstep(1.57,1.74,pos.y);
 }
 float lip=0.;
 float nail=0.;
 if(kind==0 && portrait && pos.z>.045){
  vec2 p=vec2(abs(UV2.x),UV2.y);
  // Exclude the open eye from skin dye. Fade the mask as the lid descends.
  float socket65=length((p-vec2(52.,42.))/vec2(30.,15.));
  k=mix(k,vec3(1.),(1.-smoothstep(.72,1.08,socket65))*(1.-smoothstep(.0,.68,look.z)));
  float cheek=bell((p.x-62.)/24.)*bell((p.y-12.)/12.);
  // Preserve the painted identity, but keep local flush from looking like two opaque circles.
  c=mix(c,c*vec3(1.025,.90,.89),cheek*.14);
  float side=bell((p.x-62.)/28.)*bell((p.y-10.)/24.);
  // Broad cheek warmth tapers off before the lower lash and the jaw.
  float flush65=side*(1.-smoothstep(17.,25.,p.y));
  c*=vec3(1.+.046*flush65,1.-.019*flush65,1.-.008*flush65);

  float cupid=bell((abs(p.x)-5.)/4.);
  // Separate upper vermilion and rounded lower lip in facial rest coordinates.
  float span65=1.-smoothstep(11.,21.,p.x);
  float seam65=p.y+23.-1.25*smoothstep(6.,19.,p.x);
  float upper65=bell((seam65-1.6-1.4*cupid)/2.65)*span65;
  float lower65=bell((seam65+3.1)/3.25)*bell(p.x/13.7);
  lip=clamp(upper65+lower65,0.,1.);
  c=mix(c,vec3(.64,.185,.21),.61*upper65);
  c=mix(c,vec3(.86,.344,.355),.69*lower65);
  c*=1.-.29*bell(p.x/16.)*bell(seam65/.92);
  c+=vec3(.15,.11,.095)*bell((seam65+3.3)/.93)*bell((p.x-5.)/5.);
  float brow=bell((p.y-70.+.007*(p.x-47.)*(p.x-47.))/5.)*bell((p.x-48.)/29.);
  c*=1.-brow*.24;
 }else if(kind==0 && abs(pos.x)>.64){
  vec2 q=vec2(abs(pos.x),-pos.z)*1000.;
  float t=length((q-vec2(719.,43.))/vec2(7.,4.5));
  t=min(t,length((q-vec2(726.,63.))/vec2(7.,4.8)));
  t=min(t,length((q-vec2(718.,85.))/vec2(6.5,4.4)));
  t=min(t,length((q-vec2(699.,102.))/vec2(5.,3.8)));
  t=min(t,length((q-vec2(666.,17.))/vec2(6.,4.)));
  nail=(1.-smoothstep(.76,1.,t))*smoothstep(1.318,1.327,pos.y+.029*(1.-smoothstep(20.,32.,q.y)));
  c=mix(c,vec3(.81,.42,.38),nail*.67);
 }else if(kind==1){
  float fiber=pos.x*1620.+sin(pos.y*32.+pos.x*16.)*4.+pos.z*98.;
  c*=1.+(.041*sin(fiber)+.026*sin(fiber*1.72))*(1.-smoothstep(.85,3.,fwidth(fiber)));
  c*=.81+.19*smoothstep(1.15,1.47,pos.y);
 }
 float canvas=1.-smoothstep(.07,.34,dot(c,vec3(.30,.55,.15)));
 if(ivory){float luma=dot(c,vec3(.3,.55,.15)); c=mix(vec3(.48,.49,.52),vec3(.91,.89,.84),sqrt(luma)); c*=.81+.19*smoothstep(.0,.06,pos.y);}
 if(court)c=mix(c,vec3(.041,.074,.138)*(.85+.4*c.r),canvas*smoothstep(.018,.034,pos.y));
 c*=k;
 // Real fitted undergarments leave the underlying body intact.
 if(under_coat && UV2.y>1.19 && UV2.x>.147 && UV2.x<.545) {if(kind==2) discard; c=vec3(.019,.017,.024);}
 vec3 hose=vec3(0.0);
 if(kind==0 && !portrait && hosiery_mode!=0 && UV2.y<1.055){
  vec3 bind_p=vec3(UV2.x,UV2.y,COLOR.r-.5);
  hose=hosiery_mode==3 ? hose_nylon_layer(bind_p,VERTEX) : hose_layer(bind_p);
  c=hose_albedo(c,hose,clamp(dot(NORMAL,VIEW),0.0,1.0));
 }
 ALBEDO=c;
 // The old white shoe boosted baked normals to 112%: leather pores read as gravel.
 NORMAL_MAP_DEPTH=kind==4?.27:(kind==1?.32:(kind>=2?.44:.66));
 if(kind>=2){
  float white_peak=max(c.r,max(c.g,c.b));
  ALBEDO*=1.-.14*smoothstep(OUTPUT_IS_SRGB?.68:.43,1.,white_peak);
 }
 if(portrait)NORMAL_MAP_DEPTH*=1.-look.z* smoothstep(20.,30.,UV2.y)*(1.-smoothstep(58.,73.,UV2.y))*smoothstep(15.,26.,abs(UV2.x));
 SPECULAR=kind>=2?.16:(kind==1?.135:.285+.22*lip+.14*nail);
 NORMAL_MAP=texture(norm,UV,atelier_texture_bias).rgb;
 if(kind==1 && UV2.x>1.)NORMAL_MAP_DEPTH=0.;
 ROUGHNESS=clamp(texture(roughmap,UV,atelier_texture_bias).g,kind>=2?.72:(kind==1?.67:.51),.95);
 if(kind==2 || kind==3){
  // UV-locked jersey loops and a broader diagonal weave on running shorts.
  vec2 threads66=UV*(kind==2?vec2(355.,276.):vec2(215.,162.));
  if(kind==3)threads66.x+=.43*threads66.y;
  vec2 footprint66=fwidth(threads66);
  vec2 visible66=vec2(1.)-smoothstep(vec2(.15),vec2(.5),footprint66);
  vec2 yarn66=cos(6.283185*threads66)*visible66;
  float grain66=.84*yarn66.x+.16*yarn66.y;
  float edge66=1.-clamp(dot(NORMAL,VIEW),0.,1.);
  ALBEDO*=1.+grain66*(kind==2?.064:.052);
  if(kind==3)ALBEDO+=vec3(.034,.036,.042)*(1.-smoothstep(.0,.18,max(c.r,max(c.g,c.b))));
  NORMAL_MAP.rg+=.052*yarn66;
  ROUGHNESS=clamp(ROUGHNESS-.043*grain66-(kind==3?.115:.02),.58,.91);
  SPECULAR=kind==2?.18:.24;
  RIM=(kind==2?.085:.056)*(.6+.4*edge66);RIM_TINT=.72;
 }
 if(kind==0){
  // Preserve eye highlights/expressions and local sebaceous variation, without a
  // single shiny varnish over cheeks, jaw, shoulders and legs.
  vec2 f=vec2(abs(UV2.x),UV2.y);
  float tzone=0.;float eye=0.;
  if(portrait && pos.z>.04){
   tzone=.65*bell(f.x/18.)*bell((f.y-18.)/30.)+.40*bell(f.x/42.)*bell((f.y-76.)/19.);
   eye=(1.-smoothstep(.78,1.,length((f-vec2(49.,41.))/vec2(34.,13.))))*(1.-look.z);
  }
  float local=texture(roughmap,UV,atelier_texture_bias).g;
  // Fine pore slopes carry no screen-space noise. The rest-space atlas is
  // mipmapped, vanishes naturally at a distance and excludes eyes and hosiery.
  vec3 detail=texture(dermis,UV*(portrait?8.:18.),atelier_texture_bias).rgb;
  float bare=(1.-eye)*(1.-lip)*(1.-nail)*(1.-hose.r);
  NORMAL_MAP.rg+=(detail.rg-.5)*(portrait?.16:.23)*bare;
  ALBEDO*=1.+.032*(detail.b-.5)*bare;
  ROUGHNESS=clamp(.58+.23*local-.105*tzone-.22*eye-.16*lip+.052*(detail.b-.5)*bare,.39,.83);
  SPECULAR=.19+.088*tzone+.19*eye+.065*lip;
  ROUGHNESS-=.048*tzone+.054*eye;
  // AO is ray-traced in the undeformed model, with neutral lighting and
  // WITHOUT wardrobe/hair. The maps contain short/medium visibility and
  // thin tissue. Attenuate indirect light, not the painted skin colour.
  vec3 visibility=texture(skin_visibility,UV).rgb;
  float cavity=1.-(.35*visibility.r+.65*visibility.g);
  AO=1.-.69*cavity*bare;
  AO_LIGHT_AFFECT=.16;
  BACKLIGHT=ALBEDO*vec3(.155,.061,.038)*visibility.b*bare;
  // Low-energy bounce attenuated in creases, and at the ankle seam.
  float fade65=portrait?1.:smoothstep(.11,.29,UV2.y);
  float sky65=clamp(.52+.48*dot(NORMAL,VIEW_MATRIX[1].xyz),0.,1.);
  EMISSION+=ALBEDO*vec3(.169,.128,.116)*bare*fade65*(1.-cavity)*(.54+.46*sky65);
  SPECULAR*=1.-.19*cavity*bare;
  NORMAL_MAP_DEPTH*=1.-.27*eye;
  // Subtle warmth in lit skin, with low energy transport only at soft edges.
  // Keep ligature, iris and stocking regions out of that response.
  float tissue=(1.-eye)*(1.-lip)*(1.-nail)*(1.-hose.r);
  float grazing=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.);
  ALBEDO*=vec3(1.+.018*tissue*grazing,1.-.016*tissue*grazing,1.-.023*tissue*grazing);
  if(room_rim54>.001){
   EMISSION+=room_rim54*tissue*skin_window55(ALBEDO,NORMAL,VIEW,VIEW_MATRIX[1].xyz,window55);
  }
 }
 ROUGHNESS=mix(ROUGHNESS,.42,nail);
 ROUGHNESS=mix(ROUGHNESS,.32,lip);
 SPECULAR=mix(SPECULAR,.26,max(lip,nail));
 // Broad, quiet nylon highlights instead of skin gloss; unchanged for earlier garments.
 ROUGHNESS=mix(ROUGHNESS,hosiery_mode==3?(.71+.012*hose.b):.77,hose.r);
 SPECULAR=mix(SPECULAR,hosiery_mode==3?.218:.215,hose.r);
 NORMAL_MAP_DEPTH*=1.-.34*hose.r;
}
