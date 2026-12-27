shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_disabled;
uniform vec3 dye : source_color;
uniform sampler2D base_map : source_color, repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pbr_normal : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D arm_map : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fiber : repeat_enable,filter_linear_mipmap;
uniform bool select_panels=false;
uniform bool bra=false;
uniform bool high_cut=false;
uniform bool layer_upper=false;
uniform float tuck94=0.;
uniform bool layer_lower=false;
varying vec3 rest;
void vertex(){
 rest=VERTEX;
 // Reduction of loft applies only under outer garments, not a cutout of skin.
 if ((COLOR.r>.5 && layer_upper) || (COLOR.r<=.5 && layer_lower)){
  VERTEX-=NORMAL*(.00115+(COLOR.r<=.5?tuck94:0.));
 }
}
void fragment(){
 // Surface identifier, not an anatomical mask: the panels, gusset and
 // folded bindings have authored outer and inner faces in the actual mesh.
 if(select_panels && ((COLOR.r>.5 && !bra)||(COLOR.r<=.5 && !high_cut)))discard;
 vec2 uv=(UV*vec2(2.1,1.45));
 float trim=smoothstep(.19,.70,COLOR.g);
 vec3 base=texture(base_map,uv,atelier_texture_bias).rgb;
 float weave=texture(fiber,uv*1.7,atelier_texture_bias).g;
 vec3 arm=texture(arm_map,uv,atelier_texture_bias).rgb;
 float tonal=.89+.09*dot(base,vec3(.3,.58,.12))+.04*weave;
 // Raised facing and discreet tonal lockstitch along the constructed edge.
 float u=abs(dFdx(UV.x))+abs(dFdy(UV.x));float scale=140.;
 float stitch=(.5+.5*cos(UV.x*scale*6.283185))*(1.-smoothstep(.28,1.,u*scale));
 float binding=.58*trim+.15*trim*stitch;
 vec3 cloth=dye*(tonal-.045*binding);
 vec3 thread=cloth*.86+vec3(.033,.029,.032);
 ALBEDO=mix(cloth,thread,binding);
 float peak=max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b));
 ALBEDO*=1.-.16*smoothstep(OUTPUT_IS_SRGB?.70:.46,1.,peak);
 ROUGHNESS=clamp(.72+.16*arm.g+.05*trim,.76,.94);
 SPECULAR=.16+.017*trim;
 AO=mix(1.,arm.r,.19);
 NORMAL_MAP=texture(pbr_normal,uv,atelier_texture_bias).rgb;NORMAL_MAP_DEPTH=.15+.05*trim;
}
