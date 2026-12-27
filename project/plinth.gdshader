shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 vec2 p=UV-.5;
 float d=length(p);
 float disc=1.-smoothstep(.303,.305,d);
 float neon=exp(-pow(abs(d-.303)*69.,2.));
 float glow=exp(-pow(abs(d-.303)*17.,2.));
 ALBEDO=mix(vec3(.19,.62,.56),vec3(.155,.22,.24)+.135*d,disc)+vec3(.39,.76,.61)*neon+vec3(.02,.2,.17)*glow;
 // The disc and contact shadows rotate with the model.
 vec2 q=vec2(abs(p.x),p.y)*1.24;
 float heel=length((q-vec2(.064,-.052))/vec2(.040,.061));
 float ball=length((q-vec2(.074,.083))/vec2(.057,.072));
 float contact=min(heel,ball);
 ALBEDO*=1.-.52*exp(-contact*contact*.75)-.33*exp(-contact*contact*.23);
 if(!OUTPUT_IS_SRGB)ALBEDO=pow(max(ALBEDO,vec3(.001)),vec3(2.2));
 ALPHA=max(disc,.53*glow+.47*neon);
}
