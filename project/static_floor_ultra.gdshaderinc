// LUT of static contacts only. Dynamic actor and foot shadows are still evaluated.
uniform sampler2D static_floor_field_u : repeat_disable, filter_linear;
vec3 static_floor_u(vec2 p) {
 vec3 b=texture(static_floor_field_u,(p-vec2(-5.5,-3.0))/vec2(11.,8.)).rgb;
 return vec3(.40*b.r,.65+.35*b.g,b.b);
}
