// #38 contact study. Distances are actual measured locations of the turned feet,
// not a camera-space effect. Cheap ambient penumbra, stable in Compatibility.
float room_support_occlusion(vec2 q){
 vec2 bed=abs(abs(q-vec2(-2.51,-.8115))-vec2(.525,.9635));
 vec2 desk=abs(abs(q-vec2(-.2,-1.79))-vec2(.71,.26));
 vec2 chair=abs(abs(q-vec2(-.267,-1.055))-vec2(.211,.193));
 float near2=min(dot(bed,bed),min(dot(desk,desk),dot(chair,chair)));
 float tight=1.-smoothstep(.00045,.0068,near2);
 float soft=1.-smoothstep(.0015,.023,near2);
 // Keep floor grain, never paint black patches on rug furniture.
 return 1.-.17*tight-.064*soft;
}
