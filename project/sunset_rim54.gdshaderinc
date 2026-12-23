// #55: a broad window and the pools of warm light they throw on the parquet.
// Distances use room metres, never screen-space: highlights stay fixed to the
// room when orbiting, and move over the actual skinned surface during walking.
// One interpolated low-frequency vec4, zero added textures, lamps or passes.
uniform float room_rim54 : hint_range(0.,1.) = 0.;
varying vec4 window55; // view-space L to window centre, attenuation/visibility.
vec4 sample_window55(vec3 world_pos,mat3 view_basis) {
    // Rooms separated by the left partition use their own physical opening.
    float left_room=1.-smoothstep(-1.72,-1.02,world_pos.x);
    vec3 pane=vec3(mix(-.43,-3.45,left_room),1.92,-2.28);
    vec3 ray=pane-world_pos;
    float d2=max(dot(ray,ray),.02);
    // Fades through the bathroom doorway and east partition; no artificial
    // orange edge on the far side of the bathroom, at night, or in the editor.
    float partition=1.-smoothstep(1.75,2.4,world_pos.x)*smoothstep(.65,1.18,world_pos.z);
    float flux=partition*min(1.42,11.4/(3.6+d2));
    return vec4(view_basis*(ray*inversesqrt(d2)),flux);
}
// Broad diffuse wrap is for skin's soft terminator. Silhouette response is
// separately gated by incidence: no camera-following outline on the shadow side.
vec3 light_terms55(vec3 n,vec3 v,vec3 to_window){
    float facing=dot(n,to_window);
    float incidence=smoothstep(-.40,.74,facing);
    float edge=1.-clamp(dot(n,v),0.,1.);
    return vec3(incidence,edge*(.4+.6*edge)*smoothstep(-.28,.49,facing),clamp(.12+.88*facing,0.,1.));
}
vec3 skin_window55(vec3 pigment,vec3 normal,vec3 view_ray,vec3 up_view,vec4 pane){
    vec3 n=normalize(normal);
    vec3 t=light_terms55(n,view_ray,pane.xyz);
    float up=dot(n,up_view);
    // Diffuse sky fill on broad planes, warm parquet in downward facing planes.
    // Pigment scales the bounce so deep skin tones remain distinct.
    vec3 diffuse=pigment*(vec3(.40,.262,.234)
        +vec3(.56,.350,.213)*t.x+vec3(.36,.146,.069)*max(-up,0.));
    vec3 forward_scatter=(vec3(.89,.375,.145)*(.32+.68*pigment.r))*t.y;
    return (diffuse+forward_scatter)*pane.w;
}
