extends RefCounted
var core85=ClassDB.instantiate("Motion85") if ClassDB.class_exists("Motion85") and not "--script85" in OS.get_cmdline_user_args() else null

# One coupled ring per Muse skirt. Components are radial travel (m),
# twist (radians) and lift (m). All forces are evaluated in pivot space.
const N=24
var folds:=PackedVector3Array()
var speeds:=PackedVector3Array()
var goals:=PackedVector3Array()
var directions:=PackedVector2Array()
var stiffness:=PackedFloat32Array()
var blend:=PackedFloat64Array()
var fan_factor:=PackedFloat64Array()
var thigh_params:=PackedVector3Array()
var active:=false
var last_spin:=0.
var previous:=Vector3.ZERO
var velocity:=Vector3.ZERO
var hip:=Vector3.ZERO
var left:=Vector3.ZERO
var right:=Vector3.ZERO
var radius:=.093
var ids:=PackedInt32Array()

func _init():
 thigh_params.resize(4)
 folds.resize(N);speeds.resize(N);goals.resize(N)
 for i in N:
  var a:=TAU*i/N
  directions.append(Vector2(sin(a),cos(a)))
  blend.append(smoothstep(-.4,.4,directions[i].x))
  fan_factor.append(.00125+.00022*cos(6.*TAU*i/N))
  stiffness.append(104.+16.*sin(3.*a+.4)+9.*cos(7.*a))

var pending89:=false
func step(stage,dt:float,defer89:=false):
 pending89=false
 if not stage.parts.Muse.visible:
  active=false
  return
 var rig:Skeleton3D=stage.rig
 if ids.is_empty():
  for key in ["Hips","Thigh.L","Shin.L","Thigh.R","Shin.R"]:ids.append(rig.find_bone(key))
 var pelvis:=rig.get_bone_global_pose(ids[0])
 hip=pelvis.origin
 var l:=rig.get_bone_global_pose(ids[1]).origin
 var r:=rig.get_bone_global_pose(ids[3]).origin
 left=rig.get_bone_global_pose(ids[2]).origin-l
 right=rig.get_bone_global_pose(ids[4]).origin-r
 radius=clampf(.096+.00034*(stage.state.weight-38)+.00021*(stage.state.legs-50)+.00014*(stage.state.hip-45),.075,.136)
 var pos:Vector3=stage.pivot.transform*hip
 var yaw:float=stage.spin+atan2(pelvis.basis.z.x,pelvis.basis.z.z)
 if not active or dt>.18 or pos.distance_squared_to(previous)>.16:
  folds.fill(Vector3.ZERO);speeds.fill(Vector3.ZERO)
  velocity=Vector3.ZERO;previous=pos;last_spin=yaw;active=true
 elif dt>.00001:
  var omega:=clampf(angle_difference(last_spin,yaw)/dt,-7.,7.)
  var v:Vector3=((pos-previous)/dt).limit_length(2.5)
  var dv:Vector3=(v-velocity)*(1.-exp(-18.*dt))
  velocity+=dv
  var inertia:=(-dv/dt).rotated(Vector3.UP,-stage.spin).limit_length(12.)
  var swing:=Vector2(inertia.x,inertia.z)*.0042
  for i in N:
   var dir:=directions[i]
   var thigh:=right.lerp(left,blend[i])
   var push:=maxf(0.,dir.dot(Vector2(thigh.x,thigh.z))-.018)
   var fan:=omega*omega*fan_factor[i]
   var radial:=fan+dir.dot(swing)+.18*push
   var twist:float=-omega*.027+Vector2(dir.y,-dir.x).dot(swing)*2.1
   goals[i]=Vector3(radial,twist,maxf(0.,radial)*.55+.05*push+.00085*inertia.y)
  # Compute velocities together so the seam has no preferred direction.
  var count:=ceili(dt*120.)
  var h:=dt/count
  if core85!=null:
   var result=core85.pleats(folds,speeds,goals,stiffness,count,h)
   if result.is_empty():core85=null
   else:
    folds=result[0];speeds=result[1]
  if core85==null:
   for sub in count:
    for i in N:
     var lap:=folds[(i+1)%N]+folds[(i+N-1)%N]-2.*folds[i]
     speeds[i]+=((goals[i]-folds[i])*stiffness[i]+lap*77.-speeds[i]*11.8)*h
    for i in N:
     folds[i]=(folds[i]+speeds[i]*h).clamp(Vector3(-.018,-.22,-.007),Vector3(.073,.22,.043))
 previous=pos;last_spin=yaw
 thigh_params[0]=l
 thigh_params[1]=left
 thigh_params[2]=r
 thigh_params[3]=right
 pending89=true
 if not defer89:publish89(stage)

func publish89(stage):
 if not pending89:return
 pending89=false
 var pelvis_params:=Vector4(hip.x,hip.y,hip.z,radius)
 for mat in stage.skirt_materials:
  mat.set_shader_parameter("pleats83",folds)
  mat.set_shader_parameter("pelvis83",pelvis_params)
  mat.set_shader_parameter("thigh83",thigh_params)
