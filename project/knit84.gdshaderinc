uniform int fit84=0;
uniform vec3 flow84[6];
uniform vec4 waist84;
uniform vec3 back84;

void knit84(inout vec3 p,inout vec3 normal,inout vec3 tangent,inout vec3 bitangent,vec3 rest){
 float x=abs(rest.x);
 bool pink=fit84==3;
 float sleeve=smoothstep(.178,.255,x)*smoothstep(1.09,1.22,rest.y);
 float drop=1.-smoothstep(pink?.81:1.02,pink?1.12:1.185,rest.y);
 float cuff=fit84==2?smoothstep(.19,.34,x):smoothstep(.22,.49,x)*(1.-.72*smoothstep(.506,.57,x));
 float hood=fit84==2?0.:(1.-sleeve)*smoothstep(1.13,1.31,rest.y)*(1.-smoothstep(1.38,1.46,rest.y))*smoothstep(.067,.148,-rest.z);
 float side=smoothstep(-.156,.156,rest.x);
 vec3 drift=mix(flow84[0],mix(flow84[5],flow84[4],side),.68);
 vec2 radius=p.xz-waist84.xz;
 vec2 radial=normalize(radius+vec2(.00001));
 float angle=waist84.w*drop;
 float c=cos(angle),s=sin(angle);
 mat2 rot=mat2(vec2(c,-s),vec2(s,c));
 // Resist inward motion at the hips. The waistband follows the torso.
 float pull=dot(drift.xz,radial);
 drift.xz+=radial*(max(0.,-pull)*.88+angle*angle*.49);
 drift.y=clamp(drift.y,-.014,.016)+abs(angle)*.066;
 p.xz=waist84.xz+rot*radius;
 p+=drift*drop;
 normal.xz=rot*normal.xz;
 tangent.xz=rot*tangent.xz;
 bitangent.xz=rot*bitangent.xz;
 vec3 arm=rest.x>0.?flow84[2]:flow84[3];
 float tuck=sin(x*109.+rest.y*18.)*length(arm)*.20;
 p+=sleeve*cuff*(arm+normal*tuck);
 vec3 bag=flow84[1];
 bag.z=min(.006,bag.z);
 p+=bag*hood;
}
