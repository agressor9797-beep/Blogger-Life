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
 ALBEDO=dye*shade*mix(1.,relief,amount*(surface_kind==1?.64:.43));
 AO=mix(1.,orm.r,.58*amount);
 METALLIC=max(metal,.08*orm.b);
 ROUGHNESS=clamp(mix(finish,orm.g,.45*amount)+.095*(weave.b-.5),.19,.96);
 vec3 n=texture(pbr_normal,uv).rgb;
 NORMAL_MAP=vec3(n.rg+(weave.rg-.5)*bump,n.b);
 NORMAL_MAP_DEPTH=amount*(surface_kind==2?.47:.74);
}
