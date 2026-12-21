shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_disabled;
#include "res://sunset_rim54.gdshaderinc"
uniform sampler2D fibers: repeat_enable,filter_linear_mipmap;
uniform vec3 tint:source_color;
uniform vec3 tips:source_color;
uniform vec4 locks;
uniform float density;
uniform float face_width;
uniform int style;
uniform float length_delta;
uniform vec3 guide[66];
uniform vec4 garment;
uniform mat4 head_in_chest;
uniform mat4 chest_pose;
vec3 strand(float lane,float row){
 int a=int(floor(lane))*6+min(4,int(floor(row)));
 float v=row-float(min(4,int(floor(row))));
 return mix(mix(guide[a],guide[a+1],v),mix(guide[a+6],guide[a+7],v),fract(lane));
}

vec3 garment_contact(vec3 p,bool front){
 float y=p.y;
 float width=1.-smoothstep(garment.z-.015,garment.z+.046,abs(p.x));
 float active_area=width*smoothstep(.98,1.09,y)*(1.-smoothstep(1.39,1.47,y));
 float shoulder=smoothstep(.085,.15,abs(p.x))*width*smoothstep(1.235,1.34,y)*(1.-smoothstep(1.365,1.43,y));
 if(front){
  float limit=mix(garment.y,.026,smoothstep(1.265,1.408,y));
  limit*=1.-.52*smoothstep(.105,.18,abs(p.x));
  p.z=mix(p.z,max(p.z,max(limit+.007,shoulder*(.063+max(0.,garment.z-.21)))),active_area);
 }else{
  float depth=mix(garment.w,garment.x,smoothstep(1.15,1.29,y))-.05*smoothstep(1.36,1.46,y);
  // Soft depth constraint preserves the order of the lock layers at the hood.
  float limit=-max(depth+.008,shoulder*.128);
  float separation=limit-p.z;
  float outer=limit-.5*(separation+sqrt(separation*separation+.00042));
  p.z=mix(p.z,outer,active_area);
 }
 return p;
}

varying float gradient;
varying vec3 direction;
varying float shaft_mask;
varying vec3 outer_lock_n55;
varying float shift_mask;
void vertex(){
 int zone=int(floor(UV2.x));
 float u=clamp(UV2.y,0.,1.);
 vec3 p=VERTEX;
 float base=p.y;
 float side=smoothstep(.072,.11,abs(p.x));
 bool front=zone==1;
 bool tail=zone==3;
 float lane=front?(p.x<0.?7.+.999*(1.-side):9.+.999*side):clamp(3.+p.x*18.,0.,5.999);
 if(tail)lane=3.;
 float f=smoothstep(0.,1.,u);
 float width=1.+face_width*smoothstep(1.43,1.54,p.y);
 p.x*=width*(1.+max(-.023,locks.x)+density*f*.62);
 p.z*=1.+max(-.018,locks.x);
 if(zone==1 || zone==2 || tail){
  float scale=front?.47:1.;
  p.y+=length_delta*f*scale;
  vec3 bend=strand(lane,u*5.)*smoothstep(.0,.24,u);
  p+=bend;
  if(zone==2 && style!=2){
   float hood=smoothstep(.15,.18,garment.x);
   p.z-=hood*.014*(1.-smoothstep(1.39,1.47,base))*(1.-smoothstep(.0,.24,1.38-base));
  }
 }else if(zone==4){
  p+=guide[20]*.09*f;
 }
 vec3 chest=(head_in_chest*vec4(p,1.)).xyz;
 if((zone==1 || zone==2 || tail) && u>.001){
  chest=mix(chest,garment_contact(chest,front),smoothstep(.0,.18,u));
 }
 VERTEX=(chest_pose*vec4(chest,1.)).xyz;
 mat3 frame=mat3(chest_pose)*mat3(head_in_chest);
 NORMAL=normalize(frame*NORMAL);
 TANGENT=normalize(frame*TANGENT);
 BINORMAL=normalize(frame*BINORMAL);
 gradient=zone==0?.21*UV.y:mix(.06,1.,smoothstep(.11,.98,UV.y));
 if(zone==4)gradient*=.72;
 window55=vec4(0.);
 outer_lock_n55=vec3(0.,0.,1.);
 if(room_rim54>.001){
  window55=sample_window55((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,mat3(VIEW_MATRIX));
  // Continuous outer hair mantle, not the alternating front/back normals
  // of individual ribbon edges; avoid glittering wires at the 50% profile.
  vec3 radial=vec3(p.x*6.4,max(p.y-1.57,0.)*9.+.012,(p.z+.017)*6.9);
  outer_lock_n55=normalize(mat3(MODELVIEW_MATRIX)*frame*normalize(radial));
 }
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 direction=normalize(BINORMAL);
 float seed=fract(UV2.x);
 // Fiber atlas: bundled pigment (R), signed cross-fibre slope (G), shaft
 // thickness (B). One mip-filtered fetch, fixed to the authored lock coordinates.
 vec3 fiber=texture(fibers,vec2(UV.x*.38+seed,UV.y),atelier_texture_bias).rgb;
 shaft_mask=fiber.b;
 shift_mask=fiber.g-.5;
 vec3 natural=OUTPUT_IS_SRGB?vec3(.365,.244,.193):vec3(.110,.048,.031);
 vec3 color=mix(natural*tint,tips*.62,locks.w*gradient);
 float shadow=1.-(.14+locks.z)*(1.-smoothstep(.0,.36,UV.y));
 ALBEDO=color*shadow*(.83+.30*seed)*(.57+.88*fiber.r);
 ALBEDO*=mix(vec3(.955,.94,.93),vec3(1.055,1.035,1.015),fiber.b);
 if(UV2.x>5.)ALBEDO=vec3(.065,.033,.039);
 NORMAL=normalize(NORMAL+.37*(fiber.g-.5)*TANGENT);
 if(room_rim54>.001 && UV2.x<5.){
  vec3 n=normalize(NORMAL);
  vec3 envelope=normalize(mix(outer_lock_n55,n,.24));
  vec3 t=light_terms55(envelope,VIEW,window55.xyz);
  // A soft fibre-aligned sheen, separated from edge transmission. Atlas masks
  // modulate both; this does not add a flat colored stripe along every strand.
  vec3 half_vec=normalize(window55.xyz+VIEW+vec3(.0001));
  float dot_f=dot(direction,half_vec)+.17*dot(n,half_vec)+.08*shift_mask;
  float sheen=max(1.-dot_f*dot_f,0.);
  sheen*=sheen; sheen*=sheen; sheen*=sheen;
  vec3 body=ALBEDO*(vec3(.28,.22,.21)+vec3(.99,.53,.27)*t.x);
  float mask_f=.39+.61*fiber.b;
  vec3 shaft=vec3(.34,.17,.071)*t.z*sheen*(.35+.65*fiber.r);
  vec3 edge=vec3(.61,.363,.171)*t.y;
  EMISSION=room_rim54*window55.w*(body+mask_f*(shaft+edge));
 }
 ROUGHNESS=.62;
 SPECULAR=.2;
}
void light(){
 vec3 h=normalize(LIGHT+VIEW);
 float nl=max(0.,dot(NORMAL,LIGHT));
 // Two broad, slightly offset longitudinal reflection lobes break up a
 // varnished band while letting the locks read against the crown.
 float a=dot(normalize(direction+(.19+.11*shift_mask)*NORMAL),h);
 float b=dot(normalize(direction-(.17-.07*shift_mask)*NORMAL),h);
 float primary=pow(max(0.,1.-a*a),30.);
 float secondary=pow(max(0.,1.-b*b),12.);
 DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*(nl*.87+.13)/PI;
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*nl*(.022*primary+
  vec3(.024,.020,.017)*secondary)*(.67+.62*shaft_mask);
}
