shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex: source_color,filter_linear_mipmap;
uniform sampler2D norm: hint_normal,filter_linear_mipmap;
uniform sampler2D roughmap:filter_linear_mipmap;
uniform int kind;
uniform vec3 tint:source_color;
uniform vec3 tips:source_color;
uniform vec3 iris:source_color;
uniform vec4 locks;
uniform float density;
uniform float face_width;
uniform vec3 guide[66];
uniform vec4 garment;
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
 if(front){
  float limit=mix(garment.y,.026,smoothstep(1.265,1.408,y));
  limit*=1.-.52*smoothstep(.105,.18,abs(p.x));
  p.z=mix(p.z,max(p.z,limit+.003),active_area);
 }else{
  float depth=mix(garment.w,garment.x,smoothstep(1.15,1.29,y))-.05*smoothstep(1.36,1.46,y);
  p.z=mix(p.z,min(p.z,-depth-.003),active_area);
 }
 return p;
}

void vertex(){
 pos=VERTEX;
 if(kind==1){
  float y=pos.y;
  bool front=pos.z>-.018;
  float u=clamp((1.49-y)/(front?.186:.38),0.,1.);
  float lane=clamp(3.+3.*pos.x/(.126+.054*sin(u*PI*.82)),0.,5.9999);
  if(front){
   float side=smoothstep(.065,.105,abs(pos.x));
   lane=pos.x<0.?7.+.9999*(1.-side):9.+.9999*side;
  }
  float fall=1.-smoothstep(1.13,1.56,y);
  VERTEX.x*=(1.+face_width*smoothstep(1.435,1.51,y))*(1.+locks.x+fall*density);
  VERTEX.z+=locks.x*pos.z;
  VERTEX.y+=fall*locks.y;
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
}
uniform bool portrait=false;
uniform sampler2D eye_uv:filter_linear,repeat_disable;
uniform vec4 look;
uniform vec4 mood;

vec3 sample_face(vec2 p,vec2 fallback){
 vec2 uv=texture(eye_uv,(p+vec2(100.5,-9.5))/vec2(200.,80.)).rg;
 return textureLod(tex,uv.x<.05?fallback:uv,0.).rgb;
}
vec3 expression_color(vec3 base,vec2 p,vec2 original){
 float x=abs(p.x);
 float y=p.y;
 if(y>15. && y<72. && x>12. && x<96.){
  float d=(x-50.)/31.;
  float blink=look.z;
  float line=34.+5.*d*d;
  float h=y-line;
  float source_y=line+h/max(.06,1.-.94*blink);
  float coverage=smoothstep(15.,24.,x)*(1.-smoothstep(85.,92.,x));
  float zone=coverage*smoothstep(18.,26.,y)*(1.-smoothstep(66.,71.,y));
  float sy=clamp(source_y,23.,67.);
  vec2 q=vec2(p.x,sy);
  vec3 color=blink<.001?base:sample_face(q,original);
  float inside=1.-smoothstep(.82,1.,length(vec2(d,(sy-41.)/13.)));
  vec2 moved=q-look.xy*inside;
  vec3 shifted=sample_face(moved,original);
  color=mix(color,shifted,inside*smoothstep(.01,.2,length(look.xy)));
  if(abs(x-48.)<19. && sy<55. && color.r>color.b*2.7 && color.r<.71)color*=iris;
  vec3 skin=sample_face(vec2(p.x,sy<34.?22.:68.),original);
  color=mix(color,skin,smoothstep(30.,34.,abs(source_y-36.))*blink);
  float lash=1.-smoothstep(.65,1.95,abs(h));
  color=mix(color,mix(skin,vec3(.088,.021,.008),lash*coverage),smoothstep(.69,.97,blink));
  return mix(base,color,zone);
 }
 if(y<0. && x<25.){
  float opening=length(vec2(x/10.,(y+23.)/6.5));
  float mask=1.-smoothstep(mood.z-.11,mood.z+.05,opening);
  return mix(base,mix(vec3(.32,.057,.047),vec3(.144,.029,.025),smoothstep(-29.,-23.,y)),mask*mood.z);
 }
 return base;
}
void fragment(){
 vec3 c=texture(tex,UV).rgb;
 if(portrait && pos.z>.04)c=expression_color(c,UV2,UV);
 vec3 k=tint;
 if(kind==1){
  // Suppress desaturated streaks baked into the rear UV islands.
  float streak=(1.-smoothstep(.055,.122,c.r-c.b))*smoothstep(.265,.405,c.b);
  c=mix(c,vec3(.395,.275,.232),streak*(1.-smoothstep(-.085,-.04,pos.z)));
  // Soften the mirrored crown and fill isolated black texels at the fringe.
  c=max(c,vec3(.31,.18,.125)*smoothstep(1.60,1.64,pos.y));
  c*=1.+.12*smoothstep(1.693,1.72,pos.y)*bell(pos.x/.0028);
  k=mix(k,tips,locks.w*(1.-smoothstep(1.15,1.56,pos.y)));
  k*=1.-locks.z*smoothstep(1.57,1.74,pos.y);
 }
 c*=k;
 ALBEDO=c;
 NORMAL_MAP_DEPTH=kind==1?.32:(kind>=2?.58:1.);
 if(portrait)NORMAL_MAP_DEPTH*=1.-look.z* smoothstep(20.,30.,UV2.y)*(1.-smoothstep(58.,73.,UV2.y))*smoothstep(15.,26.,abs(UV2.x));
 SPECULAR=kind>=2?.16:(kind==1?.24:.5);
 NORMAL_MAP=texture(norm,UV).rgb;
 ROUGHNESS=clamp(texture(roughmap,UV).g,kind>=2?.72:(kind==1?.58:.34),.95);
}
