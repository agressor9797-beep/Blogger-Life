shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_back;
#ifndef FLOOR88
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
#endif
uniform sampler2D oak : repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://sunset_surface54.gdshaderinc"
#ifndef FLOOR88
#include "res://interior67.gdshaderinc"
#endif
#define STATIC_FACE90
#include "res://sunset_light54.gdshaderinc"
uniform float night : hint_range(0.,1.) = 0.;
uniform vec2 one_position = vec2(99.);
varying vec3 world_p;
varying vec3 world_normal;
void vertex(){
	face_sun90=UV2;
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX)*NORMAL);
	// Each generated box has one unchanging dye (no gradients across a face).
	if(OUTPUT_IS_SRGB){ COLOR.rgb=pow(max(vec3(.00001),COLOR.rgb),vec3(.4545)); }
	vec3 sunp54,bouncep54; bake_vertex54(world_p,sunp54,bouncep54); sun_ray54=sunp54;bounce54=bouncep54;
}
#include "res://static_floor_ultra.gdshaderinc"
// Only closed SurfaceTool batches are sent through this program. Furniture,
// bedding and window panes use their authored programs. Never add a discard here.
void fragment(){
	// Closed, outward facing box geometry.
	float kind=floor(UV.x+.5);
	vec3 axis=abs(world_normal);
	vec3 p=world_p;
#ifndef FLOOR88
	vec2 q = axis.y>.65?p.xz:(axis.x>axis.z?p.zy:p.xy);

	float noise=texture(grain,q*.65,atelier_texture_bias).g;
#endif
	vec3 c = COLOR.rgb;
	float rough=.79;
	if(kind==1.){
		bool floor_piece=p.y<.03&&axis.y>.65;
		vec2 uvw=axis.y>.65?vec2(p.z,p.x):(axis.z>axis.x?vec2(p.y,p.x):vec2(p.y,p.z));
		float board=floor((p.z+2.2)*5.);
		// WriterDesk top and the geometric plank courses use one photographic PBR fetch.
#ifdef FLOOR88
        bool polished54=floor_piece;
#else
        bool polished54 = (floor_piece || (axis.y>.7 && p.x>-1.02 && p.x<.61 && p.z< -1.42 && p.z> -2.18 && p.y>.70 && p.y<.773));
#endif
        vec4 wood;
        vec2 old_uv54=uvw*vec2(1.43,.78)+(floor_piece?vec2(fract(board*.618),fract(board*.432)):vec2(.127,.36));
        if(polished54){
            wood=oak_surface54(p,UV.y,floor_piece,atelier_texture_bias);
        }else{
            wood=texture(oak,old_uv54,atelier_texture_bias);
        }
		if(floor_piece){edge_surface54(p,UV.y,wood);}
        if(floor_piece){
            c*=vec3(1.03,.96,.89)*(.95+.09*fract(board*.618));
            wood.r=.5+1.14*(wood.r-.5);
        }
        float surface_mix54=polished54?1.:.28;
        c*=mix(.55+.87*wood.r,.39+1.23*wood.r,surface_mix54);
        rough=mix(clamp(.36+.55*wood.g,.51,.81),clamp(wood.g,.37,.76),surface_mix54);
		vec3 t=axis.y>.65?vec3(0.,0.,1.):vec3(0.,1.,0.);
		vec3 b=(axis.y>.65||axis.z>axis.x)?vec3(1.,0.,0.):vec3(0.,0.,1.);
		NORMAL=normalize(NORMAL+mix(.22,.47,surface_mix54)*mat3(VIEW_MATRIX)*(t*(wood.b-.5)+b*(wood.a-.5)));
	}else if(kind==5.){
		METALLIC=.46;
		rough=.39;
#ifdef FLOOR88
    }else{
        // Bathroom tiles, kind 7. Grout is a separate plaster batch.
        rough=.39; SPECULAR=.36;
    }
#else
    }else if(kind==6.){
		EMISSION=vec3(1.,.80,.55)*(.28+night*.60);
		c=vec3(.86,.76,.58);
		rough=.36;
	}else if(kind==81. || kind==82.){
        float variant=kind-81.;
        vec2 coords=vec2((p.z+(variant==0.?1.36:.73))/.55,(p.y-1.60)/.71)+.5;
        c=print67(coords,variant,p.x> -3.)*(.97+.06*noise);
        rough=.93;SPECULAR=.11;
    }else if(kind==7.){
        // Preserve the established treatment of ceramic tiles, oak back, etc.
        rough=.39; SPECULAR=.36;
    }else if(kind==0. && p.x>.713 && p.x<2.613 && p.z< -2.146 && p.z> -2.206 && p.y>.923 && p.y<1.58){
        // Exactly the 11x4 original bevelled wall tiles; positions in metres.
        // Undulating enamel over ceramic with a subtle darker shoulder in the
        // modeled bevel. Keep the actual 3-mm joints rather than drawing a grid.
        vec2 st=(p.xy-vec2(.8,1.005))/vec2(.172,.164)+vec2(.5);
        vec2 d=min(fract(st),1.-fract(st))*vec2(.172,.164);
        float shoulder=smoothstep(.002,.009,min(d.x,d.y));
        float old_luma=dot(c,vec3(.30,.59,.11));
        vec3 ceramic54=vec3(.81,.784,.715)*(.91+.15*old_luma)*(.91+.09*shoulder)*(.975+.04*noise);
        float shift67=fract(dot(floor(st),vec2(.618,.417)));
        c=ceramic54*mix(vec3(.72,.89,.86),vec3(1.,1.,.96),shift67);
        c*=.81+.19*shoulder;
        rough=.30+.12*noise+.21*(1.-shoulder);
        SPECULAR=.38;
    }else{ c*=.93+.09*noise+.035*texture(grain,q*.87,atelier_texture_bias).r; }
#endif
	float sunlight;
#ifndef FLOOR88
    if(p.y<.043){
#endif
        vec3 field_u=static_floor_u(p.xz);
        vec2 d=(p.xz-one_position)*vec2(3.8,5.3);
        float moving=exp(-dot(d,d));
        c*= (1.-min(.47,field_u.x+.27*moving))*field_u.y;
        sunlight=field_u.z;
#ifndef FLOOR88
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
#endif
    c*=vec3(1.)+vec3(.10,.066,.027)*(1.-day_window64)*sunlight*(1.-night);
	if(sunset54>.001 || day_window64>.001){
		vec3 baked_emission=vec3(0.);
		read_sunset54(normalize(world_normal),p,kind,c,baked_emission);
		EMISSION+=baked_emission;
	}
	ALBEDO=c*.93;
	ROUGHNESS=rough;
}
