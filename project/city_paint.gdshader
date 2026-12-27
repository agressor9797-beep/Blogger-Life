shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float dusk : hint_range(0.,1.) = 0.;
varying vec3 normal_world;
varying vec3 position_world;
void vertex(){
 normal_world=mat3(MODEL_MATRIX)*NORMAL;
 position_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
vec3 linear_to_display(vec3 c){return mix(12.92*c,1.055*pow(max(c,vec3(.0001)),vec3(.4166667))-.055,step(vec3(.0031308),c));}
vec3 display_to_linear(vec3 c){return mix(c/12.92,pow((max(c,vec3(0.))+.055)/1.055,vec3(2.4)),step(vec3(.04045),c));}
void fragment(){
 vec3 pigment=linear_to_display(COLOR.rgb);
 vec3 n=normalize(normal_world);float tag=floor(UV.x+.5);
 float sun=dot(n,normalize(vec3(-.81,.63,.32)));
 float rounded=smoothstep(-.43,.68,sun);
 vec3 shade=mix(vec3(.615,.701,.805),vec3(1.03,.994,.915),rounded);
 float low=1.-.092*(1.-smoothstep(-5.5,1.5,position_world.y));
 vec3 day=pigment*shade*low;
 vec3 dusk_c=pigment*mix(vec3(.43,.47,.62),vec3(.73,.68,.69),rounded)*low;
 if(tag==1.){
  vec2 glass=UV2;
  float gt=smoothstep(-3.8,2.7,position_world.y);
  // Each real opening reveals a cooler upper pane and a street reflection below:
  // a soft angled reflection fades into the warm folds of the two inset curtains.
  float skyband=smoothstep(.39,.78,glass.y-.30*glass.x);
  vec3 refc=mix(vec3(.36,.47,.50),vec3(.66,.77,.80),skyband);
  float curtain=1.-smoothstep(.055,.259,glass.x+glass.y*.082);
  curtain=max(curtain,smoothstep(.79,.95,glass.x-.042*glass.y));
  float trace=1.-smoothstep(.014,.038,abs(glass.y-.63+.31*glass.x));
  vec3 reflected=mix(refc,vec3(.70,.67,.59)*(.90+.10*cos(glass.x*79.)),curtain*.88)+.041*trace;
  float reveal=smoothstep(0.,.064,min(min(glass.x,1.-glass.x),min(glass.y,1.-glass.y)));
  day=mix(day,reflected,.78)*(.80+.20*reveal);
  day=mix(day,mix(vec3(.41,.55,.60),vec3(.63,.74,.74),gt),.14);
  float lit=step(.48,UV.y);
  vec3 indoors=mix(vec3(.91,.677,.423),vec3(.97,.807,.594),.33+.60*glass.y);
  indoors*=1.-.19*curtain;
  dusk_c=mix(vec3(.36,.435,.51)*(.82+skyband*.19),indoors,lit*.88+.05)*(.79+.21*reveal);
 }else if(tag==4.){
  // Broad edge recess, cornice shade and delicate limewash (not glitter/grain).
  float cornice=1.-smoothstep(.0,.08,1.-UV2.y);
  float cloud=sin(position_world.x*2.01+position_world.y*.65)*sin(position_world.y*2.23-position_world.z*.84);
  float sunpatch=smoothstep(.12,.81,sin(position_world.x*.41+position_world.y*.54+position_world.z*.78));
  day*=.955-cornice*.14+cloud*.014+sunpatch*.052;
 }else if(tag==5.){
  float d=100.;
  for(int i=0;i<7;i++){
   vec2 q=vec2(-16.,-8.9);
   if(i==1)q=vec2(-9.6,-10.25);
   else if(i==2)q=vec2(-4.1,-8.9);
   else if(i==3)q=vec2(2.7,-9.75);
   else if(i==4)q=vec2(8.7,-10.2);
   else if(i==5)q=vec2(16.,-9.3);
   else if(i==6)q=vec2(22.,-10.2);
   d=min(d,length((position_world.xz-q-vec2(.7,.25))*vec2(.77,1.1)));
  }
  day*=.72+.28*smoothstep(.3,2.4,d);
 }else if(tag==2.){
  day+=vec3(.018,.022,.005)*smoothstep(-.1,.7,n.y);
 }else if(tag==3.){dusk_c=vec3(.99,.80,.50);}
 // Layered exterior air, cooler in the far street; no HDRI or camera-locked sprites.
 float air=smoothstep(4.,39.,-position_world.z)*.31;
 day=mix(day,vec3(.67,.76,.79),air);
 dusk_c=mix(dusk_c,vec3(.52,.54,.66),air);
 vec3 rgb=mix(day,dusk_c,dusk);
 ALBEDO=OUTPUT_IS_SRGB?rgb:display_to_linear(rgb);
}
