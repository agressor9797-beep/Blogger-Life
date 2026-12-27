shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D clouds : source_color, filter_linear_mipmap, repeat_disable;
uniform bool cycle56=false;
uniform float dawn56=0.;
uniform float night56=0.;
uniform float sunset_weight : hint_range(0.0,1.0) = 1.0;
void fragment(){
 vec3 ink=texture(clouds,UV).rgb;
 vec3 cool=OUTPUT_IS_SRGB?vec3(.72,.76,.83):vec3(.485,.547,.664);
 vec3 base=mix(cool,ink,.68+.32*sunset_weight);
 if(cycle56){
  vec3 art=OUTPUT_IS_SRGB?ink:pow(max(ink,vec3(.00001)),vec3(.45455));
  float luma=dot(art,vec3(.2126,.7152,.0722));
  vec3 sky=mix(vec3(.48,.64,.78),vec3(.92,.93,.91),smoothstep(.46,.93,luma));
  vec3 dawn=mix(vec3(.59,.62,.75),vec3(1.,.84,.70),smoothstep(.43,.93,luma));
  vec3 night=mix(vec3(.09,.13,.245),vec3(.33,.31,.405),smoothstep(.46,.94,luma));
  vec3 tint=mix(mix(sky,dawn,dawn56),night,night56);
  vec3 result=mix(tint,art,sunset_weight);
  base=OUTPUT_IS_SRGB?result:pow(result,vec3(2.2));
 }
 ALBEDO=base;
}
