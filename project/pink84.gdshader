shader_type spatial;
render_mode cull_disabled;
#include "res://knit84.gdshaderinc"
uniform sampler2D pattern84 : filter_nearest,repeat_disable;
uniform sampler2D albedo_texture : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D normal_texture : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D roughness_texture : filter_linear_mipmap,repeat_enable;
uniform float normal_scale;
uniform float roughness;
uniform float metallic;
uniform float metallic_specular;
uniform bool vertex_color_use_as_albedo;
#include "res://lock_shadow91.gdshaderinc"
void vertex(){
 vec3 coord=texelFetch(pattern84,ivec2(VERTEX_ID%256,VERTEX_ID/256),0).rgb;
 knit84(VERTEX,NORMAL,TANGENT,BINORMAL,vec3((coord.x-.5)*1.2,coord.y+.65,(coord.z-.5)*.5));
 contact91=lock_shadow91(VERTEX);
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ALBEDO=texture(albedo_texture,UV).rgb*(vertex_color_use_as_albedo?COLOR.rgb:vec3(1.));
 vec3 orm=texture(roughness_texture,UV).rgb;
 ROUGHNESS=roughness*orm.g;
 METALLIC=metallic*orm.b;
 SPECULAR=metallic_specular;
 AO=orm.r;
 NORMAL_MAP=texture(normal_texture,UV).rgb;
 NORMAL_MAP_DEPTH=normal_scale;
 ALBEDO*=1.-.23*contact91;
}
