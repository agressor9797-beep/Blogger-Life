// See Godot Engine 4.5.1, drivers/gles3/shaders/scene.glsl, light_compute()
// (MIT, copyright Godot Engine contributors, see Godot.txt). Only for the four
// listed unmodified Lambert + isotropic Schlick-GGX material programs. Engine
// still supplies its real attenuation, normal maps, visibility, shadow, light
// colors, time of day, env/ambient contribution and blending. All studio/room
// lights have zero angular size. Both terms of that BRDF are exactly zero
// on back-facing samples or outside an omni's range: skip the expensive half
// vector, Fresnel, visibility and distribution in those coherent regions.
void light() {
    float nl = min(dot(NORMAL,LIGHT),1.0);
    if (nl > 0.0 && ATTENUATION > 0.0) {
        vec3 radiance = LIGHT_COLOR * ATTENUATION;
        if (METALLIC < 1.0) {
            DIFFUSE_LIGHT += radiance * (nl * (1.0 / PI));
        }
        if (ROUGHNESS > 0.0) {
            float nv = brdf_material87.z;
            vec3 h = normalize(VIEW + LIGHT);
            float nh = clamp(dot(NORMAL,h),0.0,1.0);
            float lh = clamp(dot(LIGHT,h),0.0,1.0);
            float a = brdf_material87.y;
            float na = nh*a;
            float k = a/(1.0-nh*nh+na*na);
            float d = k*k*(1.0/PI);
            float g = 0.5/mix(2.0*nl*nv,nl+nv,a);
            float m = 1.0-lh;
            float m2 = m*m;
            // Godot converts ALBEDO before light(). Keep metallic F0 in light space.
            vec3 f0 = vec3(brdf_material87.x);
            float f90 = dielectric89;
            if (METALLIC > 0.0) {
                f0 = mix(f0,ALBEDO,METALLIC);
                f90 = clamp(50.0*f0.g,0.0,1.0);
            }
            vec3 f = f0 + (f90-f0)*(m2*m2*m);
            SPECULAR_LIGHT += (nl*d*f*g)*radiance*SPECULAR_AMOUNT;
        }
    }
}
