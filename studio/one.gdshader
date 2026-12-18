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
void fragment(){
 vec3 c=texture(tex,UV).rgb;
 vec3 k=tint;
 if(kind==1){
  k=mix(k,tips,locks.w*(1.-smoothstep(1.15,1.56,pos.y)));
  k*=1.-locks.z*smoothstep(1.57,1.74,pos.y);
 }
 c*=k;
 if(kind==0 && pos.z>.075 && abs(pos.y-1.536)<.022 && abs(abs(pos.x)-.047)<.022 && c.r>c.b*2.7 && c.r<.71)c*=iris;
 ALBEDO=c;
 NORMAL_MAP=texture(norm,UV).rgb;
 ROUGHNESS=clamp(texture(roughmap,UV).g,.34,.95);
}
