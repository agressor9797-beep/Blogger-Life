shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform vec2 one_position;
uniform float night=0.;
varying vec3 p;
varying vec3 axis;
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
 float id=floor(UV.x+.5);
 vec3 c=COLOR.rgb;
 if(OUTPUT_IS_SRGB)c=pow(max(vec3(.00001),c),vec3(.4545));
 float wear=tex.r*.68+tex.g*.32;
 float rough=.73;
 if(id==1.){
  float fiber=texture(grain,q*vec2(.24,4.3)+.02*tex.r).r;
  c*=.74+.27*fiber+.16*tex.g;
  c=mix(c,vec3(.73,.61,.43),smoothstep(.73,.88,wear)*.53);
 }else if(id==2.){
  float seam=abs(fract(q.x*1.85)-.5);
  c*=.81+.21*tex.r+.08*tex.g-.065*smoothstep(.49,.5,seam);
  float peeling=wear+.18*(1.-smoothstep(.0,.66,p.y));
  c=mix(c,vec3(.52,.437,.35),smoothstep(.78,.80,peeling)*.84);
  c=mix(c,vec3(.81,.77,.66),smoothstep(.83,.86,peeling));
 }else if(id==3.){
  c*=.84+.22*tex.b+.08*tex.r;
  rough=.95;
 }else if(id==4.){
  EMISSION=c*mix(.73,.14,night);
  c*=.3;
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
 ALBEDO=c*.92;
 ROUGHNESS=rough;
}
