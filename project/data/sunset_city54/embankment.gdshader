shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D facades : source_color, filter_linear_mipmap, repeat_disable;
uniform bool cycle56=false;
uniform float night56=0.;
uniform float sunset_weight : hint_range(0.0,1.0) = 1.0;
varying vec3 light_tint;
varying float haze;
void vertex() {
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 float sun=clamp(dot(n,vec3(-.72,.47,.51)),0.,1.);
 // The front plane's sunlit masonry and cool side planes are not a hard uniform colour filter.
 light_tint=mix(vec3(.77,.77,.89),vec3(1.09,1.015,.94),sun);
 haze=.12+.48*smoothstep(8.,26.,length(p.xz-vec2(-1.,-2.64)))+.07*(1.-smoothstep(-6.,2.,p.y));
}
void fragment() {
 vec3 ink=texture(facades,UV).rgb;
 vec3 air=mix(vec3(.74,.73,.77),vec3(.87,.70,.77),sunset_weight);
 // Compatibility returns display-space RGB; other pipelines expect linear RGB.
 vec3 pigment=OUTPUT_IS_SRGB?ink:pow(max(ink,vec3(.00001)),vec3(.45455));
 vec3 rgb=mix(pigment*light_tint,air,haze);
 if(cycle56){
  // The atlas paints inset blue-grey glass on warm masonry. Colour selection
  // follows the actual window silhouettes and uses no extra texture reads.
  float glass=smoothstep(-.075,.02,pigment.b-pigment.r)*(1.-smoothstep(.49,.70,pigment.r));
  vec2 pane=floor(UV*vec2(160.,192.));
  float mask=smoothstep(.35,.68,fract(dot(pane,vec2(.763,.389))));
  vec3 night=mix(rgb*vec3(.265,.33,.48),vec3(.31,.30,.39),haze*.50);
  night=mix(night,vec3(.92,.69,.43),glass*mask*(1.-haze*.61));
  rgb=mix(rgb,night,night56);
 }
 ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
}
