shader_type spatial;
render_mode cull_disabled;
uniform sampler2D jersey:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rib:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 main_dye:source_color;
uniform vec3 inset:source_color;
uniform vec3 contrast:source_color;
uniform vec3 line:source_color;
uniform vec3 band:source_color;
void fragment(){
 int zone=int(floor(UV2.x+.5));
 vec3 base=zone==0?main_dye:zone==1?contrast:zone==2?inset:zone==3?line:zone==4?vec3(.82,.51,.21):zone==5?band:contrast;
 vec2 stitch=UV*vec2(40.,27.);
 vec4 yarn=texture(jersey,stitch);
 vec4 knit=texture(rib,UV*vec2(30.,25.));
 float grain=zone==5?knit.r:yarn.r;
 float pitch=zone==5?UV.x*560.:UV.x*1360.+UV.y*520.;
 float fade=1.-smoothstep(.15,.55,fwidth(pitch));
 float groove=cos(6.283185*pitch)*fade;
 float wave=sin(UV.x*161.+sin(UV.y*206.)*1.35);
 bool pin=zone==4;
 ALBEDO=base*(pin?1.:.875+.21*grain+(zone==5?.15:.036)*groove+.003*wave);
 METALLIC=pin?.83:0.;
 ROUGHNESS=pin?.235:zone==3?.39:clamp(.64+.17*grain+.05*groove,.46,.88);
 SPECULAR=pin?.52:.32;
 RIM=pin?0.:.115;
 RIM_TINT=.82;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 // Reconstruct tangent frame from metric panel coordinates. Filter individual
 // ribs as they get smaller than a screen pixel.
 vec3 px=dFdx(VERTEX),py=dFdy(VERTEX);
 vec2 dx=dFdx(UV),dy=dFdy(UV);
 vec3 du=cross(py,NORMAL)*dx.x+cross(NORMAL,px)*dy.x;
 vec3 dv=cross(py,NORMAL)*dx.y+cross(NORMAL,px)*dy.y;
 float gain=inversesqrt(max(1.e-20,max(dot(du,du),dot(dv,dv))));
 vec2 thread=vec2(0.);
 if(zone==5)thread=vec2(.34*sin(pitch*6.283185)*fade,.055*(knit.g-.5));
 if(zone<=2)thread=vec2(.08*sin(pitch*6.283185)*fade,.135*(yarn.g-.5));
 NORMAL=normalize(NORMAL+gain*(du*thread.x+dv*thread.y));
}
