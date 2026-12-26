shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_back, vertex_lighting;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

#define STATIC_FACE90
#include "res://sunset_light54.gdshaderinc"
uniform float night : hint_range(0.,1.) = 0.;
uniform vec2 one_position = vec2(99.);
varying vec3 world_p;
varying vec3 world_normal;
void vertex(){
	face_sun90=UV2;
	// Generated plaster boxes carry one constant color and normal per face.
	if(OUTPUT_IS_SRGB){ COLOR.rgb=pow(max(vec3(.00001),COLOR.rgb),vec3(.4545)); }
	ROUGHNESS=.91;
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX)*NORMAL);
	vec3 sunp54,bouncep54; bake_vertex54(world_p,sunp54,bouncep54); sun_ray54=sunp54;bounce54=bouncep54;
}
#include "res://static_floor_ultra.gdshaderinc"
#include "res://plaster67.gdshaderinc"
void fragment(){
	// Closed, outward facing box geometry.
	const float kind=2.;
	vec3 axis=abs(world_normal);
	vec3 p=world_p;
	vec2 q = axis.y>.65?p.xz:(axis.x>axis.z?p.zy:p.xy);
	vec3 c = COLOR.rgb;
	float noise=texture(grain,q*.65,atelier_texture_bias).g;
    c*=.94+.08*texture(grain,q*.34,atelier_texture_bias).g+.028*noise;
    c*=.82+.18*smoothstep(.04,.77,p.y);
    c*=.92+.08*smoothstep(.01,.20,2.88-p.y);
    float rough=.91;
    float sunlight;
    if(p.y<.043){
        vec3 field_u=static_floor_u(p.xz);
        vec2 d=(p.xz-one_position)*vec2(3.8,5.3);
        float moving=exp(-dot(d,d));
        c*= (1.-min(.47,field_u.x+.27*moving))*field_u.y;
        sunlight=field_u.z;
    }else{
        // Both window profiles have compact support in Z.
        sunlight=0.;
        if(p.z> -2.20 && p.z<1.75 && day_window64<1. && night<1.){
        float windowwall=smoothstep(-2.20,-1.71,p.z)*(1.-smoothstep(-.45,1.75,p.z));
        float windowstripe=1.-smoothstep(.60,1.01,abs(p.x+.36-(p.z+2.19)*.36));
        float bedlight=1.-smoothstep(.65,1.10,abs(p.x+3.37-(p.z+2.19)*.36));
        sunlight=(windowstripe+bedlight)*windowwall;
        }
    }
    c*=vec3(1.)+vec3(.10,.066,.027)*(1.-day_window64)*sunlight*(1.-night);
	if(sunset54>.001 || day_window64>.001){
		vec3 baked_emission=vec3(0.);
		read_sunset54(normalize(world_normal),p,kind,c,baked_emission);
		EMISSION+=baked_emission;
	}
	c=panel67(p,axis,c,noise);
	ALBEDO=c*.93;
	ROUGHNESS=rough;
}
