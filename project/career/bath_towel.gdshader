shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Matte light sage with woven edge tapes. Solid, no alpha/blended pass.
uniform vec4 terry: source_color=vec4(.76,.88,.80,1.);
uniform vec4 tape: source_color=vec4(.46,.69,.59,1.);
void fragment() {
	float u=UV.x;
	float v=UV.y;
	float yarn=sin(u*201.062)*sin(v*156.12);
	float bands=(1.-smoothstep(.011,.030,v)) + smoothstep(.962,.983,v);
	float thread=exp(-abs(u-(.106-.032*v))*102.);
	float narrow=1.-smoothstep(.003,.010,abs(v-.050));
	ALBEDO=mix(terry.rgb,tape.rgb,clamp(.65*bands+.26*thread+.27*narrow,0.,1.))*(.983+.014*yarn);
	ROUGHNESS=.93;
	SPECULAR=.16;
}
