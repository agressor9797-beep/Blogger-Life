shader_type spatial;
global uniform float atelier_texture_bias;
render_mode cull_disabled;
uniform sampler2D kilim55 : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D oak : repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://sunset_surface54.gdshaderinc"
#include "res://sunset_light54.gdshaderinc"
uniform float night : hint_range(0.,1.) = 0.;
uniform vec2 one_position = vec2(99.);
varying vec3 world_p;
varying vec3 world_normal;
void vertex(){
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX)*NORMAL);
	vec3 sunp54,bouncep54; bake_vertex54(world_p,sunp54,bouncep54); sun_ray54=sunp54;bounce54=bouncep54;
}
float rect_contact(vec2 p,vec2 origin,vec2 extent){
	vec2 d=max(abs(p-origin)-extent,vec2(0.));
	return exp(-48.*dot(d,d));
}
void fragment(){
	if(!FRONT_FACING){ NORMAL=-NORMAL; }
	float kind=floor(UV.x+.5);
	vec3 axis=abs(world_normal);
	vec3 p=world_p;
	vec2 q = axis.y>.65?p.xz:(axis.x>axis.z?p.zy:p.xy);
	vec3 c = COLOR.rgb;
	if(OUTPUT_IS_SRGB){ c=pow(max(vec3(.00001),c),vec3(.4545)); }
	float noise=texture(grain,q*.65,atelier_texture_bias).g;
	float rough=.79;
	if(kind==1.){
		bool floor_piece=p.y<.03&&axis.y>.65;
		vec2 uvw=axis.y>.65?vec2(p.z,p.x):(axis.z>axis.x?vec2(p.y,p.x):vec2(p.y,p.z));
		float board=floor((p.z+2.2)*5.);
		// WriterDesk top and the geometric plank courses use one photographic PBR fetch.
        bool polished54 = sunset54>.001 && (floor_piece || (axis.y>.7 && p.x>-1.02 && p.x<.61 && p.z< -1.42 && p.z> -2.18 && p.y>.70 && p.y<.773));
        vec4 wood;
        vec2 old_uv54=uvw*vec2(1.43,.78)+(floor_piece?vec2(fract(board*.618),fract(board*.432)):vec2(.127,.36));
        if(polished54){
            wood=oak_surface54(p,UV.y,floor_piece,atelier_texture_bias);
            // Old & new look are co-sampled only during the short lighting transition.
            if(sunset54<.999){wood=mix(texture(oak,old_uv54,atelier_texture_bias),wood,sunset54);}
        }else{
            wood=texture(oak,old_uv54,atelier_texture_bias);
        }
		if(floor_piece){edge_surface54(p,UV.y,wood);}
        float surface_mix54=polished54?sunset54:0.;
        c*=mix(.55+.87*wood.r,.39+1.23*wood.r,surface_mix54);
        rough=mix(clamp(.36+.55*wood.g,.51,.81),clamp(wood.g,.37,.76),surface_mix54);
		vec3 t=axis.y>.65?vec3(0.,0.,1.):vec3(0.,1.,0.);
		vec3 b=(axis.y>.65||axis.z>axis.x)?vec3(1.,0.,0.):vec3(0.,0.,1.);
		NORMAL=normalize(NORMAL+mix(.22,.47,surface_mix54)*mat3(VIEW_MATRIX)*(t*(wood.b-.5)+b*(wood.a-.5)));
	}else if(kind==2.){
		c*=.94+.08*texture(grain,q*.34,atelier_texture_bias).g+.028*noise;
		c*=.82+.18*smoothstep(.04,.77,p.y);
		c*=.92+.08*smoothstep(.01,.20,2.88-p.y);
		rough=.91;
	}else if(kind==55.){
		// Inlay, knotwork, natural yarn variation: one fully opaque surface.
		// No translucent shells and no depth fighting between the gold and blue threads.
		vec2 k_uv=(p.xz-vec2(-1.091,.202))/vec2(2.42,1.56);
		c=texture(kilim55,k_uv,atelier_texture_bias).rgb;
		rough=.96; SPECULAR=.15;
	}else if(kind==56.){
		c*=.97+.045*noise; rough=.97; SPECULAR=.14;
	}else if(kind==3.){
		if(p.y<.03 && p.x>-1.2 && p.x<1.6){
			float gray=dot(c,vec3(.30,.58,.12));
			c=c.b<.30?vec3(.125,.34,.34):vec3(.29,.49,.42);
			if(gray>.49){c=vec3(.88,.71,.46);}
			c*=.83+.24*gray;
		}
		c*=.92+.11*noise;
		rough=.93;
	}else if(kind==4.){
		// This mesh was proven to lie in front of the backdrop clipping plane.
		vec2 co=vec2((p.x+.421)/.402,(p.y-.805)/.238);
		c=vec3(.055,.108,.18);
		if(co.y>.39 && co.x<.67){c=mix(vec3(.91,.53,.38),vec3(.32,.43,.83),co.y);}
		if(co.x>.68 && mod(co.y*9.,1.)>.3){c=vec3(.21,.36,.41);}
		if(co.y<.37 && co.y>.1 && fract(co.y*11.)>.18){c=fract(co.x*5.)>.07?vec3(.18,.72,.69):vec3(.044,.12,.24);}
		EMISSION=c*.62;
		rough=.5;
	}else if(kind==5.){
		METALLIC=.46;
		rough=.39;
	}else if(kind==6.){
		EMISSION=vec3(1.,.80,.55)*(.28+night*.60);
		c=vec3(.86,.76,.58);
		rough=.36;
	}else if(kind==7.){
        // IDs 7/8 are overloaded historically, e.g. bath ceramics share an ID
        // with chair/drape cloth. Only upgrade the individual imported fixtures.
        bool curtain54 = p.z< -1.885 && p.z> -2.07 && p.y>.616 && p.y<2.51;
        bool chair54=p.z> -1.29 && p.z<-.768 && p.x>-.511 && p.x<-.024 && p.y>.466 && p.y<.932 && c.g>=c.r;
        if(sunset54>.001 && (curtain54 || chair54)){
            vec2 cloth_uv=(chair54 && axis.y>.59)?p.xz:p.xy;
            vec3 yarn=linen_surface54(cloth_uv,atelier_texture_bias);
            vec3 yarn_d=vec3(yarn.g-.5,(chair54&&axis.y>.59)?0.:yarn.b-.5,(chair54&&axis.y>.59)?yarn.b-.5:0.);
            NORMAL=normalize(NORMAL+.43*sunset54*mat3(VIEW_MATRIX)*yarn_d);
            c*=mix(1.,.81+.40*yarn.r,sunset54);
            if(chair54){c=mix(c,vec3(c.g*.92,c.g*1.04,c.g*.79),sunset54*.60);}
            rough=mix(.39,.91,sunset54);
            SPECULAR=mix(.36,.20,sunset54);
        }else{rough=.39; SPECULAR=.36;}
	}else if(kind==8.){
        bool curtain_hem54=p.z< -1.870 && p.z> -2.070 && p.y>.61 && p.y<2.51;
        bool chair_welt54=p.z> -1.30 && p.z<-.768 && p.x>-.511 && p.x<-.021 && p.y>.46 && p.y<.932;
        float welt54=(curtain_hem54 || chair_welt54)?sunset54:0.;
        rough=mix(.19,.90,welt54); METALLIC=.43*(1.-welt54); SPECULAR=mix(.5,.2,welt54);
        // Smooth transition from the historical reflective treatment to yarn.
        c=mix(c,vec3(.60,.71,.74),smoothstep(.15,.92,abs(normalize(NORMAL).y))*.6*(1.-welt54));
        EMISSION=c*.12*(1.-welt54);
	}else if(kind==0. && sunset54>.001 && p.x>.713 && p.x<2.613 && p.z< -2.146 && p.z> -2.206 && p.y>.923 && p.y<1.58){
        // Exactly the 11x4 original bevelled wall tiles; positions in metres.
        // Undulating enamel over ceramic with a subtle darker shoulder in the
        // modeled bevel. Keep the actual 3-mm joints rather than drawing a grid.
        vec2 st=(p.xy-vec2(.8,1.005))/vec2(.172,.164)+vec2(.5);
        vec2 d=min(fract(st),1.-fract(st))*vec2(.172,.164);
        float shoulder=smoothstep(.002,.009,min(d.x,d.y));
        float old_luma=dot(c,vec3(.30,.59,.11));
        vec3 ceramic54=vec3(.81,.784,.715)*(.91+.15*old_luma)*(.91+.09*shoulder)*(.975+.04*noise);
        if(sunset54<.999){c*=.93+.09*noise+.035*texture(grain,q*.87,atelier_texture_bias).r;}
        c=mix(c,ceramic54,sunset54);
        rough=mix(.79,.29+.13*noise+(1.-shoulder)*.14,sunset54);
        SPECULAR=mix(.50,.43,sunset54);
    }else{ c*=.93+.09*noise+.035*texture(grain,q*.87,atelier_texture_bias).r; }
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
	c*=vec3(1.)+vec3(.10,.066,.027)*sunlight*(1.-night);
	if(sunset54>.001 && kind==7. && p.z>-.890 && p.z<-.765 && p.x>-.511 && p.x<-.024 && p.y>.672 && p.y<.945 && COLOR.r>COLOR.g*1.08){
		// Only the convex outer steam-bent oak backrest; pastel yarn on the inner pad stays separate.
		vec4 veneer=texture(oak54,vec2(p.y*1.25,p.x*1.04)+vec2(.045,.315),atelier_texture_bias);
		float grain55=clamp(.65+.76*veneer.r,.64,1.18);
		c=mix(c,c*vec3(1.22,1.13,.97)*grain55,sunset54);
		rough=mix(rough,.60,sunset54); SPECULAR=mix(SPECULAR,.24,sunset54);
	}
	if(sunset54>.001){
		vec3 baked_emission=vec3(0.);
		read_sunset54(normalize(world_normal),p,kind,c,baked_emission);
		EMISSION+=baked_emission;
	}
	ALBEDO=c*.93;
	ROUGHNESS=rough;
}
