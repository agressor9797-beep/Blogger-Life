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
 return vec3(wearing,0.67+0.210*band+0.075*detail+0.055*backing,knit);
}
vec3 hose_albedo(vec3 skin,vec3 layer) {
 float lightness=dot(skin,vec3(0.299,0.587,0.114));
 vec3 thread=hosiery_dye*(0.80+0.28*lightness);
 // Faint textile variation is filtered out, rather than shimmering at distance.
 return mix(skin,mix(skin,thread,layer.g)*(1.0+0.012*layer.b),layer.r);
}
