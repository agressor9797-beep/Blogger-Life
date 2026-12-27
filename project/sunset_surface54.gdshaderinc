// Original #54 room surface lookdev. Data maps are *linear*, not sRGB colour.
// All maps mip. No projected quads, extra surfaces, passes or light nodes.
// Board orientations in source: rows on Z, laths running in +X.
uniform sampler2D oak54 : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave54 : repeat_enable, filter_linear_mipmap;

// Area of a thin material joint inside one pixel footprint (metres). Unlike
// thresholding, a subpixel joint contributes its true fractional coverage.
float joint_span54(float d,float extent,float radius){
    return max(0.,min(d+radius,extent)-max(d-radius,-extent))/(2.*radius);
}

void edge_surface54(vec3 p,float end_u,inout vec4 wood) {
        float along=min(end_u,1.-end_u)*.88;
        float lane=fract((p.z+2.20)*5.);
        float across=min(lane,1.-lane)*.20;
        float ax=max(fwidth(end_u)*.44,.00016);
        float az=max(fwidth(p.z)*.50,.00016);
        float xedge=joint_span54(along,.0022,ax);
        float zedge=joint_span54(across,.0019,az);
        float bevel=max(xedge,zedge);
        wood.r-=.215*bevel;
        wood.g+=.09*bevel;
        if(across<along) {wood.b+=bevel*(lane<.5?-.20:.20);}
        else {wood.a+=bevel*(end_u<.5?-.20:.20);}
}

// Works on both SurfaceTool boards and the baked WriterDesk. Edge (metres) follows
// the actual board ends, not a second, painted/rasterized plank registration.
vec4 oak_surface54(vec3 p,float end_u,bool is_floor,float bias){
    float row=floor((p.z+2.20)*5.);
    vec2 sample_uv=is_floor ?
       vec2(p.z*1.21+fract(row*.42373),p.x*.54+fract(row*.61728)) :
       vec2(p.z*.88+.12,p.x*.63+.36);
    vec4 wood=texture(oak54,sample_uv,bias);
    return wood;
}

// A two-ply twill: photometric thread variation and the two local microslopes.
// The mip chain eliminates subpixel structure during motion; no per-pixel trig.
vec3 linen_surface54(vec2 coords,float bias) {
    return texture(weave54,coords*13.8,bias).rgb;
}
