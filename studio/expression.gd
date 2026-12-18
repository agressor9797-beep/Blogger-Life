extends RefCounted

# Normalized targets, in millimetres in the neutral mesh coordinate system.
const MOODS=["calm","joy","sad","surprise","annoyed"]
const NAMES=["Joy","Sadness","Surprise","Displeasure"]
var mesh_node:MeshInstance3D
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

func bell(x):
 return exp(-x*x)

func offsets(p):
 var x=abs(p.x)
 var y=p.y
 var lip=bell((y-1477.)/13.)*bell(x/24.)
 var corner=smoothstep(1.,26.,x)*bell((y-1476.)/16.)*bell(max(x-24.,0.)/13.)
 var cheek=bell((x-44.)/24.)*bell((y-1510.)/20.)
 var brow=bell((x-48.)/39.)*bell((y-1580.)/10.)
 var slope=clamp((x-50.)/25.,-1.,1.)*brow
 var lid=bell((x-50.)/30.)*bell((y-1559.)/12.)
 var s=sign(p.x)
 return [
  Vector3(4*s*corner,11*corner-lip+4*cheek+3*brow-3*lid,2*cheek),
  Vector3(-s*corner,-5*corner+lip-8*slope-2*lid,0),
  Vector3(-4*s*corner,-3*lip+11*brow+5*lid,2*lip),
  Vector3(-2*s*corner,-3*corner+8*slope-4*brow-4*lid,0)]

func install(body,mat):
 mesh_node=body
 material=mat
 var original=body.mesh
 var result=ArrayMesh.new()
 result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 for key in NAMES:result.add_blend_shape(key)
 for surface in original.get_surface_count():
  var arrays=original.surface_get_arrays(surface)
  var points=arrays[Mesh.ARRAY_VERTEX]
  var targets:Array[Array]=[]
  var deltas=[]
  for key in NAMES:
   var delta=points.duplicate()
   delta.resize(points.size())
   deltas.append(delta)
  if surface==1:
   var reference=PackedVector2Array()
   for i in points.size():
    var p=points[i]*1000.
    reference.append(Vector2(p.x,p.y-1500.))
    if p.z<36 or p.y<1445 or p.y>1630:continue
    var values=offsets(p)
    for j in NAMES.size():deltas[j][i]+=values[j]*.001
   arrays[Mesh.ARRAY_TEX_UV2]=reference
   material.set_shader_parameter("portrait",true)
   material.set_shader_parameter("eye_uv",make_lookup(points,arrays[Mesh.ARRAY_TEX_UV],arrays[Mesh.ARRAY_INDEX]))
  for delta in deltas:
   var target=[]
   target.resize(Mesh.ARRAY_MAX)
   target[Mesh.ARRAY_VERTEX]=delta
   target[Mesh.ARRAY_NORMAL]=arrays[Mesh.ARRAY_NORMAL]
   target[Mesh.ARRAY_TANGENT]=arrays[Mesh.ARRAY_TANGENT]
   targets.append(target)
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,targets)
  result.surface_set_material(surface,original.surface_get_material(surface))
 body.mesh=result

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

func update(dt):
 next_mood-=dt
 if automatic and next_mood<=0:
  mood=rng.randi_range(1,4) if mood==0 else 0
  next_mood=rng.randf_range(4.,8.) if mood==0 else rng.randf_range(1.7,3.3)
 var target=Vector4.ZERO
 if mood>0:target[mood-1]=1.
 weights=weights.lerp(target,1.-exp(-dt*4.6))
 for i in 4:mesh_node.set_blend_shape_value(i,weights[i])
 look_wait-=dt
 if look_wait<=0:
  destination=Vector2(rng.randf_range(-5.,5.),rng.randf_range(-2.,2.)) if rng.randf()>.35 else Vector2.ZERO
  look_wait=rng.randf_range(.65,3.1)
 gaze=gaze.lerp(destination,1.-exp(-dt*19.))
 blink_wait-=dt
 if blink_wait<-.24:blink_wait=.29 if rng.randf()<.09 else rng.randf_range(1.9,5.7)
 closure=smoothstep(0.,.077,-blink_wait)*(1.-smoothstep(.109,.24,-blink_wait))
 material.set_shader_parameter("look",Vector4(gaze.x,gaze.y,closure,weights.z))
 material.set_shader_parameter("mood",weights)
