extends RefCounted

# Normalized targets, in millimetres in the neutral mesh coordinate system.
const MOODS=["calm","joy","sad","surprise","annoyed"]
const NAMES=["Joy","Sadness","Surprise","Displeasure","MouthOpen"]
var mesh_node:MeshInstance3D
var mouth:MeshInstance3D
var mouth_open=0.
var material:ShaderMaterial
var rng=RandomNumberGenerator.new()
var mood=0
var weights=Vector4.ZERO
var gaze=Vector2.ZERO
var destination=Vector2.ZERO
var look_wait=1.1
var blink_wait=rng.randf_range(1.3,3.7)
var next_mood=5.
var automatic=true
var closure=0.
var _wrote_shapes86:=false
var _applied86:=Vector4.ZERO

# Map the painted eyelids back to the original UV islands, once at load.
func make_lookup(points,uv,indices):
 var image=Image.create(200,80,false,Image.FORMAT_RGF)
 var projected=PackedVector2Array()
 for v in points:projected.append(Vector2(v.x*1000.+100.,v.y*1000.-1510.))
 for i in range(0,indices.size(),3):
  var a=indices[i]
  var b=indices[i+1]
  var c=indices[i+2]
  if min(points[a].z,points[b].z,points[c].z)<.032:continue
  var u=projected[a]
  var v=projected[b]
  var w=projected[c]
  var transform=Transform2D(v-u,w-u,u)
  if abs(transform.determinant())<.00001:continue
  var inv=transform.affine_inverse()
  for y in range(max(0,ceil(min(u.y,v.y,w.y))),min(80,1+floor(max(u.y,v.y,w.y)))):
   for x in range(max(0,ceil(min(u.x,v.x,w.x))),min(200,1+floor(max(u.x,v.x,w.x)))):
    var q=inv*Vector2(x,y)
    if q.x<0 or q.y<0 or q.x+q.y>1:continue
    var source=uv[a]*(1.-q.x-q.y)+uv[b]*q.x+uv[c]*q.y
    image.set_pixel(x,y,Color(source.x,source.y,0))
 return ImageTexture.create_from_image(image)

# A short fixation leads the head and chest filters in stage.gd. Facial response
# lags behind the eyes; a second tap redirects the gaze without snapping the pose.
var touch_target:=Vector2.ZERO
var touch_left:=0.
var microsaccade:=Vector2.ZERO
var micro_wait:=.48
var blink_duration:=.215
var second_blink:=false
var mood_strength:=.5
var acknowledgment:=0.

func attend(direction:Vector2):
 touch_target=direction.clamp(Vector2(-1.,-1.),Vector2.ONE)*Vector2(5.3,2.4)
 touch_left=1.92
 destination=Vector2.ZERO
 look_wait=touch_left+.65
 microsaccade=Vector2.ZERO
 micro_wait=.38

func update_eyes(dt:float,attention:float,tidy:float,travel:float,lead:float):
 look_wait-=dt
 micro_wait-=dt
 if look_wait<=0.:
  # Return to eye contact between lateral fixations.
  if destination.length_squared()>.8:
   destination=Vector2.ZERO
   look_wait=rng.randf_range(1.6,3.8)
  else:
   destination=Vector2(rng.randf_range(-4.3,4.3),rng.randf_range(-1.85,1.7))
   look_wait=rng.randf_range(.55,1.45)
   if destination.length()>3. and blink_wait>0. and blink_wait<.55:blink_wait=.02
 if micro_wait<=0.:
  microsaccade=Vector2(rng.randf_range(-.34,.34),rng.randf_range(-.19,.19))
  micro_wait=rng.randf_range(.28,.92)
 var fixation:=smoothstep(.20,.64,touch_left)
 var focus:Vector2=destination.lerp(touch_target,fixation)+microsaccade
 focus=focus.lerp(Vector2(lead*3.1,-.6)+destination*.22,travel)
 focus=focus.lerp(Vector2(-1.,-2.),attention).lerp(Vector2(2.,-2.),tidy)
 gaze=gaze.lerp(focus,1.-exp(-dt*26.))
 blink_wait-=dt
 if blink_wait<=-blink_duration:
  second_blink=not second_blink and rng.randf()<.11
  blink_wait=.13 if second_blink else rng.randf_range(2.1,5.6)
  blink_duration=.182 if second_blink else rng.randf_range(.195,.265)
 var phase:float=-blink_wait/blink_duration
 closure=smoothstep(0.,.31,phase)*(1.-smoothstep(.48,1.,phase))
 material.set_shader_parameter("look",Vector4(gaze.x,gaze.y,closure,weights.z))

func update(dt,attention=0.,smile=0.,tidy=0.,travel=0.,lead=0.,write_shapes:=true):
 touch_left=maxf(0.,touch_left-dt)
 if travel>.25 or maxf(attention,tidy)>.3:touch_left=0.
 var elapsed:=1.92-touch_left
 var response:=smoothstep(.13,.56,elapsed)*smoothstep(0.,.79,touch_left)
 acknowledgment=lerpf(acknowledgment,response,1.-exp(-dt*9.))
 next_mood-=dt
 if automatic and next_mood<=0 and touch_left==0.:
  if mood==0:
   var roll=rng.randf()
   mood=1 if roll<.57 else (3 if roll<.83 else (2 if roll<.94 else 4))
   mood_strength=rng.randf_range(.32,.68) if mood==1 else rng.randf_range(.12,.29)
   next_mood=rng.randf_range(1.25,2.75)
  else:
   mood=0
   next_mood=rng.randf_range(4.5,9.5)
 var target=Vector4.ZERO
 if mood>0:target[mood-1]=mood_strength if automatic else 1.
 if automatic:
  if touch_left>0.:
   var interest:=smoothstep(.02,.16,elapsed)*(1.-smoothstep(.16,.53,elapsed))
   target=Vector4(.62*response,0.,.14*interest,0.)
  target=target.lerp(Vector4(.68*smile,0,0,0),maxf(attention,tidy))
 weights=weights.lerp(target,1.-exp(-dt*(6.8 if touch_left>0. else 3.5)))
 # Settle tiny tails exactly, so relaxed faces stop uploading morph weights.
 for i in 4:
  if absf(weights[i]-target[i])<.0005:weights[i]=target[i]
 mouth_open=weights.z
 if write_shapes:
  # The head and mouth share these five expression targets. Facial sliders
  # use different indices. Never queue the same engine-float value twice.
  if not _wrote_shapes86 or weights!=_applied86:
   for i in 4:
    if not _wrote_shapes86 or weights[i]!=_applied86[i]:
     mesh_node.set_blend_shape_value(i,weights[i]);mouth.set_blend_shape_value(i,weights[i])
   if not _wrote_shapes86 or weights.z!=_applied86.z:
    mesh_node.set_blend_shape_value(4,mouth_open);mouth.set_blend_shape_value(4,mouth_open)
   _applied86=weights
   _wrote_shapes86=true
 else:
  # The diagnostic mask can externally zero/restore both meshes.
  _wrote_shapes86=false
 update_eyes(dt,attention,tidy,travel,lead)

# Same bind-space sculpt as tools/one_mouth.py. UV2 carries the upper-lip
# corrective so the coincident lower edge can keep independent skin weights.
func bell(value):
 return exp(-value*value)

func offsets(p,opening,interior):
 var x=abs(p.x)
 var y=1476.3 if interior else p.y
 var mask=1. if interior else smoothstep(30.,80.,p.z)
 var corner=smoothstep(0.,21.,x)*bell(max(x-22.,0.)/11.)*bell((y-1476.)/13.)*mask
 var cheek=bell((x-42.)/22.)*bell((y-1508.)/18.)*mask
 var brow=bell((x-50.)/36.)*bell((y-1580.)/11.)*mask
 var slope=(x-50.)/32.*brow
 return [
  Vector3(sign(p.x)*2.1*corner,4.1*corner+1.6*cheek+1.5*brow,.8*cheek),
  Vector3(0,-2.*corner-3.1*slope,0),
  Vector3(-sign(p.x)*2.8*corner,3.2*brow,0),
  Vector3(0,-1.3*corner+3.2*slope-1.6*brow,0),
  Vector3(0,opening,0)]
