shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D room_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D subject : hint_default_transparent, filter_linear, repeat_disable;
uniform mat4 subject_projection;
uniform float live = 0.0;
uniform float ambience = 1.0;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
vec3 room_probe(vec3 d){
 vec3 a=abs(d);
 int face;vec2 p;
 if(a.x>=a.y && a.x>=a.z){face=d.x>=0.?0:1;p=vec2(d.z*(d.x>=0.?1.:-1.),d.y)/a.x;}
 else if(a.y>=a.z){face=d.y>=0.?2:3;p=vec2(d.x,d.z*(d.y>=0.?1.:-1.))/a.y;}
 else{face=d.z>=0.?4:5;p=vec2(d.x*(d.z>=0.?-1.:1.),d.y)/a.z;}
 vec2 uv=clamp(vec2(p.x,-p.y)*.5+.5,vec2(.004),vec2(.996));
 return textureLod(room_atlas,(vec2(float(face%3),float(face/3))+uv)/vec2(3.,2.),0.).rgb;
}
void fragment(){
 vec3 towards=normalize(world_p-CAMERA_POSITION_WORLD);
 vec3 d=reflect(towards,vec3(0.,0.,-1.));
 vec3 background=room_probe(d)*ambience;
 vec3 combined=background;
 if(live>.5){
  vec4 c=subject_projection*vec4(world_p,1.);
  vec2 uv=(c.xy/max(c.w,.01))*vec2(.5,-.5)+.5;
  if(c.w>.0 && all(greaterThanEqual(uv,vec2(0.))) && all(lessThanEqual(uv,vec2(1.)))){
   vec4 actor=texture(subject,uv);
   // The opaque avatar occupies a transparent viewport; preserve edge coverage.
   combined=mix(background,actor.rgb,actor.a);
  }
 }
 ALBEDO=combined*vec3(.94,.971,.976)+vec3(.012,.017,.018);
}
