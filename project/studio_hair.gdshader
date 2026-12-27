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
uniform vec3 guide[108];
uniform vec4 garment;
uniform vec4 sleeves[4]; // L shoulder, L elbow, R shoulder, R elbow (xyz, radius)
uniform float pink_hood_depth=0.;
uniform mat4 head_in_chest;
uniform mat4 chest_pose;
// Interpolate guide displacements and their derivatives together. Endpoints
// extrapolate along the terminal segment and never cross into the next lane.
vec3 curve73(int i,int seg,float v,out vec3 slope){
 vec3 a=guide[i],b=guide[i+1];
 vec3 m0=seg==0?b-a:.5*(b-guide[i-1]);
 vec3 m1=seg==4?b-a:.5*(guide[i+2]-a);
 vec3 c=3.*(b-a)-2.*m0-m1;
 vec3 d=m0+m1-2.*(b-a);
 slope=m0+v*(2.*c+3.*v*d);
 return a+v*(m0+v*(c+v*d));
}
vec3 strand63(float lane,float row,out vec3 du,out vec3 dl){
 int seg=min(4,int(floor(row)));
 int a=int(floor(lane))*6+seg;
 float v=row-float(seg),w=fract(lane);
 vec3 da,db;
 vec3 first=curve73(a,seg,v,da);
 vec3 second=curve73(a+6,seg,v,db);
 dl=(second-first)*(6.*w*(1.-w));
 w=w*w*(3.-2.*w);
 du=5.*mix(da,db,w);
 return mix(first,second,w);
}

// Long loose styles only. Fit the neutral fall in chest space; the guide
// offsets remain additive, so the ends can still lift away during a turn.
// Return the displacement and its vertical derivative for the fiber frame.
vec2 fall_band(float y,float lo,float hi){
 float t=clamp((y-lo)/(hi-lo),0.,1.);
 return vec2(t*t*(3.-2.*t),6.*t*(1.-t)/(hi-lo));
}
vec2 drape(float y,bool front){
 float hood=max(step(.01,pink_hood_depth),smoothstep(.15,.18,garment.x));
 if(front){
  float tuck=style==3?.080:.046;
  return -tuck*(1.-.73*hood)*(vec2(1.,0.)-fall_band(y,style==3?1.32:1.235,1.455));
 }
 // Serein has a deeper authored arc than Waves. Ease inward from the
 // nape, then turn out again over the waistband on longer settings.
 float upper=style==0?.058:.032;
 float waist=style==0?.085:.070;
 vec2 bend=upper*(vec2(1.,0.)-fall_band(y,1.318,1.524));
 bend+=(waist-upper)*(vec2(1.,0.)-fall_band(y,1.105,1.319));
 bend-=.070*(vec2(1.,0.)-fall_band(y,.926,1.089));
 vec2 hood_bend=.035*(vec2(1.,0.)-fall_band(y,1.085,1.292))-.008*(vec2(1.,0.)-fall_band(y,.980,1.089));
 return mix(bend,hood_bend,hood);
}

// A tapered capsule projected onto the chest XY plane. Use the same
// side of the sleeve for an entire card, even when the arm crosses it.
float sleeve_contact(vec3 p,float side){
 int i=p.x>=0.?0:2;
 vec4 a=sleeves[i], b=sleeves[i+1];
 if(min(a.w,b.w)<=0.)return 0.;
 vec2 axis=b.xy-a.xy;
 float axis2=max(dot(axis,axis),.0001);
 float t=clamp(dot(p.xy-a.xy,axis)/axis2,0.,1.);
 vec4 q=mix(a,b,t);
 vec2 d=p.xy-q.xy;
 float r2=q.w*q.w;
 float d2=dot(d,d);
 // Ease into the existing garment just beyond the sleeve edge.
 float rim=1.-smoothstep(.85*r2,1.55*r2,d2);
 // The projected cross-section widens when the arm swings toward
 // the camera. Include the taper in the slope of the contact surface.
 float slope=side*(b.z-a.z)+(b.w-a.w);
 float tilt=min(.62,slope*slope/axis2);
 float depth=sqrt(max(.0,r2-.77*d2)*(1.+tilt));
 return rim*max(0.,q.z*side+depth+.004);
}

vec3 garment_contact(vec3 p,bool front){
 float y=p.y;
 if(style==0 || style==3){
  float x=abs(p.x);
  float span=1.-smoothstep(garment.z-.018,garment.z+.041,x);
  float band=span*smoothstep(.84,.96,y)*(1.-smoothstep(1.40,1.49,y));
  float edge=smoothstep(.075,.164,x);
  float bound;
  if(front){
   float bust=garment.y-.010-.025*(1.-smoothstep(1.115,1.196,y));
   bound=mix(bust,.036,smoothstep(1.20,1.408,y))*(1.-.32*edge);
   bound=max(bound,edge*(.071+max(0.,garment.z-.21)));
   if(pink_hood_depth>0.)bound=max(bound,.081+.8*(pink_hood_depth-.181)+.080*(1.-smoothstep(1.215,1.388,y)));
  }else{
   float waist=garment.w-.022;
   float back=mix(waist,garment.x-.003,smoothstep(1.095,1.30,y));
   back-=.035*smoothstep(1.34,1.45,y);
   back+=.095*(1.-smoothstep(.895,1.076,y));
   bound=back*(1.-.21*edge);
   bound=max(bound,edge*(.103+max(0.,garment.z-.21))*smoothstep(1.19,1.33,y));
   if(pink_hood_depth>0.){
    float hood=smoothstep(1.095,1.278,y)*(1.-smoothstep(1.29,1.507,y));
    bound=max(bound,pink_hood_depth-.062+.062*hood+.019*(1.-smoothstep(.96,1.09,y)));
   }
  }
  // Rounded one-sided stop. Only compress the inner layer at contact.
  float sign_z=front?1.:-1.;
  float gap=sign_z*p.z-bound-.003;
  float push=band*.5*(sqrt(gap*gap+.000144)-gap);
  if(x>.078 && y>1.015 && y<1.46){
   float sleeve=sleeve_contact(p,sign_z);
   float weight=smoothstep(.078,.105,x)*smoothstep(1.015,1.075,y)*(1.-smoothstep(1.415,1.46,y));
   float overlap=sleeve-sign_z*p.z-push;
   // C1 positive part without a second offset outside the contact zone.
   push+=weight*smoothstep(0.,.012,sleeve)*max(0.,overlap)*smoothstep(0.,.006,overlap);
  }
  p.z+=sign_z*push;
  return p;
 }
 float width=1.-smoothstep(garment.z-.015,garment.z+.046,abs(p.x));
 float active_area=width*smoothstep(.98,1.09,y)*(1.-smoothstep(1.39,1.47,y));
 float shoulder=smoothstep(.085,.15,abs(p.x))*width*smoothstep(1.235,1.34,y)*(1.-smoothstep(1.365,1.43,y));
 if(front){
  float limit=mix(garment.y,.026,smoothstep(1.265,1.408,y));
  limit*=1.-.52*smoothstep(.105,.18,abs(p.x));
  // Round the bend over the collar without reducing the clearance.
  float gap66=p.z-max(limit+.007,shoulder*(.063+max(0.,garment.z-.21)));
  float cushion66=max(.0,.026-abs(gap66));
  p.z+=active_area*(max(.0,-gap66)+cushion66*cushion66/.104);
 }else{
  float depth=mix(garment.w,garment.x,smoothstep(1.15,1.29,y))-.05*smoothstep(1.36,1.46,y);
  // Soft depth constraint preserves the order of the lock layers at the hood.
  float limit=-max(depth+.008,shoulder*.128);
  float separation=limit-p.z;
  float outer=limit-.5*(separation+sqrt(separation*separation+.00042));
  p.z=mix(p.z,outer,active_area);
 }
 if(pink_hood_depth>0.){
  float x=abs(p.x);
  if(front){
   float collar=smoothstep(.075,.098,x)*(1.-smoothstep(.12,.15,x))*smoothstep(1.30,1.34,y)*(1.-smoothstep(1.40,1.44,y));
   p.z+=collar*max(0.,(.086+.8*(pink_hood_depth-.181))-p.z);
  }else{
   float hood=(1.-smoothstep(.065,.115,x))*smoothstep(1.17,1.22,y)*(1.-smoothstep(1.34,1.40,y));
   p.z-=hood*max(0.,p.z+pink_hood_depth+.006);
  }
 }
 return p;
}

varying float gradient;
varying vec3 direction;
varying float shaft_mask;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
varying float focus94;
#endif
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
 vec3 delta_u=vec3(0.),delta_x=vec3(0.);
 float width=1.+face_width*smoothstep(1.43,1.54,p.y);
 p.x*=width*(1.+max(-.023,locks.x)+density*f*.62);
 p.z*=1.+max(-.018,locks.x);
 if(zone==1 || zone==2 || tail){
  float scale=front?.47:1.;
  p.y+=length_delta*f*scale;
  vec3 deriv_u,deriv_lane;
  vec3 raw=strand63(lane,u*5.,deriv_u,deriv_lane);
  // UV2.x is constant across each authored ribbon. Mixing derivatives
  // with the same weight preserves shading as the outer layer separates.
  if(!front && (style==0 || style==1 || style==3)){
   vec3 fly_u,fly_x;
   vec3 fly=strand63(11.+lane,u*5.,fly_u,fly_x);
   float weight82=smoothstep(.19,.97,fract(UV2.x));
   // Keep the layers together near the root. Release the outer veil
   // gradually, carrying the blend derivative into the specular frame.
   if(style==0 || style==3){
    float v=clamp((u-.14)/.68,0.,1.);
    float slope=weight82*.76*6.*v*(1.-v)/.68;
    weight82*=.24+.76*v*v*(3.-2.*v);
    vec3 rate=(fly-raw)*slope;
    deriv_u+=rate;
    fly_u+=rate;
   }
   raw=mix(raw,fly,weight82);
   deriv_u=mix(deriv_u,fly_u,weight82);
   deriv_lane=mix(deriv_lane,fly_x,weight82);
  }
  float mask=smoothstep(.0,.24,u);
  // Short wisps have their own normalized u, but must not inherit the
  // full displacement of a chest-length tip beside the nose.
  float temple=front && (style==0 || style==3)?1.-smoothstep(1.38,1.492,base):1.;
  mask*=temple;
  // Spread the loose ends and bias each lock by its stable atlas key.
  float bundle=fract(UV2.x)-.5;
  float loose=tail?.65:(front?.30:1.);
  float fan=loose*(.054*VERTEX.x+.012*bundle);
  float depth=loose*(.011+.012*bundle)*(front?-1.:1.);
  vec3 volume=vec3(fan,0.,-depth);
  float fullness=f*(1.55-.85*u);
  p+=raw*mask+volume*fullness;
  float nu=clamp(u/.24,0.,1.);
  delta_u=deriv_u*mask+raw*(temple*6.*nu*(1.-nu)/.24);
  delta_u+=6.*u*(1.-u)*vec3(VERTEX.x*width*density*.62,length_delta*scale,0.);
  delta_u+=volume*(6.*u*(1.-u)*(1.55-.85*u)-.85*f);
  float sx=clamp((abs(VERTEX.x)-.072)/.038,0.,1.);
  float d_lane_x=front?.999*6.*sx*(1.-sx)/.038:
   ((3.+VERTEX.x*18.>0. && 3.+VERTEX.x*18.<5.999)?18.:0.);
  if(!tail)delta_x=mask*deriv_lane*d_lane_x;
  delta_x.x+=.054*loose*fullness;
  if(zone==2 && style!=2 && style!=0 && style!=3){
   float hood=smoothstep(.15,.18,garment.x);
   p.z-=hood*.014*(1.-smoothstep(1.39,1.47,base))*(1.-smoothstep(.0,.24,1.38-base));
  }
 }else if(zone==4){
  p+=guide[20]*.09*f;
 }
 vec2 bend=vec2(0.);
 vec3 chest=(head_in_chest*vec4(p,1.)).xyz;
 if((zone==1 || zone==2 || tail) && u>.001){
  if(!tail && (style==0 || style==3)){
   bend=drape(chest.y,front);
   float veil=smoothstep(.22,.96,fract(UV2.x));
   bend*=1.-.16*veil;
   chest.z+=bend.x;
  }
  chest=mix(chest,garment_contact(chest,front),smoothstep(.0,.18,u));
 }
 VERTEX=(chest_pose*vec4(chest,1.)).xyz;
 mat3 frame=mat3(chest_pose)*mat3(head_in_chest);
 if(zone==1 || zone==2 || tail){
  // COLOR_0 encodes the locally baked, area-weighted spatial gradient of u
  // on this exact authored vertex fan. Transport the two tangent vectors
  // with the deformation Jacobian, reconstruct N preserving UV handedness.
  // This includes stretch, length and spring curvature, not collar Jacobian.
  vec3 grad_u=(COLOR.rgb*255.-128.)*.125;
  vec3 t0=TANGENT,b0=BINORMAL;
  float handed=dot(cross(t0,b0),NORMAL)<0.?-1.:1.;
  vec3 t=t0+delta_u*dot(grad_u,t0)+delta_x*t0.x;
  vec3 b=b0+delta_u*dot(grad_u,b0)+delta_x*b0.x;
  if(bend.y!=0.){
   mat3 relative=mat3(head_in_chest);
   vec3 dz=transpose(relative)*vec3(0.,0.,bend.y);
   t+=dz*(relative*t).y;
   b+=dz*(relative*b).y;
  }
  vec3 q=cross(t,b);
  if(dot(q,q)>.0001){
   NORMAL=normalize(q)*handed;
   TANGENT=normalize(t);
   BINORMAL=normalize(cross(NORMAL,TANGENT))*handed;
  }
 }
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
 // Pigment and cuticle variation stay glued to the lock through motion.
 float ribbon=sin(17.*UV.x+12.*seed+1.6*sin(5.*UV.y+seed*6.));
 shaft_mask=fiber.b*(1.+.18*ribbon);
 shift_mask=fiber.g-.5+.38*(seed-.5)+.22*ribbon;
 vec3 natural=OUTPUT_IS_SRGB?vec3(.365,.244,.193):vec3(.110,.048,.031);
 vec3 base_dye=natural*tint;
 if(style==0 && min(tint.r,min(tint.g,tint.b))<.998)base_dye=tint*.78;
 vec3 color=mix(base_dye,tips*.62,locks.w*gradient);
 // Preserve highlight headroom on very light dyes under the studio key.
 if(style==0)color*=1.-.23*smoothstep(.31,.77,dot(color,vec3(.2126,.7152,.0722)));
 // A softer contrast between adjacent Serein cards keeps the broad
 // highlight continuous while retaining the fine atlas grain.
 float pigment=(.84+.34*seed)*(.40+1.26*fiber.r);
 if(style==0){
  // Separate fine pigment from large clump contrast within the same fetch.
  pigment=(.94+.12*seed)*(.56+.93*fiber.r);
  shift_mask*=.74;
  shaft_mask=mix(shaft_mask,.55,.23);
 }
 float shadow=1.-(.205+locks.z)*(1.-smoothstep(.0,.36,UV.y));
 ALBEDO=color*shadow*pigment*(1.+.075*ribbon);
 ALBEDO*=mix(vec3(.955,.94,.93),vec3(1.055,1.035,1.015),fiber.b);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 // The two atlases have a different mean pigment. Mip filtering the second
 // octave at grazing angles keeps the detail attached to the moving guide.
 vec2 fine_uv=vec2(1.09*UV.x+seed*.83,.87*UV.y+.11*seed);
 vec3 fine=texture(fibers,fine_uv).rgb;
 float thread=fine.r-(style==0?.665:.481);
 float footprint=max(fwidth(fine_uv.x),fwidth(fine_uv.y)*.20);
 focus94=1.-smoothstep(.004,.036,footprint);
 float root=1.-smoothstep(.015,.235,UV.y);
 ALBEDO*=max(.42,1.+(.74*thread+.16*(fiber.b-.5))*focus94)*(1.-.19*root);
 shaft_mask=clamp(shaft_mask+.34*thread*focus94,0.,1.);
 shift_mask+=.31*(fine.g-.5)*focus94;
 // Perturb the fibre tangent a little independently of the card normal.
 direction=normalize(direction+.029*(fiber.g-.5)*TANGENT);
#endif
 if(UV2.x>5.)ALBEDO=vec3(.065,.033,.039);
 NORMAL=normalize(NORMAL+.34*(fiber.g-.5)*TANGENT);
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
  vec3 body=ALBEDO*(vec3(.18,.115,.095)+vec3(.99,.53,.27)*t.x);
  float mask_f=.39+.61*fiber.b;
  vec3 shaft=vec3(.48,.195,.078)*t.z*sheen*(.35+.65*fiber.r);
  vec3 edge=vec3(1.12,.501,.177)*t.y;
  EMISSION=room_rim54*window55.w*(body+mask_f*(shaft+edge));
 }
 // A diffuse sheen across the fibre bundle keeps dark dye readable in shade.
 if(UV2.x<5.){
  float edge65=1.-clamp(dot(NORMAL,VIEW),0.,1.);
  EMISSION+=ALBEDO*(.065+.17*edge65*edge65)*(.56+.76*fiber.b);
 }
 ROUGHNESS=.62;
 SPECULAR=.2;
}
void light(){
 // The diffuse wrap survives backlighting. Only the specular lobes vanish.
 if(ATTENUATION>0.){
 float nl=max(0.,dot(NORMAL,LIGHT));
 // Forward+ modulates the diffuse accumulator by linear albedo again.
 // Lift the fibre midtones without tinting the primary specular lobe.
 vec3 wrap_dye=OUTPUT_IS_SRGB?ALBEDO:mix(vec3(.57),ALBEDO,.43);
 DIFFUSE_LIGHT+=wrap_dye*LIGHT_COLOR*ATTENUATION*(nl*.87+.13)/PI;
 if(nl>0.){
 vec3 h=normalize(LIGHT+VIEW);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 // Cross-section visibility and cuticle tilt. A narrow, near-neutral
 // surface reflection rides above a wider lobe coloured by the pigment.
 float cos_v=clamp(dot(NORMAL,VIEW),0.,1.);
 float nh=max(dot(NORMAL,h),.0);
 float tangent_h=dot(direction,h);
 float tilt=.125+.145*shift_mask;
 float a=tangent_h+tilt*nh;
 float b=tangent_h+(-.245+.085*shift_mask)*nh;
 float primary=pow(max(0.,1.-a*a),mix(34.,68.,focus94));
 float secondary=pow(max(0.,1.-b*b),16.);
 float fresnel=1.-max(.0,dot(VIEW,h));
 float f=.039+.14*fresnel*fresnel;
 vec3 dye=sqrt(max(ALBEDO,vec3(.001)));
 vec3 reflection=f*primary*mix(vec3(1.),dye,.16);
 reflection+=(.007+dye*.082)*secondary;
 float occlusion=(.36+.64*nh)*(.55+.45*cos_v);
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*nl*occlusion*reflection*(.39+1.24*shaft_mask);
#else
 // Two broad, slightly offset longitudinal reflection lobes break up a
 // varnished band while letting the locks read against the crown.
 float a=dot(normalize(direction+(.16+.16*shift_mask)*NORMAL),h);
 float b=dot(normalize(direction-(.21-.11*shift_mask)*NORMAL),h);
 float primary=pow(max(0.,1.-a*a),37.);
 float secondary=pow(max(0.,1.-b*b),12.);
 vec3 sheen_color=vec3(.079*primary)+vec3(.056,.036,.023)*secondary;
 if(style==0){
  // Let the broader secondary lobe pick up the dye, including cool colors.
  sheen_color=vec3(.092*primary)+(.034+ALBEDO*.11)*secondary;
 }
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*nl*sheen_color*(.49+.94*shaft_mask);
#endif
 }
 }
}
