shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex: source_color,filter_linear_mipmap;
uniform sampler2D norm: hint_normal,filter_linear_mipmap;
uniform sampler2D roughmap:filter_linear_mipmap;
uniform int kind;
uniform vec3 tint:source_color;
uniform vec3 tips:source_color;
uniform vec3 iris:source_color;
uniform vec4 shape;
uniform vec4 face;
uniform vec4 locks;
uniform float chin;
uniform float density;
uniform float sway;
varying vec3 pos;
float bell(float x){return exp(-x*x);}
void vertex(){
 pos=VERTEX;
 float y=pos.y;
 float a=abs(pos.x);
 float height=smoothstep(1.40,1.51,y);
 float waist=bell((y-1.08)/.095);
 float hip=bell((y-.90)/.115);
 float shoulder=bell((y-1.31)/.089);
 float scale=1.+(shape.x+shape.y*waist+shape.z*hip+shape.w*shoulder)*(1.-height)*smoothstep(.10,.55,y);
 VERTEX.xz*=scale;
 if(kind==1){
  float fall=1.-smoothstep(1.13,1.56,y);
  VERTEX.x*=1.+locks.x+fall*density;
  VERTEX.z+=locks.x*pos.z;
  VERTEX.y+=fall*locks.y;
  VERTEX.x+=sway*fall;
 }
 if(kind<=1){
  VERTEX.x*=1.+face.x*height;
  float front=smoothstep(.04,.10,pos.z);
  float eye=bell((a-.047)/.034)*bell((y-1.536)/.024)*front;
  VERTEX.y+=eye*(y-1.536)*face.y;
  VERTEX.x+=eye*(a-.047)*sign(pos.x)*face.y;
  VERTEX.z+=front*(face.z*bell(pos.x/.018)*bell((y-1.506)/.017)+face.w*bell(pos.x/.026)*bell((y-1.476)/.012));
  VERTEX.y+=chin*front*bell((y-1.446)/.026);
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
