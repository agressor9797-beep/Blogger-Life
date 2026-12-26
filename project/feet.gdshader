shader_type spatial;
#include "res://hosiery.gdshaderinc"
#include "res://sunset_rim54.gdshaderinc"
uniform vec3 tint:source_color;
varying vec3 rest;
void vertex(){
 rest=VERTEX;
 window55=vec4(0.);
 if(room_rim54>.001)window55=sample_window55((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,mat3(VIEW_MATRIX));
}
void fragment(){
 float nail=UV.x;
 vec3 skin=OUTPUT_IS_SRGB?vec3(.722,.592,.541):vec3(.479,.310,.254);
 vec3 plate=OUTPUT_IS_SRGB?vec3(.788,.514,.484):vec3(.584,.227,.20);
 float pad=(1.-smoothstep(.005,.033,rest.y))*.22;
 float toes=smoothstep(.08,.145,rest.z);
 float crease=exp(-pow(abs(rest.z-.109)*92.,2.))*toes;
 skin*=vec3(1.+pad*.26,1.-.28*pad-.034*toes,1.-.21*pad);
 ALBEDO=tint*mix(skin*(1.-.20*crease),plate,nail);
 ROUGHNESS=mix(.73,.42,nail);
 SPECULAR=mix(.179,.26,nail);
 if(hosiery_mode!=0){
  // Bare toes share the leg textile; nail highlights should not shine through it.
  // Original UV.y stores bind-space height exactly, including the ankle seam.
  vec3 bind_p=vec3(UV2.x,UV.y,UV2.y);
  vec3 layer=hosiery_mode==3 ? hose_nylon_layer(bind_p,VERTEX) : hose_layer(vec3(0.,UV.y,0.));
  vec3 covered_skin=tint*mix(skin*(1.-.20*crease),plate,nail*.22);
  if(hosiery_mode==3){
   // A continuous soft vamp: no separate toenail albedo or painted toe creases.
   float reinforcement=smoothstep(.087,.145,bind_p.z);
   vec3 undertone=tint*skin*(1.-.045*crease);
   covered_skin=mix(undertone,vec3(dot(undertone,vec3(.30,.58,.12))),.54*reinforcement);
  }
  ALBEDO=hose_albedo(covered_skin,layer,clamp(dot(NORMAL,VIEW),0.0,1.0));
  ROUGHNESS=hosiery_mode==3?(.71+.012*layer.b):.77;
  SPECULAR=hosiery_mode==3?.218:.215;
 }
 if(room_rim54>.001){
  float exposed=(1.-nail*.66);
  if(hosiery_mode!=0)exposed*=1.-hose_layer(vec3(0.,UV.y,0.)).r;
  EMISSION=room_rim54*exposed*skin_window55(ALBEDO,NORMAL,VIEW,VIEW_MATRIX[1].xyz,window55);
 }
}
