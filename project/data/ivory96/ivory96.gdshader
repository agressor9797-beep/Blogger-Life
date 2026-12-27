shader_type spatial;
// White Cozy III authoring uses a metric textile UV for cotton weave and jersey.
// One surface per garment: role in UV2.x, constant per triangle; no transparent body clipping.
render_mode cull_disabled;
uniform sampler2D grain_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain_rough:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
void fragment() {
 int role=int(floor(UV2.x+.5));
 vec3 base=vec3(.82,.813,.8);
 float amount=.54, spec=.38, grain_rim=.11;
 float rough=.82;
 if(role==1){base=vec3(.779,.78,.775);amount=.73;spec=.37;}
 else if(role==2){base=vec3(.743,.744,.746);amount=.38;}
 else if(role==3){base=vec3(.792,.80,.809);amount=.43;spec=.40;grain_rim=.07;}
 else if(role==4){base=vec3(.70,.71,.72);amount=.40;spec=.40;grain_rim=.05;}
 else if(role==5){base=vec3(.70,.683,.665);amount=0.;}
 else if(role==6){base=vec3(.645,.66,.68);amount=0.;rough=.73;}
 else if(role==7){base=vec3(.69,.682,.657);amount=0.;rough=.68;}
 else if(role==8){base=vec3(.40,.41,.42);amount=0.;rough=.30;METALLIC=.82;spec=.5;grain_rim=0.;}
 else if(role==9){base=vec3(.16,.15,.14);amount=0.;rough=.75;grain_rim=0.;}
 else if(role==10){base=vec3(.48,.49,.50);amount=0.;rough=.32;METALLIC=.8;spec=.50;grain_rim=0.;}
 if(role<=4){
  rough=texture(grain_rough,UV).r;
  NORMAL_MAP=texture(grain_normal,UV).rgb;
  NORMAL_MAP_DEPTH=amount;
 }
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ALBEDO=base;
 ROUGHNESS=rough;
 SPECULAR=spec;
 RIM=grain_rim;
 RIM_TINT=.8;
}
