shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask_map : filter_linear_mipmap, repeat_disable;
uniform vec4 main_color : source_color = vec4(1.0);
uniform vec4 trim_color : source_color = vec4(1.0);
void fragment(){
 vec3 p = texture(mask_map,UV).rgb;
 ALBEDO = texture(base_map,UV,atelier_texture_bias).rgb * mix(main_color.rgb, trim_color.rgb,p.r);
 NORMAL_MAP = texture(normal_map,UV,atelier_texture_bias).rgb;
 // Let the authored seams survive while the mip chain integrates sub-pixel weave.
 NORMAL_MAP_DEPTH = 0.43;
 // A bright dyed fibre still reflects less than a lit white card, even on GLES.
 float peak = max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b));
 float shoulder = OUTPUT_IS_SRGB ? 0.70 : 0.45;
 ALBEDO *= 1.0 - 0.21 * smoothstep(shoulder, 1.0, peak);
 // A diffuse white knit is not a light emitter. Keep pale fabric inside the
 // mobile display range so the folds keep their reflected-light gradients.
 // Saturated dyes, including the coral sport top, are not darkened.
 float pale = min(ALBEDO.r, min(ALBEDO.g, ALBEDO.b));
 ALBEDO *= 1.0 - 0.14 * smoothstep(OUTPUT_IS_SRGB ? 0.50 : 0.32, OUTPUT_IS_SRGB ? 0.77 : 0.64, pale);
 METALLIC = 0.0;
 ROUGHNESS = clamp(0.45 + 0.51 * p.g, 0.70, 0.93);
 SPECULAR = 0.20;
 AO = p.b;
}
