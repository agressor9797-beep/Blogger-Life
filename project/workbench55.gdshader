shader_type spatial;
render_mode cull_disabled;
global uniform float atelier_texture_bias;
uniform float baked_sun56 = 1.;
uniform sampler2D swatches : source_color, repeat_disable, filter_linear_mipmap;
void fragment(){
 vec3 dye=texture(swatches,UV,atelier_texture_bias).rgb;
 // R = baked four-ray visibility times incidence; G = precomputed lamp irradiance;
 // B = monitor pixel. No runtime light, shadow or fullscreen effect is added.
 float sun=COLOR.r;
 ALBEDO=dye;
 EMISSION=dye*(vec3(.69,.41,.19)*sun*baked_sun56 + vec3(.24,.17,.10)*COLOR.g + vec3(.43,.48,.53)*COLOR.b);
 ROUGHNESS=mix(.80,.48,COLOR.b);SPECULAR=.24;
 if (!FRONT_FACING){ NORMAL=-NORMAL; }
}
