shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_disabled;
uniform vec3 dye:source_color;
uniform float finish;
uniform float metal;
uniform int textile;
uniform sampler2D fiber:repeat_enable,filter_linear_mipmap;
uniform sampler2D base_map:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D pbr_normal:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D arm_map:repeat_enable,filter_linear_mipmap;
uniform int surface_kind;
uniform int cut;
uniform bool footwear=false;
#include "res://knit84.gdshaderinc"
uniform vec3 pleats83[24];
uniform vec4 pelvis83;
uniform vec3 thigh83[4];

// Clearance outside both thigh sections at the height of this vertex.
vec2 clear83(vec3 p,vec3 start,vec3 axis,float radius){
 float u=clamp((start.y-p.y)/max(.10,-axis.y),0.,.86);
 vec2 d=p.xz-start.xz-u*axis.xz;
 float gap=length(d);
 float push=max(0.,radius*(1.08-.20*u)+.007-gap);
 return d*(min(.065,push)/max(gap,.001));
}
vec3 tilt83(vec3 v,vec2 radial,float angle){
 float along=dot(v.xz,radial);
 float c=cos(angle),s=sin(angle);
 v.xz+=radial*(along*(c-1.)-s*v.y);
 v.y=c*v.y+s*along;
 return v;
}
uniform int cloth_profile=0;
uniform vec2 material_scale=vec2(1.);
uniform sampler2D swatch:repeat_enable,filter_linear_mipmap_anisotropic;

#include "res://sunset_rim54.gdshaderinc"
global uniform float atelier_sun68;
varying float fold;
#include "res://lock_shadow91.gdshaderinc"
void vertex(){
 window55=vec4(0.);
 if(atelier_sun68>.001)window55=sample_window55((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,mat3(VIEW_MATRIX));
 float x=UV2.x;
 float y=UV2.y;
 fold=0.;
 // Leave crotch ease at the rear saddle of tight jeans, not at the waist,
 // thighs or pockets. Stable bind-space mask + posed outward direction.
 if(cut==3){
  float rear=1.-smoothstep(-.018,.027,VERTEX.z);
  float zone=exp(-pow(abs(x)/.102,4.))*exp(-pow(abs(y-.854)/.052,4.));
  VERTEX.z-=rear*zone*.011;
  VERTEX.y-=rear*zone*.0028;
 }
 if(cut==1){
  // UV2.y is bind height on every surface, including the trim.
  // Posed azimuth keeps the inside, hem and outer panels registered.
  float t=clamp((.974-y)/.27,0.,1.);
  float free_edge=t*t*(2.-t);
  vec2 rel=VERTEX.xz-pelvis83.xz;
  float az=fract(atan(rel.x,rel.y*1.28)/6.28318530718)*24.;
  int i=min(23,int(floor(az)));
  vec3 m=mix(pleats83[i],pleats83[(i+1)%24],fract(az));
  float theta=m.y*free_edge;
  float c=cos(theta),s=sin(theta);
  mat2 r=mat2(vec2(c,-s),vec2(s,c));
  vec2 radial=normalize(r*rel+vec2(.000001));
  VERTEX.xz=pelvis83.xz+r*rel+radial*m.x*free_edge;
  VERTEX.y+=free_edge*m.z;
  vec2 a=clear83(VERTEX,thigh83[0],thigh83[1],pelvis83.w);
  vec2 b=clear83(VERTEX,thigh83[2],thigh83[3],pelvis83.w);
  VERTEX.xz+=smoothstep(.03,.59,t)*(a+b);
  float bend=m.x*(4.*t-3.*t*t)/.27;
  NORMAL.xz=r*NORMAL.xz;
  TANGENT.xz=r*TANGENT.xz;
  BINORMAL.xz=r*BINORMAL.xz;
  NORMAL=tilt83(NORMAL,radial,bend);
  TANGENT=tilt83(TANGENT,radial,bend);
  BINORMAL=tilt83(BINORMAL,radial,bend);
 }else if(cut>1){
  if(fit84>0)knit84(VERTEX,NORMAL,TANGENT,BINORMAL,vec3(x,y,VERTEX.z-back84.z));
  // Folds concentrate at the elbow, waistband and bent knee.
  float sleeve=smoothstep(.155,.24,abs(x));
  float waist=1.-smoothstep(.015,.104,abs(y-1.10));
  float elbow=1.-smoothstep(.01,.085,abs(abs(x)-.412));
  float knee=1.-smoothstep(.015,.108,abs(y-.495));
  float ankle=1.-smoothstep(.0,.072,abs(y-.205));
  float stress=cut==3?knee+.58*ankle:mix(waist,elbow,sleeve);
  float phase=mix(129.*y+15.*x,117.*x+32.*y,cut==3?0.:sleeve);
  fold=stress*(.68*sin(phase)+.32*sin(phase*1.72+.8));
  VERTEX+=NORMAL*(fold*(cut==4?.0014:.0026)+stress*.0028);
 }
 contact91=lock_shadow91(VERTEX);
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec4 weave=texture(fiber,UV*vec2(2.5,1.3),atelier_texture_bias);
 float shade=.86+.28*weave.b;
 float bump=.18;
 if(textile==7){shade=.85+.18*weave.b; bump=.105;}
 if(textile==1 || textile==4){
  float y=UV.y;
  float wash=texture(fiber,UV*vec2(1.7,.64),atelier_texture_bias).a;
  float creases=sin(42.*y+4.*cos(12.*UV.x)+wash*2.);
  shade=.84+.24*(wash-.5)+.29*(weave.b-.5)+.066*creases*smoothstep(.35,.68,y);
  if(textile==1)shade*=1.-.23*(1.-smoothstep(.15,.23,y));
  if(textile==1)shade+=.24*smoothstep(.88,.99,y);
  if(textile==4){
   float selvedge=abs(UV.x-.5);
   shade*=1.04+.26*(wash-.5)+.07*sin(31.*UV.y+3.*wash)-.24*(1.-smoothstep(.0,.072,selvedge));
   float warp66=950.*(UV.x+.43*UV.y);
   shade+=.105*sin(warp66)*(1.-smoothstep(.7,2.95,fwidth(warp66)));
  }
  bump=.43;
 }else if(textile==5 || textile==6){
  shade=.72+.50*weave.b;
  bump=.36;
 }else if(textile==2){
  shade=.74+.48*weave.a;
  bump=.31;
 }else if(textile==3){
  shade=.9+.21*weave.b;
 }
 vec2 tiling=surface_kind==2?vec2(2.4,1.3):vec2(1.7,1.);
 vec2 uv=UV*tiling;
 vec3 orm=texture(arm_map,uv,atelier_texture_bias).rgb;
 float luma=dot(texture(base_map,uv,atelier_texture_bias).rgb,vec3(.2126,.7152,.0722));
 float mid=surface_kind==0?.431:(surface_kind==1?.153:.044);
 if(OUTPUT_IS_SRGB)mid=surface_kind==0?.687:(surface_kind==1?.418:.205);
 float relief=clamp(luma/max(.01,mid),.44,1.52);
 float amount=1.-metal;
 float leather=surface_kind==2?1.:0.;
 float denim=surface_kind==1?1.:0.;
 shade*=1.+.115*fold;
 ALBEDO=dye*shade*mix(1.,relief,amount*(surface_kind==1?.64:.43));
 AO=mix(1.,orm.r,.58*amount);
 METALLIC=max(metal,.08*orm.b);
 ROUGHNESS=clamp(mix(finish,orm.g,.45*amount)+.095*(weave.b-.5),.19,.96);
 // Chroma-preserving white shoulder for laundry/brushed leather; not a camera filter.
 float peak=max(ALBEDO.r,max(ALBEDO.g,ALBEDO.b));
 if(footwear){
  // High-white laces and piping previously clipped into a single white strip.
  // A continuous diffuse shoulder preserves leather/foam separation under bright light.
  float knee=OUTPUT_IS_SRGB?.47:.19;
  float span=OUTPUT_IS_SRGB?.32:.30;
  float d=max(0.,peak-knee);
  ALBEDO*=min(1.,(knee+span*d/(span+d))/max(peak,.0001));
 }else{
  ALBEDO*=1.-.13*smoothstep(OUTPUT_IS_SRGB?.68:.43,1.,peak)*amount;
 }
 if(metal<.5){
  ROUGHNESS=clamp(ROUGHNESS+.074-.11*leather-.025*denim-.035*fold,.36,.91);
  SPECULAR=.175+.115*leather+.035*denim;
  RIM=.095*(1.-leather);
  RIM_TINT=.85;
 }
 // Profile is uniform per draw. Several finishes replace NORMAL_MAP completely.
 vec3 n=vec3(.5,.5,1.);
 if(cloth_profile!=2 && cloth_profile!=3 && cloth_profile!=5 && cloth_profile!=6 && cloth_profile!=7){
  n=texture(pbr_normal,uv,atelier_texture_bias).rgb;
 }
 NORMAL_MAP=vec3(n.rg+(weave.rg-.5)*bump,n.b);
 // Do not amplify very small leather pores or brushed-metal/denim sparkle.
 NORMAL_MAP_DEPTH=amount*(surface_kind==2?.22:(surface_kind==1?.43:.34));
 if(metal>.5){ROUGHNESS=max(.44,ROUGHNESS);SPECULAR=.29;}
 if(cloth_profile!=0){
  // All swatches are original, tileable linear data. Packed A: coverage;
  // RG: yarn, pore or nap slopes. Mip footprints filter them at room distance.
  vec2 xy=UV*material_scale;
  if(cloth_profile==6 || cloth_profile==9)xy*=vec2(1.8,1.);
  vec4 micro=vec4(.5,.5,1.,.5);
  if(cloth_profile!=4 && cloth_profile!=7){micro=texture(swatch,xy,atelier_texture_bias);}
  // Integrating a normal/height texture alone does not fully remove lobe
  // shimmer when the repeat approaches 1–2 screen pixels. Narrow the
  // micro-lobe contrast before the Nyquist edge, retaining the bulk finish.
  vec2 cycles=cloth_profile==8?vec2(24.):(cloth_profile==1?vec2(16.,12.):(cloth_profile==9||cloth_profile==6?vec2(20.,31.):vec2(17.)));
  vec2 projected=fwidth(xy)*cycles;
  float resolved=1.-smoothstep(.16,.54,max(projected.x,projected.y));
  micro=mix(vec4(.5,.5,1.,.5),micro,resolved);
  float coverage=micro.a-.5;
  if(cloth_profile==1 || cloth_profile==8 || cloth_profile==9){
   float woven=cloth_profile==8? .12:(cloth_profile==9?.15:.14);
   ALBEDO*=1.+woven*coverage;
   NORMAL_MAP.rg+=(micro.rg-.5)*(cloth_profile==8?.34:.46);
   NORMAL_MAP_DEPTH=cloth_profile==8?.39:.42;
   ROUGHNESS=clamp(.855+.06*coverage-.035*fold,.77,.93);
   SPECULAR=cloth_profile==8?.165:.143;
   // Cloth relief at two scales. Preserve the filtered yarn atlas at close range.
   if(!footwear){
    float phase66=cloth_profile==8?dot(xy,vec2(4.,2.)):xy.x*(cloth_profile==9?3.:6.);
    float relief66=cos(phase66*6.283185)*(1.-smoothstep(.13,.5,fwidth(phase66)));
    float fiber66=cloth_profile==9?.105:(cloth_profile==8?.049:.018);
    ALBEDO*=1.+fiber66*relief66+.095*coverage;
    NORMAL_MAP.rg+=(micro.rg-.5)*.14+vec2(.065,-.035)*relief66;
    ROUGHNESS-=.045*relief66+(cloth_profile==8?.09:.028);
    SPECULAR=cloth_profile==8?.214:.174;
    RIM=cloth_profile==8?.053:.062;
    RIM_TINT=.75;
   }else{ RIM=.065; }
  }else if(cloth_profile==2){
   // Matte moulded EVA does not inherit jersey AO/weave, nor leather pores.
   ALBEDO=dye*(.79+.060*coverage);
   NORMAL_MAP=micro.rgb;
   NORMAL_MAP_DEPTH=.125;
   AO=1.;
   METALLIC=0.;ROUGHNESS=.87+.052*coverage;SPECULAR=.14;RIM=.016;
  }else if(cloth_profile==3){
   // The fuzzy split side: diffused broad edge light and filtered fibre direction.
   ALBEDO=mix(ALBEDO,dye*.80,.49)*(1.+.145*coverage);
   NORMAL_MAP=micro.rgb;NORMAL_MAP_DEPTH=.22;
   METALLIC=0.;ROUGHNESS=.895+.055*coverage;SPECULAR=.135;RIM=.12;RIM_TINT=.83;
  }else if(cloth_profile==4){
   // Finished leather: coherent, broad highlight, not the soft matte suede lobe.
   NORMAL_MAP=n;NORMAL_MAP_DEPTH=.21;
   ROUGHNESS=clamp(.47+.198*orm.g-.025*fold,.48,.72);
   SPECULAR=.265;RIM=.015;METALLIC=0.;
   if(!footwear){
    // Retain broad highlights on the jacket with a broken pore-scale reflection.
    NORMAL_MAP_DEPTH=.32;
    ROUGHNESS=clamp(.315+.225*orm.g+.09*(weave.a-.5)-.034*fold,.35,.60);
    SPECULAR=.315;
    ALBEDO*=.955+.12*(weave.a-.5);
   }
  }else if(cloth_profile==5){
   // Hardware is its own opaque metal, never stamped with cotton/jersey AO.
   ALBEDO=dye*(.86+.031*coverage);NORMAL_MAP=micro.rgb;NORMAL_MAP_DEPTH=.13;AO=1.;
   METALLIC=.80;ROUGHNESS=.53+.055*coverage;SPECULAR=.27;RIM=0.;
  }else if(cloth_profile==6){
   // Woven trim keeps its distinction from the shell even after recolouring.
   NORMAL_MAP=micro.rgb;NORMAL_MAP_DEPTH=.22;ROUGHNESS=.79+.05*coverage;
   ALBEDO*=1.+.115*coverage;SPECULAR=.165;RIM=.048;METALLIC=0.;
  }else if(cloth_profile==7){
   // Cabochon on the belt is a stone, not the cotton assigned by the importer.
   ALBEDO=dye*(.96+.04*(orm.r-.5));NORMAL_MAP=vec3(.5,.5,1.);NORMAL_MAP_DEPTH=0.;
   METALLIC=0.;ROUGHNESS=.33;SPECULAR=.39;AO=1.;RIM=.015;
  }
 }
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 if(!footwear && metal<.5){
  // Distinct response of rib, cotton, denim and nappa to the same lights.
  // Warp spacing comes from the actual panel dimensions in uv_metres.json.
  vec2 panel=UV*material_scale;
  float nv=clamp(dot(NORMAL,VIEW),0.,1.);
  float skim=(1.-nv)*(1.-nv);
  if(cloth_profile==9 || cloth_profile==1 || cloth_profile==8){
   bool rib=cloth_profile==9;
   bool twill=cloth_profile==8;
   float course=twill?dot(panel,vec2(12.,-8.)):panel.x*(rib?9.:14.);
   float cycles=fwidth(course);
   float vis=1.-smoothstep(.17,.48,cycles);
   float turn=course*6.283185;
   vec2 ridge=vec2(cos(turn),sin(turn))*vis;
   float coverage=clamp(.5+.5*ridge.x,0.,1.);
   // Tangent tilt is the derivative of the yarn crest, a quarter cycle
   // away from its value. Rougher recessed yarn catches less direct light.
   vec2 warp=twill?vec2(.832,-.555):vec2(1.,0.);
   NORMAL_MAP.rg+=warp*ridge.y*(rib?.26:(twill?.15:.085));
   ALBEDO*=1.+ridge.x*(rib?.145:(twill?.086:.046));
   ROUGHNESS=clamp(ROUGHNESS-.092*coverage-.023*skim,.56,.94);
   SPECULAR+=rib?.12:(twill?.06:.036);
   RIM=(rib?.18:(twill?.084:.153))*(.84+.16*coverage);
   RIM_TINT=rib?.43:.77;
   // Lightly tinted warp fibres of indigo denim. Keep the seams intact.
   if(twill && surface_kind==1){
    ALBEDO*=vec3(.78,.845,.92)*(1.+.21*(weave.a-.5));
    ALBEDO=mix(ALBEDO,vec3(.72,.76,.81),.073*coverage*max(0.,weave.b-.27));
   }
  }else if(cloth_profile==4){
   // Oiled hide, with a second broad reflection over a fine pore layer.
   float pore=weave.a-.5;
   NORMAL_MAP.rg+=.17*(weave.rg-.5);
   NORMAL_MAP_DEPTH=.39;
   SPECULAR=.343;
   ROUGHNESS=clamp(ROUGHNESS+.074+.08*pore,.43,.69);
   CLEARCOAT=.149+.06*pore;
   CLEARCOAT_ROUGHNESS=.467+.13*pore;
  }
 }
#endif
 if(atelier_sun68>.001){
  vec3 t68=light_terms55(normalize(NORMAL),VIEW,window55.xyz);
  EMISSION+=atelier_sun68*window55.w*(ALBEDO*vec3(.36,.173,.079)*t68.x+vec3(.28,.132,.061)*t68.y);
 }
 ALBEDO*=1.-.23*contact91;
}
