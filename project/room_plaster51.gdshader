shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_back, vertex_lighting;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

#include "res://sunset_light54.gdshaderinc"
uniform float night : hint_range(0.,1.) = 0.;
uniform vec2 one_position = vec2(99.);
varying vec3 world_p;
varying vec3 world_normal;
void vertex(){
	ROUGHNESS=.91;
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX)*NORMAL);
	vec3 sunp54,bouncep54; bake_vertex54(world_p,sunp54,bouncep54); sun_ray54=sunp54;bounce54=bouncep54;
}
float rect_contact(vec2 p,vec2 origin,vec2 extent){
	vec2 d=max(abs(p-origin)-extent,vec2(0.));
	return exp(-48.*dot(d,d));
}
#include "res://plaster67.gdshaderinc"
void fragment(){
	// Closed, outward facing box geometry.
	float kind=floor(UV.x+.5);
	vec3 axis=abs(world_normal);
	vec3 p=world_p;
	vec2 q = axis.y>.65?p.xz:(axis.x>axis.z?p.zy:p.xy);
	vec3 c = COLOR.rgb;
	if(OUTPUT_IS_SRGB){ c=pow(max(vec3(.00001),c),vec3(.4545)); }
	float noise=texture(grain,q*.65,atelier_texture_bias).g;
    c*=.94+.08*texture(grain,q*.34,atelier_texture_bias).g+.028*noise;
    c*=.82+.18*smoothstep(.04,.77,p.y);
    c*=.92+.08*smoothstep(.01,.20,2.88-p.y);
    float rough=.91;
    float outer=min(min(4.79-abs(p.x),p.z+2.20),4.03-p.z);
	if(p.y<.043){
		float sidebed=rect_contact(p.xz,vec2(-3.39,-.80),vec2(.54,.94));
		float furniture=rect_contact(p.xz,vec2(-.2,-1.80),vec2(.60,.15))*.7;
		furniture+=rect_contact(p.xz,vec2(1.87,-1.85),vec2(1.33,.33))*.9;
		furniture+=rect_contact(p.xz,vec2(4.35,2.37),vec2(.28,.65))*.9;
		furniture+=rect_contact(p.xz,vec2(3.0,1.10),vec2(.30,.17))*.7;
		vec2 d=p.xz-one_position;
		float moving=exp(-dot(d*vec2(3.8,5.3),d*vec2(3.8,5.3)));
		c*=1.-min(.47,.28*sidebed+.20*furniture+.27*moving);
		float partition=(1.-smoothstep(.02,.38,abs(p.x+1.42)))*(1.-smoothstep(2.21,2.56,p.z))*(1.-smoothstep(-.30,-.10,p.z)+smoothstep(1.20,1.40,p.z));
		c*=.80+.20*smoothstep(.0,.45,outer);
		c*=1.-.12*partition;
	}
	float windowwall=smoothstep(-2.20,-1.71,p.z)*(1.-smoothstep(-.45,1.75,p.z));
	float windowstripe=1.-smoothstep(.60,1.01,abs(p.x+.36-(p.z+2.19)*.36));
	float bedlight=(1.-smoothstep(.65,1.10,abs(p.x+3.37-(p.z+2.19)*.36)));
	float sunlight=(windowstripe+bedlight)*windowwall;
	c*=vec3(1.)+vec3(.10,.066,.027)*(1.-day_window64)*sunlight*(1.-night);
	if(sunset54>.001 || day_window64>.001){
		vec3 baked_emission=vec3(0.);
		read_sunset54(normalize(world_normal),p,kind,c,baked_emission);
		EMISSION+=baked_emission;
	}
	if(kind==2.)c=panel67(p,axis,c,noise);
	ALBEDO=c*.93;
	ROUGHNESS=rough;
}
