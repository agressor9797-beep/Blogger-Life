shader_type spatial;
render_mode cull_disabled;
uniform vec3 dye:source_color;
uniform float finish;
uniform float metal;
uniform int textile;
uniform sampler2D fiber:repeat_enable,filter_linear_mipmap;
uniform sampler2D base_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D pbr_normal:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D arm_map:repeat_enable,filter_linear_mipmap;
uniform int surface_kind;
uniform int cut;
uniform vec3 hem_motion;
varying float fold;
void vertex(){
 float x=UV2.x;
 float y=UV2.y;
 fold=0.;
 if(cut==1){
  float free_edge=1.-smoothstep(.704,.966,y);
  float theta=hem_motion.x*free_edge;
  float c=cos(theta),s=sin(theta);
  mat2 r=mat2(vec2(c,-s),vec2(s,c));
  VERTEX.xz=r*VERTEX.xz;
  NORMAL.xz=r*NORMAL.xz;
  TANGENT.xz=r*TANGENT.xz;
  BINORMAL.xz=r*BINORMAL.xz;
  VERTEX.xz+=free_edge*(vec2(hem_motion.y,0.)+VERTEX.xz*hem_motion.z*4.);
  VERTEX.y+=free_edge*hem_motion.z*.45;
 }else if(cut>1){
  // Folds concentrate at the elbow, waistband and bent knee.
  float sleeve=smoothstep(.155,.24,abs(x));
  float waist=1.-smoothstep(.015,.104,abs(y-1.10));
  float elbow=1.-smoothstep(.01,.085,abs(abs(x)-.412));
  float knee=1.-smoothstep(.015,.108,abs(y-.495));
  float ankle=1.-smoothstep(.0,.072,abs(y-.205));
  float stress=cut==3?knee+.58*ankle:mix(waist,elbow,sleeve);
  float phase=mix(129.*y+15.*x,117.*x+32.*y,cut==3?0.:sleeve);
  fold=stress*(.68*sin(phase)+.32*sin(phase*1.72+.8));
  VERTEX+=NORMAL*(fold*(cut==4?.0014:.0026)+stress*.0028);
 }
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec4 weave=texture(fiber,UV*vec2(2.5,1.3));
 float shade=.86+.28*weave.b;
 float bump=.18;
 if(textile==7){shade=.85+.18*weave.b; bump=.105;}
 if(textile==1 || textile==4){
  float y=UV.y;
  float wash=texture(fiber,UV*vec2(1.7,.64)).a;
  float creases=sin(42.*y+4.*cos(12.*UV.x)+wash*2.);
  shade=.84+.24*(wash-.5)+.29*(weave.b-.5)+.066*creases*smoothstep(.35,.68,y);
  if(textile==1)shade*=1.-.23*(1.-smoothstep(.15,.23,y));
  if(textile==1)shade+=.24*smoothstep(.88,.99,y);
  if(textile==4){
   float selvedge=abs(UV.x-.5);
   shade*=1.04+.26*(wash-.5)+.07*sin(31.*UV.y+3.*wash)-.24*(1.-smoothstep(.0,.072,selvedge));
   shade+=.09*sin(950.*(UV.x+.43*UV.y))*(1.-smoothstep(.6,3.,fwidth(UV.x)*950.));
  }
  bump=.43;
 }else if(textile==5 || textile==6){
  shade=.72+.50*weave.b;
  bump=.36;
 }else if(textile==2){
  shade=.74+.48*weave.a;
  bump=.31;
 }else if(textile==3){
  shade=.9+.21*weave.b;
 }
 vec2 tiling=surface_kind==2?vec2(2.4,1.3):vec2(1.7,1.);
 vec2 uv=UV*tiling;
 vec3 orm=texture(arm_map,uv).rgb;
 float luma=dot(texture(base_map,uv).rgb,vec3(.2126,.7152,.0722));
 float mid=surface_kind==0?.431:(surface_kind==1?.153:.044);
 if(OUTPUT_IS_SRGB)mid=surface_kind==0?.687:(surface_kind==1?.418:.205);
 float relief=clamp(luma/max(.01,mid),.44,1.52);
 float amount=1.-metal;
 float leather=surface_kind==2?1.:0.;
 float denim=surface_kind==1?1.:0.;
 shade*=1.+.115*fold;
 ALBEDO=dye*shade*mix(1.,relief,amount*(surface_kind==1?.64:.43));
 AO=mix(1.,orm.r,.58*amount);
 METALLIC=max(metal,.08*orm.b);
 ROUGHNESS=clamp(mix(finish,orm.g,.45*amount)+.095*(weave.b-.5),.19,.96);
 if(metal<.5){
  ROUGHNESS=clamp(ROUGHNESS+.052-.21*leather-.036*denim-.035*fold,.36,.91);
  SPECULAR=.20+.18*leather+.055*denim;
  RIM=.095*(1.-leather);
  RIM_TINT=.85;
 }
 vec3 n=texture(pbr_normal,uv).rgb;
 NORMAL_MAP=vec3(n.rg+(weave.rg-.5)*bump,n.b);
 NORMAL_MAP_DEPTH=amount*(surface_kind==2?.34:(surface_kind==1?.58:.43));
}
