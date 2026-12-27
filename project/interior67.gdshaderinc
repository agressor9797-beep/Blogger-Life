// Fabric and ceramic use different finishes despite the original shared IDs.
// Bounds identify the fixed bed, including the raised headboard and cord welt.
bool bedding67(vec3 p){
 return p.x< -2.69 && p.x> -4.08 && p.z<.33 && p.z> -1.86 && p.y>.25 && p.y<1.;
}
void quilt67(vec3 p,vec3 axis,vec3 pigment,vec3 yarn,float kind,inout vec3 c,inout float rough,out vec3 slope){
 float side=abs(p.x+3.38);
 vec2 drape=vec2(p.x+sign(p.x+3.38)*max(.0,.68-p.y)*smoothstep(.54,.65,side),p.z);
 slope=vec3(.0);
 float cotton=.79+.42*yarn.r;
 if(kind==8.){
  c*=vec3(1.09,1.02,.92);
 }else if(pigment.r<.20 && pigment.g>pigment.r){
  // Offset diagonal channels wrap across the teal cover and both sides.
  vec2 tile=vec2(drape.x+drape.y,drape.x-drape.y)/.235;
  vec2 dist=abs(fract(tile+.5)-.5);
  vec2 aa=clamp(fwidth(tile)*.55,vec2(.003),vec2(.15));
  vec2 seam=1.-smoothstep(vec2(.005),aa+.025,dist);
  vec2 loft=sin(tile*6.283185);
  float inset=max(seam.x,seam.y);
  c*=vec3(.84,1.,1.02)*(.90+.12*smoothstep(.0,.27,min(dist.x,dist.y))-.14*inset);
  slope=vec3(loft.x+loft.y,.0,loft.x-loft.y)*.055;
 }else if(pigment.r>pigment.g*1.6){
  float band=abs(p.z-.005);
  float border=1.-smoothstep(.003,.008,abs(band-.135));
  float stripe=1.-smoothstep(.001,.004,abs(band-.15));
  c=mix(c*vec3(1.11,.96,.91),vec3(.94,.80,.58),.79*max(border,stripe));
 }else if(p.y>.52 && p.z< -1.22 && p.z> -1.77 && pigment.r<.46){
  vec2 cell=vec2(p.x,p.y+p.z*.55)*9.;
  float dot67=length(fract(cell)-.5);
  float ring=1.-smoothstep(.016,.054,abs(dot67-.28));
  c=mix(c*vec3(.83,.94,.87),vec3(.94,.83,.62),.56*ring);
 }
 c*=cotton;
 rough=.90;
}
vec3 print67(vec2 uv,float variant,bool studio){
 vec2 a=uv-vec2(.5,.53);
 float paper=1.-smoothstep(.403,.41,max(abs(a.x),abs(a.y)*.91));
 vec3 ink=vec3(.91,.82,.67);
 float x=a.x+.67*variant;
 float coast=1.-smoothstep(.006,.014,abs(a.y+.21));
 float sun=1.-smoothstep(.116,.124,length(a-vec2(-.14+.24*variant,.175)));
 ink=mix(ink,vec3(.88,.365,.19),sun);
 ink=mix(ink,vec3(.68,.49,.35),1.-smoothstep(.02,.028,a.y-.10*sin(7.*x)));
 ink=mix(ink,vec3(.32,.54,.51),1.-smoothstep(-.075,-.068,a.y-.067*cos(9.*x)));
 ink=mix(ink,vec3(.075,.266,.29),1.-smoothstep(-.22,-.211,a.y-.12*sin(5.*x)));
 ink+=vec3(.45,.32,.17)*coast*smoothstep(.18,.35,a.x+.3);
 if(studio){
  // Geometric letterpress diptych: nested arches and an offset ochre disc.
  a.x*=1.-2.*variant;
  a.y*=1.-2.*variant;
  float radius=length(vec2(a.x+.055,max(a.y-.05,.0)));
  ink=mix(vec3(.83,.74,.57),vec3(.16,.35,.34),variant);
  vec3 clay=mix(vec3(.68,.30,.15),vec3(.96,.72,.40),variant);
  float mask=1.-smoothstep(.275,.284,radius);
  ink=mix(ink,clay,mask);
  ink=mix(ink,vec3(.94,.88,.72),1.-smoothstep(.18,.187,radius));
  ink=mix(ink,vec3(.12,.22,.24),1.-smoothstep(.122,.129,radius));
  ink=mix(ink,vec3(.98,.64,.20),1.-smoothstep(.085,.091,length(a-vec2(.24,.25))));
 }
 return mix(vec3(.97,.92,.82),ink,paper);
}
