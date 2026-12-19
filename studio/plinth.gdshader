shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 vec2 p=UV-.5;
 float d=length(p);
 float disc=1.-smoothstep(.303,.305,d);
 float neon=exp(-pow(abs(d-.303)*69.,2.));
 float glow=exp(-pow(abs(d-.303)*17.,2.));
 ALBEDO=mix(vec3(.19,.62,.56),vec3(.155,.22,.24)+.135*d,disc)+vec3(.39,.76,.61)*neon+vec3(.02,.2,.17)*glow;
 float contact=min(length((p-vec2(-.112,.043))*vec2(1.,.57)),length((p-vec2(.07,.043))*vec2(1.,.57)));
 ALBEDO*=1.-.63*exp(-contact*contact*158.)+.31*exp(-contact*contact*740.);
 ALPHA=max(disc,.53*glow+.47*neon);
}
