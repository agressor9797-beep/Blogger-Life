shader_type spatial;
#include "res://sunset_rim54.gdshaderinc"
global uniform float atelier_texture_bias;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
render_mode cull_disabled, sss_mode_skin;
#else
render_mode cull_disabled;
#endif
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
#include "res://lock_shadow91.gdshaderinc"
uniform sampler2D wardrobe91:filter_nearest,repeat_disable;
uniform bool body_table91=false;
uniform vec4 outfit91a;
uniform vec4 outfit91b;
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
 contact91=0.;
 if(kind==0 || kind==2)contact91=lock_shadow91(VERTEX);
 // Only the skinned body receives the two four-channel tables. Shoes,
 // portrait and extra foot meshes have different vertex numbering.
 if(body_table91){
  ivec2 at=ivec2(VERTEX_ID%256,VERTEX_ID/256);
  vec4 a=texelFetch(wardrobe91,at,0);
  at.y+=textureSize(wardrobe91,0).y/2;
  vec4 b=texelFetch(wardrobe91,at,0);
  contact91=min(1.25,contact91+.87*max(dot(a,outfit91a),dot(b,outfit91b)));
 }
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
// All eye detail is anchored in neutral facial millimetres. Fade subpixel
// strokes before their spacing drops below one display pixel.
float lash91(vec2 p,vec2 root,vec2 axis,float width,float aa){
 vec2 d=p-root;
 float t=clamp(dot(d,axis)/dot(axis,axis),0.,1.);
 vec2 curve=axis*t+vec2(-.38,-.72)*(4.*t*(1.-t));
 float r=width*(1.-.94*t);
 return (1.-smoothstep(max(.0,r-aa),r+aa,length(d-curve)))*(1.-t*t);
}
float lashes91(vec2 p,float blink,float pixel){
 float aa=clamp(.65*pixel,.25,.95);
 float value=0.;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 // Anchor each fan to the outside of the painted liner. Vary length and
 // angle per root so they disappear naturally below pixel resolution.
 for(int i=0;i<10;i++){
  float f=float(i)/9.;
  float x=51.3+25.*f+.37*sin(2.4*float(i));
  float d=(x-55.6)/30.8;
  float arch=sqrt(max(.0,1.-d*d));
  float y=mix(42.85+17.1*arch+2.*d-2.*f*f,43.4-9.4*arch+1.6*d,blink);
  float sweep=sin(2.6*float(i));
  vec2 axis=vec2(2.1+5.8*f+.5*sweep,mix(9.05-f*2.3+1.11*sweep,-3.3+2.1*f,smoothstep(.28,.87,blink)));
  value=max(value,lash91(p,vec2(x,y),axis,.49+.28*f,aa));
 }
#else
 // Six tapered fans along the existing upper lash line. The outer
 // corners stay anchored as the arc sweeps down during a blink.
 for(int i=0;i<6;i++){
  float f=float(i)/5.;
  float x=54.+f*23.+.52*sin(float(i)*2.6);
  float d=(x-55.6)/30.8;
  float arch=sqrt(max(.0,1.-d*d));
  float y=mix(42.4+16.1*arch+.5*d,43.4-9.4*arch+1.6*d,blink);
  // Blend from the painted edge to the mobile lid, never below it.
  y+=smoothstep(.0,.22,blink)*(1.-blink)*(2.1+1.1*arch+1.5*d);
  vec2 axis=vec2(2.7+f*7.2,mix(10.2-2.7*f,-3.6+f*2.,smoothstep(.30,.86,blink)));
  value=max(value,lash91(p,vec2(x,y),axis,.63+.35*f,aa));
 }
#endif
 return value;
}
vec3 brows91(vec3 base,vec2 p,float pixel){
 // Follow the painted arch, retaining the original outline and symmetry.
 float s=(p.x-23.)/61.;
 float y=p.y-(80.8-.005*(p.x-48.)*(p.x-48.));
 float hair=smoothstep(.0,.15,s)*(1.-smoothstep(.72,1.04,s));
 float stroke=p.x*3.5-y*mix(1.05,5.4,s)+1.2*sin(1.62*p.x+.32*y);
 float comb=sin(stroke)+.44*sin(stroke*1.41+1.3);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 float pigment=1.-smoothstep(.07,.22,base.g);
#else
 float pigment=1.-smoothstep(.24,.50,base.g);
#endif
 float edge=1.-smoothstep(2.2,4.6,abs(y));
 float clarity=1.-smoothstep(.47,1.08,pixel);
 vec3 dye=base*vec3(.69,.81,.97)+vec3(.027,.020,.017);
 dye+=vec3(.112,.081,.066)*(1.-hair);
 dye*=1.+clarity*(.093*comb+.076*sin(y*3.-p.x*.37));
 return mix(base,dye,pigment*edge);
}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
// Millimetres in the neutral portrait. The same lid boundaries are used
// for the corneal reflection, diffuse shadow and the travelling eyelash.
float aperture94(vec2 f,float blink,float pixel){
 float t=(f.x-55.6)/30.8;
 float arch=sqrt(max(0.,1.-t*t));
 float closed=43.4-9.4*arch+1.6*t;
 // Limit reflections to the inside of the liner, not its outer arc.
 float u=(f.x-53.6)/22.0;
 float globe=sqrt(max(0.,1.-u*u));
 float hi=min(42.4+12.1*globe,mix(44.5+17.2*arch+2.*t,closed,blink)-1.);
 float lo=max(42.4-15.6*globe,mix(44.5-18.1*arch+2.*t,closed,blink)+.5);
 float aa=max(.6,pixel);
 // At either corner the two arcs coincide. Clip in both axes or the
 // filter produces a half-covered horizontal line beyond the corner.
 float edge=min(min(hi-f.y,f.y-lo),22.-abs(f.x-53.6));
 return smoothstep(-aa,aa,edge)*(1.-smoothstep(.77,.96,blink));
}

// Keep the amber palette and the editor dyes, but separate pigment behind
// the cornea from reflections. The atlas already includes a baked white
// catchlight, so suppress the old centre before adding a real specular lobe.
vec3 iris94(vec3 source,vec2 g,vec2 facing,float pixel){
 float radius=length(g);
 vec2 inner=g+clamp(facing,vec2(-.8),vec2(.8))*1.45;
 float r=length(inner);
 float aa=max(.48,pixel*.63);
 float phi=r>.001?atan(inner.y,inner.x):0.;
 float lower=smoothstep(-6.,11.,-inner.y);
 float sun=clamp(.19+.76*lower+.12*sin(phi*3.+.54),.0,1.);
 float radial=1.-smoothstep(.48,1.52,pixel);
 float fine=1.-smoothstep(.18,.63,pixel);
 float fibres=radial*(.13*sin(21.*phi+.27*r)+.08*cos(31.*phi-.41*r));
 fibres+=fine*(.14*sin(57.*phi+.48*r+sin(11.*phi))+.08*cos(83.*phi-.64*r));
 float collarette=bell((r-7.5-.61*sin(8.*phi)-.31*cos(17.*phi))/1.2);
 float pupil=1.-smoothstep(7.31-aa,8.17+aa,r+.098*radial*sin(phi*11.));
 float limbus=smoothstep(10.8-aa,14.9+aa,radius);
 vec3 dye=vec3(.382,.172,.051);
 if(min(iris.r,min(iris.g,iris.b))<.99)dye=.318*iris/max(.01,max(iris.r,max(iris.g,iris.b)))+.023;
 vec3 pigment=dye*(.18+.88*sun)*(1.+fibres+.36*collarette);
 pigment+=vec3(.086,.042,.015)*collarette+.010*vec3(.9,1.,1.4);
 // Occlusion from the top lid and a broken arc of reflected light below it.
 float crescent=bell((r-11.45-.33*radial*sin(phi*9.))/1.12);
 pigment+=crescent*(.085+dye*.35)*lower*lower*(1.+fibres);
 pigment*=1.-.64*smoothstep(-3.,12.,g.y);
 pigment=mix(pigment,vec3(.018,.012,.014)+dye*.064,limbus);
 pigment=mix(pigment,vec3(.007,.005,.009),pupil);
 pigment+=vec3(.021,.029,.048)*smoothstep(-3.,8.,g.y);
 // Translucent outer ring takes a small contribution from the sclera.
 pigment+=min(source,vec3(.39))*.073*(1.-pupil)*(1.-limbus);
 return mix(source,pigment,1.-smoothstep(14.78-aa,15.88+aa,radius));
}
#endif

vec3 expression_color(vec3 base,vec2 p,vec2 original,vec2 ddx,vec2 ddy,vec2 facing){
 float x=abs(p.x);
 float y=p.y;
 float pixel91=clamp(fwidth(p.y),.15,5.);
 if(y>73. && y<88. && x>20. && x<88.)return brows91(base,vec2(x,y),pixel91);
 if(y>15. && y<72. && x>12. && x<96.){
  float d=(x-50.)/31.;
  float blink=look.z;
  // Keep the eye globe/painted iris stationary while the lids travel over it.
  // Source #62 warped its UVs vertically to 6% and squeezed the iris on a blink.
  // Eyebrows and the original face outline are outside this local correction.
  float coverage=smoothstep(15.,24.,x)*(1.-smoothstep(80.,88.,x));
  float zone=coverage*smoothstep(18.,26.,y)*(1.-smoothstep(63.,67.,y));
  float sy=y;
  vec3 color=base;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
  // Only the iris moves. Warping the surrounding atlas stretched the liner
  // into the whites during saccades. The lid still covers the pupil below.
  vec2 moved=p-look.xy;
#else
  float inside=1.-smoothstep(.81,1.,length(vec2((x-51.)/30.,(sy-43.)/17.)));
  vec2 moved=p-look.xy*inside;
  vec3 shifted=sample_face(moved,original,ddx,ddy);
  color=mix(color,shifted,inside*smoothstep(.01,.2,length(look.xy)));

#endif
  // Catchlights follow the pupil and close with the lid.
  vec2 pupil=vec2(abs(moved.x)-48.,moved.y-42.);
  vec2 glint=vec2(pupil.x*sign(p.x),pupil.y);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
  float aperture=aperture94(vec2(x,y),blink,pixel91);
  zone=coverage*smoothstep(18.,26.,y)*(1.-smoothstep(68.,72.,y));
  float shade=smoothstep(37.,56.,y);
  vec3 sclera=mix(vec3(.393,.369,.35),vec3(.139,.129,.143),shade);
  sclera*=1.-vec3(.30,.39,.39)*smoothstep(8.,23.,abs(x-53.));
  // Clean the edge of the baked iris before moving the new one. This is
  // bounded by the static opening; the travelling lid is painted last.
  float rest=aperture94(vec2(x,y),0.,pixel91);
  color=mix(color,sclera,rest);
  float old_edge=bell((length(vec2(x-47.6,y-42.))-15.5)/1.8);
  color=mix(color,sclera,.76*old_edge*(1.-rest)*smoothstep(25.5,29.,y)*(1.-smoothstep(49.,54.,y)));
  color=mix(color,iris94(sclera,glint,facing,pixel91),rest);
#else
  float opening=inside*(1.-smoothstep(.15,.83,blink));
  float iris_mask=opening*(1.-smoothstep(12.,16.,length(pupil)));
  // The atlas already has a large studio catchlight. Keep it and
  // separate the pupil, shaded upper iris and translucent lower arc.
  float radius=length(pupil);
  float lower91=smoothstep(-1.,10.,-pupil.y);
  float ring91=smoothstep(4.2,6.6,radius)*(1.-smoothstep(12.,15.,radius));
  float ink91=1.-smoothstep(.58,.90,color.g);
  float limbus91=smoothstep(10.,13.,radius)*(1.-smoothstep(13.6,16.,radius));
  float spoke=0.;
  if(ring91>.01 && pixel91<1.){
   float theta=atan(pupil.y,pupil.x);
   spoke=(sin(32.*theta+.55*radius)+.58*sin(53.*theta-.3*radius))*(1.-smoothstep(.38,1.,pixel91));
  }
  float shade91=.33*smoothstep(-2.,10.,pupil.y)+.41*limbus91+.33*(1.-smoothstep(4.,6.,radius));
  color*=1.-iris_mask*ink91*shade91;
  color+=iris_mask*ring91*vec3(.136,.082,.041)*(.51+.49*lower91+.24*spoke);
  color+=iris_mask*vec3(.15,.115,.065)*bell((radius-10.)/1.3)*lower91;
  // Offset the small secondary reflection with corneal orientation,
  // independent of the iris texture. Keep the primary painted spot.
  vec2 dome=glint+clamp(facing,vec2(-.8),vec2(.8))*2.2;
  float reflection=.20*bell(length(glint-vec2(-4.3,3.8))/3.2);
  reflection+=.29*bell(length((dome-vec2(5.,-6.))*vec2(.6,1.))/1.25);
  // Preserve luminance of the authored amber gradient when choosing a new hue.
  if(min(iris.r,min(iris.g,iris.b))<.99){
   float level65=dot(color,vec3(.45,.44,.11));
   vec3 dye65=iris/max(.01,max(iris.r,max(iris.g,iris.b)));
   color=mix(color,level65*(.22+1.23*dye65),opening*(1.-smoothstep(13.,17.,radius)));
  }
  // Cool corneal reflection above a warmer iris, masked by the eyelid.
  color+=iris_mask*(vec3(.94,.97,1.)*reflection+vec3(.045,.065,.102)*bell((pupil.y-5.)/3.5));
  float rim91=bell((length(dome)-11.1)/.92)*smoothstep(3.,9.,-dome.y);
  color+=iris_mask*rim91*vec3(.11,.14,.16);
  color*=1.-.23*opening*smoothstep(42.,54.,sy);
#endif
  // Occlusion at the upper lid, soft wet edge at the lower waterline.
  float water91=bell((y-(27.+.015*(x-53.)*(x-53.)))/.62);
  color+=vec3(.11,.091,.080)*water91*bell((x-54.)/17.)*(1.-blink);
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
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
  // The atlas also contains two isolated dashes high above the lid.
  // Feather the crease with local skin sampled just above the painted arc.
  if(y>54. && y<70. && x>25. && x<80.){
   float edge94=62.1-.013*(x-54.)*(x-54.);
   float soft94=smoothstep(edge94-.25,edge94+1.7,y)*(1.-smoothstep(67.,70.,y));
   vec3 tint94=sample_face(vec2(p.x,69.),original,ddx,ddy);
   color=mix(color,tint94,soft94*.91*arch);
   color*=1.-.18*bell((y-edge94-2.7)/.79)*arch;
  }
  // Temper the orange ink of the atlas above the lid; leave the sclera alone.
  float ink94=(1.-aperture)*smoothstep(.022,.18,color.r-color.g)*(1.-smoothstep(.06,.22,color.g));
  color=mix(color,color*vec3(.32,.68,.82)+vec3(.009,.004,.004),ink94);
#endif
  float fold=1.-smoothstep(.0,2.4,abs(y-roof-3.4));
  color*=1.-.03*fold*arch;
  if(blink>.001 && abs(ed)<1.07){
   float upper=mix(roof,closed,blink);
   float lower=mix(floor_y,closed,blink);
   // y=69 and y=18 lie outside both painted lashes, pupils and eyebrows.
   // Source sampling *on* the upper edge creates brown vertical lash streaks.
   vec3 skin_top=sample_face(vec2(p.x,69.),original,ddx,ddy);
   vec3 skin_bottom=sample_face(vec2(p.x,18.),original,ddx,ddy);
   float upper_fill=smoothstep(upper-aa,upper+aa,y)*(1.-smoothstep(roof+4.,roof+9.,y));
   float lower_fill=(1.-smoothstep(lower-aa,lower+aa,y))*smoothstep(floor_y-5.,floor_y-1.,y);
   float strength=smoothstep(.002,.20,blink)*(1.-smoothstep(.966,1.07,abs(ed)));
   vec3 lid=mix(skin_bottom,skin_top,smoothstep(floor_y,roof,y));
   float subtone=1.-.08*(1.-smoothstep(0.,5.,abs(y-upper)));
   color=mix(color,lid*subtone,strength*max(upper_fill,lower_fill));
   float lash=(1.-smoothstep(.16,1.0+aa,abs(y-upper)))*smoothstep(.0,.48,arch);
   color=mix(color,vec3(.09,.036,.022),lash*strength*.85);
  }
  if(x>50. && y>19. && pixel91<1.55){
   float lash=lashes91(vec2(x,y),blink,pixel91);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
   color=mix(color,min(color,vec3(.021,.009,.012)),lash*.94*(1.-smoothstep(.52,1.55,pixel91)));
#else
   color=mix(color,vec3(.053,.020,.027),lash*.86*(1.-smoothstep(.58,1.55,pixel91)));
#endif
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
 if(portrait && pos.z>.04)c=expression_color(c,UV2,UV,atlas_dx,atlas_dy,NORMAL.xy);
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
  c=mix(c,OUTPUT_IS_SRGB?vec3(.64,.185,.21):vec3(.37,.030,.037),.61*upper65);
  c=mix(c,OUTPUT_IS_SRGB?vec3(.86,.344,.355):vec3(.71,.096,.104),.69*lower65);
  c*=1.-.29*bell(p.x/16.)*bell(seam65/.92);
  c+=vec3(.15,.11,.095)*bell((seam65+3.3)/.93)*bell((p.x-5.)/5.);
  // Temper the baked pink blush without recolouring the lip or eye.
  float soft91=flush65*smoothstep(.13,.33,c.r-c.g);
  c=mix(c,vec3(c.r,.52*c.r+.48*c.g,.36*c.r+.64*c.b),.47*soft91);
  float hairline91=smoothstep(78.,139.,p.y)+.81*smoothstep(72.,108.,p.x)*smoothstep(5.,57.,p.y);
  c*=1.-.112*min(1.,hairline91);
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
 float rough91=texture(roughmap,UV,atelier_texture_bias).g;
 ROUGHNESS=clamp(rough91,kind>=2?.72:(kind==1?.67:.51),.95);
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
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 SSS_STRENGTH=0.;
#endif
 if(kind==0){
  // Preserve eye highlights/expressions and local sebaceous variation, without a
  // single shiny varnish over cheeks, jaw, shoulders and legs.
  vec2 f=vec2(abs(UV2.x),UV2.y);
  float tzone=0.;float eye=0.;
  if(portrait && pos.z>.04){
   tzone=.65*bell(f.x/18.)*bell((f.y-18.)/30.)+.40*bell(f.x/42.)*bell((f.y-76.)/19.);
   eye=(1.-smoothstep(.78,1.,length((f-vec2(49.,41.))/vec2(34.,13.))))*(1.-look.z);
  }
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
  float eye_pixel=max(.15,fwidth(UV2.y));
  vec2 cornea=UV2-look.xy-vec2(sign(UV2.x)*48.,42.);
  if(portrait && pos.z>.04)eye=aperture94(f,look.z,eye_pixel);
#else
  if(!OUTPUT_IS_SRGB){
   // A narrow reflection from the studio softbox follows the painted pupil.
   // Mask by lid closure so the reflection never spills onto a blink.
   vec2 cornea=vec2(abs(UV2.x-look.x),UV2.y-look.y)-vec2(48.,42.);
   vec2 catchlight=vec2(cornea.x*sign(UV2.x),cornea.y)-vec2(-4.3,3.8);
   float glint=bell(length(catchlight)/1.94);
   EMISSION+=eye*(1.-smoothstep(.0,.54,look.z))*(vec3(.90,.95,1.)*glint*.56+ALBEDO*.10);
  }
#endif
  float local=rough91;
  // Fine pore slopes carry no screen-space noise. The rest-space atlas is
  // mipmapped, vanishes naturally at a distance and excludes eyes and hosiery.
  vec3 detail=texture(dermis,UV*(portrait?8.:18.),atelier_texture_bias).rgb;
  float bare=(1.-eye)*(1.-lip)*(1.-nail)*(1.-hose.r);
  NORMAL_MAP.rg+=(detail.rg-.5)*(portrait?.16:.23)*bare;
  ALBEDO*=1.+.032*(detail.b-.5)*bare;
#if CURRENT_RENDERER != RENDERER_FORWARD_PLUS
  ROUGHNESS=clamp(.58+.23*local-.105*tzone-.22*eye-.16*lip+.052*(detail.b-.5)*bare,.39,.83);
  SPECULAR=.19+.088*tzone+.19*eye+.065*lip;
  ROUGHNESS-=.048*tzone+.054*eye;
#endif
  // AO is ray-traced in the undeformed model, with neutral lighting and
  // WITHOUT wardrobe/hair. The maps contain short/medium visibility and
  // thin tissue. Attenuate indirect light, not the painted skin colour.
  vec3 visibility=texture(skin_visibility,UV).rgb;
  float cavity=1.-(.35*visibility.r+.65*visibility.g);
  AO=1.-.69*cavity*bare;
  AO_LIGHT_AFFECT=.16;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
  // The studio is orthographic. In the apartment the footprint decreases
  // with distance. Fade before the blur radius becomes subpixel.
  float span=2.*(PROJECTION_MATRIX[3][3]>.5?1.:abs(VERTEX.z))/max(.001,abs(PROJECTION_MATRIX[1][1]));
  float texels=VIEWPORT_SIZE.y/max(span,.01)*.001;
  float fade=portrait?1.:smoothstep(.11,.29,UV2.y);
  float brow=0.;
  float nose=0.;
  float rouge=0.;
  float soft=bare*fade;
  if(portrait && pos.z>.04){
   brow=bell((f.y-79.)/7.)*bell((f.x-52.)/35.);
   nose=bell(f.x/9.)*bell((f.y-11.)/10.);
   rouge=bell((f.x-58.)/26.)*bell((f.y-9.)/20.);
   float orbit=bell((f.x-51.)/30.)*bell((f.y-55.)/20.);
   float temple=smoothstep(63.,107.,f.x)*smoothstep(12.,68.,f.y);
   float lip_fold=bell(f.x/12.)*bell((f.y+31.)/3.3);
   ALBEDO*=1.-bare*(.18*orbit+.15*temple+.114*lip_fold);
   // Upper lip seam, philtrum and a rounded edge to the lower lip.
   float bow=bell((f.x-5.)/3.6);
   float seam=f.y+23.-1.25*smoothstep(6.,19.,f.x);
   float relief=bell(f.x/15.)*(bell((seam+4.4)/1.9)-.65*bell((seam+1.)/1.1));
   float fold=cos(f.x*3.1+.36*seam)*lip*(1.-smoothstep(.45,1.13,eye_pixel));
   NORMAL=normalize(NORMAL+(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX))*vec3(.052*fold*sign(UV2.x),-.235*relief,0.));
   ALBEDO*=1.-.43*bell(seam/.69)*bell(f.x/15.)-.11*bow*bell((seam-4.)/2.6);
   ALBEDO=mix(ALBEDO,ALBEDO*vec3(.83,.88,.99),lip);
   float lip_arc=bell((seam+3.45)/.72)*bell(f.x/9.);
   ALBEDO+=vec3(.108,.039,.037)*lip_arc*tint;
  }
  // Soften the visible scalp between adjacent cards, including back views.
  float scalp=portrait?smoothstep(136.,161.,f.y):0.;
  ALBEDO*=1.-.84*scalp;
  float clear_skin=soft*(1.-brow)*(1.-scalp);
  // Projected support of the skin kernel, keeping eyes, nails, cloth,
  // eyebrows, lip edges and the join to the separate foot mesh sharp.
  float thin=clamp(visibility.b,0.,1.);
  SSS_STRENGTH=clamp((.078+.048*thin)/max(span,.10),0.,.55)*clear_skin*smoothstep(.15,.55,texels);
  float pores=clear_skin*smoothstep(.43,1.65,texels);
  NORMAL_MAP.rg+=(detail.rg-.5)*pores*(.74+.45*tzone);
  NORMAL_MAP_DEPTH*=1.-.20*bare;
  ALBEDO*=1.+.093*(detail.b-.5)*pores;
  ALBEDO*=mix(vec3(1.),vec3(.976,.955,.948),soft);
  ALBEDO*=1.+vec3(.048,-.061,-.044)*clear_skin*(rouge+.83*nose);
  // Keep the selected undertone from double-saturating over the warm
  // diffuse texture, especially on the three deepest tints.
  float rich=1.-smoothstep(.14,.79,tint.r);
  ALBEDO=mix(ALBEDO,vec3(dot(ALBEDO,vec3(.32,.57,.11))),rich*.18*soft);
  float oil=clamp(tzone-.22*nose+.09*rouge,0.,1.);
  ROUGHNESS=clamp(.557+.12*local-.138*oil+.11*(detail.b-.5)*pores,.44,.76);
  SPECULAR=(.282+.05*oil-.032*nose)*(1.-.4*cavity*bare)*(1.-.15*rich)*(1.-.78*scalp);
  BACKLIGHT=ALBEDO*vec3(.23,.079,.049)*thin*clear_skin;
  if(portrait){
   // The dome follows the model and the skinned facial normals. Only the open eye reflects the
   // real light sources. Avoid subpixel sparkles in the game camera.
   mat3 head_frame=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
   vec3 pole=mix(normalize(head_frame[2]),NORMAL,.29);
   vec3 globe=normalize(pole+head_frame*vec3(cornea*.054,0.));
   float coat=eye*(1.-smoothstep(13.,20.,length(cornea)));
   NORMAL=normalize(mix(NORMAL,globe,coat));
   NORMAL_MAP_DEPTH*=1.-max(eye,brow*.84);
   float sharp=smoothstep(.30,1.48,texels);
   ROUGHNESS=mix(ROUGHNESS,mix(.37,.218,sharp),coat);
   SPECULAR=mix(SPECULAR,.43,coat);
   // Feather the studio key at the edge of its reflection, in view space.
   // The reflected area therefore slides across the curved surface on turns.
   vec3 ray=reflect(-VIEW,globe);
   vec2 offset=ray.xy-vec2(-.45,.358);
   float width=mix(.27,.159,sharp);
   float box=bell(length(offset*vec2(.86,1.))/width)*smoothstep(.15,.55,ray.z);
   EMISSION+=coat*box*vec3(.83,.89,.96)*(.58+.42*sharp);
   ALBEDO*=1.-.15*eye*smoothstep(43.,56.,f.y);
  }
#else
  BACKLIGHT=ALBEDO*vec3(.155,.061,.038)*visibility.b*bare;
  // Low-energy bounce attenuated in creases, and at the ankle seam.
  float fade65=portrait?1.:smoothstep(.11,.29,UV2.y);
  float sky65=clamp(.52+.48*dot(NORMAL,VIEW_MATRIX[1].xyz),0.,1.);
  EMISSION+=ALBEDO*vec3(.169,.128,.116)*bare*fade65*(1.-cavity)*(.54+.46*sky65);
  // Soft reflected light at grazing angles. Keep skin hue under changing
  // exposure and avoid boosting painted facial details or covered legs.
  float wrap91=1.-smoothstep(.12,.84,dot(normalize(NORMAL),VIEW));
  EMISSION+=ALBEDO*vec3(.112,.075,.069)*bare*wrap91*(1.-cavity)*fade65;
  NORMAL_MAP_DEPTH*=1.-bare*(portrait?.37:.25);
  SPECULAR*=1.-.26*cavity*bare;
  NORMAL_MAP_DEPTH*=1.-.27*eye;
#endif
  // Subtle warmth in lit skin, with low energy transport only at soft edges.
  // Keep ligature, iris and stocking regions out of that response.
  float tissue=(1.-eye)*(1.-lip)*(1.-nail)*(1.-hose.r);
  float grazing=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.);
  ALBEDO*=vec3(1.+.018*tissue*grazing,1.-.016*tissue*grazing,1.-.023*tissue*grazing);
  if(portrait){
   float lid91=smoothstep(.05,.8,look.z)*(1.-smoothstep(.9,1.19,length((f-vec2(55.,44.))/vec2(33.,21.))));
   NORMAL_MAP_DEPTH*=1.-lid91;
   float softlid=lid91*smoothstep(33.,49.,f.y);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
   EMISSION+=ALBEDO*softlid*.047;
#else
   EMISSION+=ALBEDO*softlid*.15;
#endif
   AO=mix(AO,1.,softlid);
   NORMAL=normalize(mix(NORMAL,VIEW,.57*softlid));
  }
  if(room_rim54>.001){
   EMISSION+=room_rim54*tissue*skin_window55(ALBEDO,NORMAL,VIEW,VIEW_MATRIX[1].xyz,window55);
  }
 }
 ALBEDO*=1.-contact91*vec3(.185,.215,.228);
 ROUGHNESS=mix(ROUGHNESS,.42,nail);
 ROUGHNESS=mix(ROUGHNESS,.32,lip);
 SPECULAR=mix(SPECULAR,.26,max(lip,nail));
 // Broad, quiet nylon highlights instead of skin gloss; unchanged for earlier garments.
 ROUGHNESS=mix(ROUGHNESS,hosiery_mode==3?(.71+.012*hose.b):.77,hose.r);
 SPECULAR=mix(SPECULAR,hosiery_mode==3?.218:.215,hose.r);
 NORMAL_MAP_DEPTH*=1.-.34*hose.r;
}
