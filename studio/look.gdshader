shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap,repeat_enable;
uniform vec3 dye : source_color = vec3(1.);
uniform vec3 tips : source_color;
uniform int kind;
uniform int outfit;
uniform int bottom;
uniform bool detail = true;
uniform bool band = true;
uniform vec4 locks;
uniform float roots;
uniform float ombre;
uniform float sway;
uniform float bulk;
uniform float waist;
uniform float hip;
uniform float shoulder;
uniform float gaze;
varying vec3 rest;
void vertex(){
 rest=vec3(UV2,COLOR.g-.35);
 float y=rest.y;
 float x=abs(rest.x);
 if(kind!=1 && kind!=4){
  float w=waist*exp(-pow(abs(y-1.0)*7.,2.))+hip*exp(-pow(abs(y-.82)*9.,2.))+shoulder*exp(-pow(abs(y-1.28)*10.,2.));
  VERTEX.x*=1.+w;
  VERTEX.z+=.52*w*(VERTEX.z-.024);
  if(kind==2){
   float belt=1.-smoothstep(.897,1.013,y);
   VERTEX.x*=1.-.17*belt;
   VERTEX.z-=.21*belt*(VERTEX.z-.024);
   VERTEX.z+=.018*smoothstep(.04,.13,rest.z)*smoothstep(1.,1.15,y)*(1.-smoothstep(1.2,1.33,y));
  }
 }
 if(kind==1){
  float free=1.-smoothstep(1.13,1.48,y);
  float front=smoothstep(.02,.06,rest.z);
  VERTEX.y+=free*(.36-locks.x)*.33;
  VERTEX.x+=rest.x*(locks.y-.45)*.28+sway*free;
  VERTEX.z+=front*(locks.z-.5)*.032*free;
  float clearance=.13+bulk+.086*exp(-pow(10.*abs(VERTEX.y-1.191),2.));
  float back=-.085-bulk;
  float move=mix(min(0.,back-VERTEX.z),max(-.03,(clearance-VERTEX.z)*.93),front);
  VERTEX.z+=move*(1.-smoothstep(1.26,1.427,VERTEX.y));
 }
}
// Curved nail beds expressed in the distal phalanges' bind coordinates (mm).
float nail(vec3 p,vec3 center,vec3 axis,float width){
 vec3 d=p-center;
 float along=dot(d,axis);
 return 1.-smoothstep(.85,1.08,length(vec2(length(d-axis*along)/width,along/(1.55*width))));
}
void fragment(){
 vec4 raw=texture(tex,UV);
 vec3 c=raw.rgb;
 float l=dot(c,vec3(.3,.58,.12));
 float x=abs(rest.x),y=rest.y,z=rest.z;
 float ao=clamp(COLOR.r,.36,1.);
 float r=.66;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 if(detail && kind!=4){
  vec3 p=texture(relief,UV).rgb;
  NORMAL_MAP=vec3(p.rg,1.);
  NORMAL_MAP_DEPTH=kind==0?.23:.58;
  r=mix(r,p.b,.54);
 }
 if(kind==0){
  if(y<.046 || (y>.3 && y<.85 && x<.235 && (bottom!=0 || y>.739)))discard;

  if(outfit!=0 && y>1.125 && y<(outfit==2?1.27:1.307) && x<.17)discard;
  if(outfit>=3 && y>.88 && x>.153 && x<.397)discard;
  if((outfit==3 || outfit==6) && y>1.25 && y<1.346 && x>.122)discard;
  if(outfit==2 && y>1.145 && x>.127 && x<.258)discard;
  vec2 q=vec2(x,y-1.469)*1000.;
  float mask=smoothstep(.105,.136,z);
  float lips=1.-smoothstep(.72,1.08,length((q-vec2(0.,-32.))/vec2(23.,10.)));
  float cheek=exp(-pow(length((q-vec2(43.,0.))/vec2(22.,15.)),2.));
  c=mix(c,vec3(l*1.18,l*.96,l*.85),.32)*dye*1.0;
  c*=mix(vec3(1.),vec3(1.01,.8,.82),cheek*mask);
  c*=mix(vec3(1.),vec3(.98,.65,.7),lips*mask);
  SPECULAR=.21;r=.69-lips*mask*.19;
  if(x>.37 && y<.968 && z>.19){
   vec3 finger=vec3(x,y,z)*1000.;
   float polish=nail(finger,vec3(452.,898.9,289.4),vec3(-.03,-.74,.67),4.3)
    +nail(finger,vec3(475.6,873.2,271.1),vec3(.09,-.8,.59),4.6)
    +nail(finger,vec3(482.,877.,210.6),vec3(.12,-.94,.33),3.7)
    +nail(finger,vec3(487.7,867.7,242.1),vec3(.16,-.87,.47),4.1)
    +nail(finger,vec3(391.4,943.,257.4),vec3(-.34,-.43,.84),5.);
   c=mix(c,vec3(.48,.16,.205),polish);
   r=mix(r,.35,polish);
  }
  if(band && abs(y-1.38)<.008)c=vec3(.018,.012,.021);
  if(y<.146){c=vec3(.81,.8,.82)*(.95+.05*cos(1350.*x));}
 }else if(kind==1){
  float t=1.-smoothstep(1.12,1.62,y);
  c=mix(dye,tips,smoothstep(.35,1.,t)*ombre)*(.19+3.28*l)*(1.-roots*.8*(1.-t));
  r=.54+.21*l;
  SPECULAR=.105;
  RIM=.21;
  RIM_TINT=.69;
 }else if(kind==2){
  float fold=pow(.5+.5*cos(132.*x+21.*y),5.);
  c=dye*(.7+.17*fold+.33*l);
  r=.44+.13*fold;
 }else if(kind==3){
  c=mix(c,vec3(l),.7)*vec3(1.04,1.25,1.41)+vec3(.19,.235,.29);
  if(y>.868 && y<.913){
   c=vec3(.016,.01,.018);
   r=.49;
   if(z>.084 && abs(max(x-.034,abs(y-.892)-.017))<.003){c=vec3(.8,.65,.49);METALLIC=.55;}
  }
 }else if(kind==4){
  vec2 q=vec2((x-.032)*16.-sign(rest.x)*gaze,(1.498-y)*16.);
  float d=length(q);
  float spoke=sin(atan(q.y,q.x)*73.+d*63.);
  c=mix(dye*(.63+1.25*smoothstep(-.04,.115,q.y)+.19*spoke)*(1.-.84*smoothstep(.099,.126,d)),vec3(.86,.81,.805),smoothstep(.12,.133,d));
  c=mix(vec3(.035,.015,.029),c,smoothstep(.045,.055,d));
  c+=vec3(1.5)*(1.-smoothstep(.009,.022,length(q+vec2(.04,.04))));
  c+=vec3(.48)*(1.-smoothstep(.003,.011,length(q-vec2(.035,.05))));
  ao=.78;r=.53;SPECULAR=.13;
 }else if(kind==5){
  c=vec3(.84,.84,.88)*(.36+.98*sqrt(l));
 }else if(kind==6){
  c=dye*(.17+.77*pow(l,.68));
  if(outfit==3){r=.44;if(UV.x>2.)c*=.6;}if(outfit==6){c*=vec3(.58,.68,.81);r=.81;}
 }else if(kind==7){
  c=vec3(.25,.33,.48)*(.25+1.6*l);
 }else{
  if(raw.a<.36)discard;
  c=dye*(.27+4.*l);
 }
 ALBEDO=c*ao;
 ROUGHNESS=r;
}
