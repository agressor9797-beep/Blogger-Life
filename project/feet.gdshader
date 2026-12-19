shader_type spatial;
uniform vec3 tint:source_color;
varying vec3 rest;
void vertex(){rest=VERTEX;}
void fragment(){
 float nail=UV.x;
 vec3 skin=OUTPUT_IS_SRGB?vec3(.722,.592,.541):vec3(.479,.310,.254);
 vec3 plate=OUTPUT_IS_SRGB?vec3(.788,.514,.484):vec3(.584,.227,.20);
 float pad=(1.-smoothstep(.005,.033,rest.y))*.22;
 float toes=smoothstep(.08,.145,rest.z);
 float crease=exp(-pow(abs(rest.z-.109)*92.,2.))*toes;
 skin*=vec3(1.+pad*.26,1.-.28*pad-.034*toes,1.-.21*pad);
 ALBEDO=tint*mix(skin*(1.-.20*crease),plate,nail);
 ROUGHNESS=mix(.65,.43,nail);
 SPECULAR=mix(.285,.33,nail);
}
