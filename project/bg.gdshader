shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 p=uv-vec2(.278,.49);
 float glow=exp(-dot(p*p,vec2(19.,5.)));
 float floorlight=exp(-pow(abs(uv.y-.928)*10.,2.)-25.*p.x*p.x);
 vec3 dye=(vec3(.065,.098,.128)+glow*vec3(.17,.28,.28)+floorlight*vec3(.075,.104,.12));
 // Painted gradient values are in display space. Keep the centre soft even
 // when the viewport uses the HDR linear buffer.
 ALBEDO=OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2))*.75;
}
