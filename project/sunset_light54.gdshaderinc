/* #54 offline 4-tap light visibility from two actual apertures. The geometry
   bake is in blender/sunset54. XYZ in room metres, origin same as the mocap floor.
   One filtered texture read, zero dynamic lamps or shadow maps are added. */
global uniform vec2 atelier_lift68;
global uniform vec4 atelier_steps68;
uniform float day_window64 = 0.;
uniform float sunset54 : hint_range(0.,1.) = 0.;
uniform sampler2D sun_depth54 : filter_linear, repeat_disable;
#ifdef STATIC_FACE90
varying flat vec2 face_sun90;
#endif
varying vec3 sun_ray54;
varying vec3 bounce54;
void bake_vertex54(vec3 p,out vec3 projected,out vec3 bounce){
	float d=p.z+2.43;
	vec2 aperture=p.xy-d*vec2(.73,-.60);
	projected=vec3((aperture-vec2(-4.54,.60))/vec2(5.33,1.92),d/6.9);
	// Low-frequency irradiance only. Static mesh vertices interpolate it.
	// Keep the kitchen fill on its own wall, never flood-fill the whole room yellow.
	vec3 kitchen=(p-vec3(1.33,1.43,-2.14))*vec3(1.28,1.80,2.1);
	vec3 desk=(p-vec3(-.56,.86,-1.83))*vec3(1.75,1.75,2.);
	float kd=dot(kitchen,kitchen);
	float dd=dot(desk,desk);
	bounce=vec3(1./(1.+kd*kd),1./(1.+dd*dd),
		clamp((1.-smoothstep(-2.10,.60,p.z))*(.62+.38*smoothstep(-1.5,-.35,p.x)),0.,1.));
}
void read_sunset54(vec3 n,vec3 p,float kind,inout vec3 c,inout vec3 glow){
	// Physically tested open-sky transmission is banked in the four channels.
	// Darkness behind fixtures remains indirect skylight, not painted black.
	if(p.y<.043 && n.y>.55){
        vec2 l=p.xz-atelier_steps68.xy;
        vec2 r=p.xz-atelier_steps68.zw;
        c*=1.-.45*(1.-smoothstep(.001,.021,min(dot(l,l)+.021*atelier_lift68.x,dot(r,r)+.021*atelier_lift68.y)));
    }
#ifdef STATIC_FACE90
    float incidence=face_sun90.x;
#else
    float incidence=clamp(dot(n,vec3(-.531,.438,-.725)),0.,1.);
#endif
    float direct=0.;
    // Back-facing surfaces and those at/beyond the aperture already had a
    // mathematically zero direct term. Don't read four depths and filter them.
    // sun_depth54 is a non-mipmapped bilinear light field; explicit level 0
    // preserves its sampling in nonuniform control flow.
    // #87: clamp-to-edge atlas has zero border texels in all four channels.
    // For p.z > -2.18 our ray depth exceeds .036, safely above .0095.
    // A receiver outside [0,1] therefore has exactly zero transmission. The
    // atlas maximum is 150/255, so depth .61 also includes a rounding margin.
    // qa/surface87/verify_field.py checks these asset/format preconditions.
    if(incidence>0. && p.z>-2.18 && sun_ray54.z<.61 &&
       all(greaterThanEqual(sun_ray54.xy,vec2(0.))) &&
       all(lessThanEqual(sun_ray54.xy,vec2(1.)))){
        vec4 d=textureLod(sun_depth54,sun_ray54.xy,0.)-sun_ray54.zzzz;
        float open=dot(vec4(.25),smoothstep(vec4(-.0095),vec4(-.002),d));
        direct=open*smoothstep(-2.18,-1.88,p.z)*smoothstep(.0,.30,incidence)*(.68+.32*incidence);
    }
	float plaster_or_wood = (kind==1. || kind==2.) ? 1. : .87;
	// Independent warm/cool tonal regions: keep shadow chroma and black levels,
	// don't recolour all albedo or boost lamp and screen whites globally.
	vec3 pigment=max(c,vec3(0.));
	float maxc=max(max(pigment.r,pigment.g),pigment.b);
	float shoulder=1.-.33*smoothstep(.70,1.15,maxc);
	// Use the aperture visibility without changing finish or sky outside golden hour.
	if(day_window64>0.) glow+=day_window64*pigment*shoulder*(vec3(.48,.364,.21)*direct*plaster_or_wood+vec3(.066,.082,.11)*bounce54.z);
	if(sunset54<=.001){return;}
	vec3 fill = vec3(.27,.151,.078)*bounce54.x + vec3(.33,.171,.075)*bounce54.y
		+ vec3(.032,.014,.025)*bounce54.z;
	// Analytic diffuse integration of a finite LED strip beneath two cabinets.
	// This is evaluated only within the narrow real kitchen fixture bounds;
	// it illuminates the splash and worktop, not the fridge or whole flat.
	if(p.x>.50 && p.x<2.22 && p.y>.83 && p.y<1.62 && p.z< -1.42){
		float enclosure=smoothstep(.52,.81,p.x)*(1.-smoothstep(1.86,2.22,p.x));
		float drop=max(0.,1.596-p.y);
		float below=1.-smoothstep(1.592,1.623,p.y);
		float wall=1.-smoothstep(-2.10,-1.65,p.z);
		float falloff=1./(1.+drop*drop*9.);
		fill+=vec3(.79,.53,.285)*enclosure*below*falloff*(.24+.76*wall);
		if(n.y>.55 && p.y<1.04) fill+=vec3(.30,.166,.067)*enclosure;
	}
    // Warm sky reflected by the desk/window reveal and lit wood in front of
    // the doors. Only the two upper and two lower door fronts, not adjacent
    // plaster or appliances. Opposing glazing on the right is quieter.
    if(kind==0. && p.x>.706 && p.x<1.962 && n.z>.10){
        // The door rectangles have disjoint Z support, even in the bevels.
        // Do not evaluate both pairs of horizontal and vertical falloffs.
        vec3 door87=vec3(0.);
        if(p.z> -1.835 && p.z< -1.722 && p.y>1.592 && p.y<2.299){
            float upper=smoothstep(-1.835,-1.793,p.z)*(1.-smoothstep(-1.737,-1.722,p.z))
                *smoothstep(1.592,1.621,p.y)*(1.-smoothstep(2.274,2.299,p.y));
            door87=vec3(.74,.53,.336)*upper;
        }else if(p.z> -1.568 && p.z< -1.431 && p.y>.064 && p.y<.858){
            float lower=smoothstep(-1.568,-1.538,p.z)*(1.-smoothstep(-1.445,-1.431,p.z))
                *smoothstep(.064,.100,p.y)*(1.-smoothstep(.829,.858,p.y));
            door87=vec3(.30,.25,.124)*lower;
        }
        float door_edge=smoothstep(.706,.745,p.x)*(1.-smoothstep(1.925,1.962,p.x));
        float source_width=.43+.57*(1.-smoothstep(.78,1.91,p.x));
        fill+=door87*door_edge*source_width*smoothstep(.10,.90,n.z);
    }
	// Actual warm bulb beneath the angled teal desk shade; preserve the
	// physical bronze/green exterior, leave the interactable ring lamp separate.
	if(kind==6. && abs(p.x+.56)<.125 && abs(p.z+1.86)<.13 && p.y<1.17){
		fill+=vec3(1.0,.62,.22);
	}
	if(kind==10.){
		fill+=vec3(1.28,.89,.45);
	}
	// Away-facing bath jamb stays cooler; prevent an unbroken white plane.
	if(abs(n.x)>.8 && p.x>1.92 && p.x<2.16 && p.z>.78){
		c*=mix(vec3(1.),vec3(.86,.86,.92),sunset54);
	}
    // Broad disk of first-bounce irradiance from the exposed parquet, centred
    // between desk and window. Unlike additive ambient, it faces into kitchen
    // fronts and fades out under the desk, behind the wall and on the ceiling.
    vec3 to_pool=vec3(.19,.09,-.09)-p;
    // Only evaluate the disk for front-facing receivers in its actual room.
    float facing87=dot(n,to_pool);
    if(facing87>0. && p.x> -1.88 && (p.x<2.34 || p.z<1.15)){
        float d2=dot(to_pool,to_pool)+.42;
        float front=clamp(facing87*inversesqrt(d2),0.,1.);
        float main_room=(1.-smoothstep(1.98,2.34,p.x)*smoothstep(.68,1.15,p.z))
            *smoothstep(-1.88,-1.35,p.x);
        float bounce_pool=main_room*front*(1./(1.+d2*.28))*(.53+.47*smoothstep(-.04,.52,p.y));
        fill+=vec3(.48,.302,.187)*bounce_pool*shoulder;
    }
    // The soft source seen from the desk is cooler than the sun beam itself.
    // Limited to horizontal timber: the amber floor pool remains legible
    // without recolouring the bathroom or globally raising the exposure.
    if(kind==1. && n.y>.42){
        vec2 t=p.xz-vec2(-.35,-1.68);
        float sky=1./(1.+.69*dot(t,t));
        fill+=vec3(.24,.182,.151)*sky*shoulder;
    }
    // Warm secondary lobe through the study window. Project in world metres.
    float depth68=p.z+2.26;
    vec2 uv68=p.xy-depth68*vec2(.58,-.53)+vec2(.34,0.);
    // The warm second aperture has bounded support. Most of a room frame is
    // outside the pane; no bars, smoothsteps or second BRDF there.
#ifdef STATIC_FACE90
    float window_inc87=face_sun90.y;
#else
    float window_inc87=max(dot(n,vec3(-.41,.43,-.80)),0.);
#endif
    float pass87=0.;
    if(window_inc87>0. && p.z> -1.32 && abs(uv68.x)<.81 && uv68.y>.82 && uv68.y<2.41){
        float pane68=(1.-smoothstep(.68,.81,abs(uv68.x)))*smoothstep(.82,.98,uv68.y)*(1.-smoothstep(2.26,2.41,uv68.y));
        float bars68=smoothstep(.012,.065,abs(uv68.x))*smoothstep(.015,.072,abs(uv68.y-1.66));
        float pass68=pane68*(.09+.91*bars68)*smoothstep(-1.32,-.78,p.z)*(1.-smoothstep(1.95,2.05,p.x)*smoothstep(.75,.82,p.z));
        pass87=pass68;
    }
    float pool68=1./(1.+.53*dot(p.xz-vec2(.85,-.35),p.xz-vec2(.85,-.35)));
    fill+=vec3(.38,.209,.118)*pool68*(.26+.74*max(n.y,0.));
    fill+=vec3(1.13,.77,.37)*pass87*shoulder*window_inc87;
    fill+=vec3(.26,.158,.062)*bounce54.x+vec3(.43,.261,.126)*bounce54.y;
    vec3 sun=vec3(1.32,.743,.326)*direct*plaster_or_wood*shoulder;
	c*=mix(vec3(1.),vec3(.98,.966,.97),sunset54);
	glow+=sunset54*pigment*(fill+sun);
}
