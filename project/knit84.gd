extends RefCounted
var core85=ClassDB.instantiate("Motion85") if ClassDB.class_exists("Motion85") and not "--script85" in OS.get_cmdline_user_args() else null

# Torso hem, hood bag, left and right forearm, then left and right hem.
# Track accelerations in world space so uniform travel produces no drag.
const K=[103.,131.,156.,156.,94.,99.]
var mats:={"Haze":[],"Cloud":[],"PinkCozyHoodie":[]}
var current:=""
var ids:=PackedInt32Array()
var anchors:=PackedVector3Array()
var last:=PackedVector3Array()
var velocity:=PackedVector3Array()
var offset:=PackedVector3Array()
var speed:=PackedVector3Array()
var local:=PackedVector3Array()
var last_angle:=0.
var twist:=0.
var twist_speed:=0.

func _init():
 for a in [anchors,last,velocity,offset,speed,local]:a.resize(6)

func bind_pink(node:MeshInstance3D):
 var mesh:=node.mesh
 var src:=mesh.surface_get_material(0) as StandardMaterial3D
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://pink84.gdshader")
 for key in ["albedo_texture","normal_texture","roughness_texture","normal_scale","metallic","roughness","metallic_specular","vertex_color_use_as_albedo"]:
  mat.set_shader_parameter(key,src.get(key))
 # Build once on first equip. Nearest texel per original vertex, no UV edits.
 var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var img:=Image.create(256,ceili(points.size()/256.),false,Image.FORMAT_RGBA8)
 for i in points.size():
  var p:=points[i]
  img.set_pixel(i%256,i>>8,Color(.5+p.x/1.2,p.y-.65,.5+p.z*2.,1.))
 mat.set_shader_parameter("pattern84",ImageTexture.create_from_image(img))
 mat.set_shader_parameter("fit84",3)
 node.set_surface_override_material(0,mat)
 mats.PinkCozyHoodie.append(mat)

var pending89:=false
var waist89:Vector4
var back89:Vector3
func step(stage,dt:float,defer89:=false):
 pending89=false
 var name:=""
 if stage.parts.Haze.visible:name="Haze"
 elif stage.parts.Cloud.visible:name="Cloud"
 elif stage.parts.has("PinkCozyHoodie") and stage.parts.PinkCozyHoodie.visible:name="PinkCozyHoodie"
 if name.is_empty():
  current=""
  return
 var rig:Skeleton3D=stage.rig
 if ids.is_empty():
  for bone in ["Hips","Chest","LowerArm.L","Hand.L","LowerArm.R","Hand.R","UpperArm.L","UpperArm.R"]:
   ids.append(rig.find_bone(bone))
 var hip:=rig.get_bone_global_pose(ids[0])
 var chest:=rig.get_bone_global_pose(ids[1])
 var waist:=hip.origin.lerp(chest.origin,.33)
 var turn:=Basis(Vector3.UP,stage.spin)
 var inverse:=turn.transposed()
 var origin:Vector3=stage.pivot.position
 var chest_rot:=chest.basis*rig.get_bone_global_rest(ids[1]).basis.inverse()
 var yaw:float=stage.spin+atan2(chest_rot.z.x,chest_rot.z.z)
 anchors[0]=waist
 anchors[1]=chest.origin+chest_rot*Vector3(0,.07,-.15)
 for i in 2:
  var elbow:=rig.get_bone_global_pose(ids[2+2*i]).origin
  var other:=rig.get_bone_global_pose(ids[6+i] if name=="Cloud" else ids[3+2*i]).origin
  anchors[2+i]=elbow.lerp(other,.4 if name=="Cloud" else .62)
  anchors[4+i]=waist+chest_rot*Vector3(.17 if i==0 else -.17,0,0)
 for i in 6:anchors[i]=origin+turn*anchors[i]
 if current!=name or dt>.15 or last[0].distance_squared_to(anchors[0])>.16:
  velocity.fill(Vector3.ZERO);offset.fill(Vector3.ZERO);speed.fill(Vector3.ZERO)
  twist=0.;twist_speed=0.;current=name
 elif dt>.00001:
  var n:=ceili(dt*120.)
  var h:=dt/n
  var omega:=clampf(angle_difference(last_angle,yaw)/dt,-7.,7.)
  var drag:=1.-exp(-dt*17.)
  var gain:=1. if name=="PinkCozyHoodie" else (.87 if name=="Cloud" else .68)
  if core85!=null:
   var result=core85.fabric(anchors,last,velocity,speed,offset,dt,drag,gain)
   if result.is_empty():core85=null
   else:
    velocity=result[0];speed=result[1];offset=result[2]
  if core85==null:
   for i in 6:
    var dv:=((anchors[i]-last[i])/dt-velocity[i])*drag
    velocity[i]+=dv
    var force:=(-dv/dt).limit_length(16.)*gain*(.5 if i==1 else (.34 if i==2 or i==3 else .46))
    var velocity_i:=speed[i]
    var offset_i:=offset[i]
    var spring:=float(K[i])
    for j in n:
     velocity_i+=(force-offset_i*spring-velocity_i*14.)*h
     offset_i+=velocity_i*h
    speed[i]=velocity_i
    offset[i]=offset_i.limit_length(.028 if i==1 else (.018 if i==2 or i==3 else .04))
  for j in n:
   twist_speed+=((-omega*.024*gain-twist)*120.-twist_speed*13.)*h
   twist=clampf(twist+twist_speed*h,-.17,.17)
 last_angle=yaw
 for i in 6:
  last[i]=anchors[i]
  local[i]=inverse*offset[i]
 waist89=Vector4(waist.x,waist.y,waist.z,twist)
 back89=chest.origin
 pending89=true
 if not defer89:publish89()

func publish89():
 if not pending89:return
 pending89=false
 for mat in mats[current]:
  mat.set_shader_parameter("flow84",local)
  mat.set_shader_parameter("waist84",waist89)
  mat.set_shader_parameter("back84",back89)
