// Approximated soft contact in posed model space. Two face framing
// bundles plus a broader, flatter section for the back. Zero radius
// disables all contact on styles that do not fall over the shoulders.
uniform vec4 locks91[6];
varying float contact91;
float lock_shadow91(vec3 p){
 if(locks91[0].w<=0. || p.y<.85 || p.y>1.55)return 0.;
 bool rear=p.z<-.018;
 int i=rear?4:(p.x<0.?0:2);
 vec4 a=locks91[i],b=locks91[i+1];
 float t=clamp((a.y-p.y)/max(.04,a.y-b.y),0.,1.);
 vec4 q=mix(a,b,t);
 vec3 d=p-q.xyz;
 vec3 v=d/vec3(q.w,.070,rear?.095:.083);
 float occlusion=1.-smoothstep(.10,1.35,dot(v,v));
 return occlusion*(1.-smoothstep(1.43,1.54,p.y));
}
