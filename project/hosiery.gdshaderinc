// Original Atelier textile finish. All coordinates use bind-space metres, so
// the stocking welt moves with the leg instead of sliding in world space.
uniform int hosiery_mode=0;
uniform vec3 hosiery_dye:source_color=vec3(0.20,0.18,0.22);
float hose_rib(float phase) {
 return cos(phase)*(1.0-smoothstep(0.45,2.9,fwidth(phase)));
}
// r: coverage; g: density; b: subtle knitted-fabric modulation.
vec3 hose_layer(vec3 rest_coord) {
 float h=rest_coord.y;
 float top=hosiery_mode==2 ? 0.642+0.030*(abs(rest_coord.x)-0.11) : 1.04;
 float width=max(fwidth(h),0.0007);
 float wearing=1.0-smoothstep(top-width,top+width,h);
 float distance_to_edge=top-h;
 float band_width=hosiery_mode==2 ? 0.044 : 0.022;
 float band=1.0-smoothstep(band_width-width,band_width+width,distance_to_edge);
 // Two reinforced ribs on a knitted top band, not a painted-on hard stripe.
 float detail=(0.5+0.5*hose_rib(distance_to_edge*875.0))*band;
 float backing=1.0-smoothstep(0.05,0.14,h);
 float knit=hose_rib(h*1150.0+rest_coord.x*420.0+rest_coord.z*190.0)
           *hose_rib(rest_coord.x*820.0-rest_coord.z*570.0);
 // Mode 3 only: black fine-gauge nylon. Return the physically useful *open* area;
 // the crowded toe and waist show less skin, stretch at knee/thigh slightly more.
 if(hosiery_mode==3){
  float knee=1.0-smoothstep(0.0,0.12,abs(h-0.50));
  float thigh=smoothstep(0.54,0.74,h)*(1.0-smoothstep(0.85,1.0,h));
  float open_area=(0.425+0.030*knee+0.034*thigh)*(1.0-0.27*band)*(1.0-0.20*backing);
  return vec3(wearing,open_area,knit);
 }
 return vec3(wearing,0.67+0.210*band+0.075*detail+0.055*backing,knit);
}
// Independent Pink Cozy optics. Hosiery loops open as the live posed surface stretches.
 // At rest p and view_p describe the very same triangle in different rigid frames.
 // Their local differential area ratio thus does not depend on camera distance or direction;
 // smooth clamps handle nearly-degenerate triangles, quantised bind-space depth and silhouettes.
vec3 hose_nylon_layer(vec3 p, vec3 view_p) {
 float h=p.y;
 float w=max(fwidth(h),0.0007);
 float coverage=1.-smoothstep(1.04-w,1.04+w,h);
 float current=length(cross(dFdx(view_p),dFdy(view_p)));
 float reference=length(cross(dFdx(p),dFdy(p)));
 float area=clamp(current/max(reference,0.00000003),0.78,1.34);
 float knee=1.-smoothstep(.0,.11,abs(h-.495));
 float thigh=smoothstep(.57,.74,h)*(1.-smoothstep(.87,.99,h));
 float reinf_waist=smoothstep(1.008,1.029,h);
 float heel=(1.-smoothstep(.038,.107,h))*(1.-smoothstep(-.075,-.025,p.z));
 float toe=smoothstep(.074,.143,p.z)*(1.-smoothstep(.037,.095,h));
 float open_area=(.380+.019*knee+.026*thigh)*(1.+.23*(area-1.));
 open_area*=1.-.22*reinf_waist-.21*heel-.62*toe;
 // Gauge and angle of small knit ligatures are in bind metres, never screen-space noise.
 float loops=hose_rib(h*1770.+p.z*310.)*hose_rib(p.x*1350.-p.z*590.+h*160.);
 return vec3(coverage,open_area,loops);
}
vec3 hose_albedo(vec3 skin,vec3 layer,float facing) {
 // More yarn overlaps toward the silhouette, less across the stretched front.
 // Mix observed dyed thread with the actual skin albedo (not a fixed "skin" tint).
 // Opaque draw pass: no second mesh, alpha overdraw, screen-space dither or sorting.
 if(hosiery_mode==3){
  float trans=layer.g*mix(0.40,1.0,smoothstep(0.04,0.95,facing));
  trans=clamp(trans+0.0065*layer.b,0.0,1.0);
  float passthrough=OUTPUT_IS_SRGB?trans:pow(trans,1.94);
  vec3 textile=mix(hosiery_dye,skin,passthrough);
  return mix(skin,textile*(1.0+0.010*layer.b),layer.r);
 }
 float lightness=dot(skin,vec3(0.299,0.587,0.114));
 vec3 thread=hosiery_dye*(0.80+0.28*lightness);
 // Faint textile variation is filtered out, rather than shimmering at distance.
 return mix(skin,mix(skin,thread,layer.g)*(1.0+0.012*layer.b),layer.r);
}
