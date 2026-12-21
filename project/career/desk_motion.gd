extends RefCounted
## The desk action poses the visual rig only. The physical capsule, ordinary
## walking, desktop state and career jobs never take a scripted step.
const SOLES := preload("res://sole_profiles.gd")
const CHAIR_X := -.267
const CUSHION_TOP := .539
const SITTING_Z := -1.167
const FOOT_LANE_Z := -1.322
const FACE_DESK := PI
const WALK_PART := .62
const REST_HAND_L := Vector3(-.376,.806,-1.566)
const REST_HAND_R := Vector3(-.132,.802,-1.552)

var phase := ""
var progress := 0.
var enter_seconds := 1.45
var exit_seconds := 1.35
var _work_age := 0.
var _origin := Vector3.ZERO
var _stand_yaw := 0.
var _stand_height := .9
var _height := 1.
var _shoe := 0
var _path: Array[Vector3] = []
var _distance: Array[float] = []
var _length := 0.
var _feet: Array[Transform3D] = []
var _soles: Array[Basis] = []
var _steps: Array[Dictionary] = []

func ready() -> bool:return phase=="seat"
func active() -> bool:return not phase.is_empty()
func reset() -> void:
 phase="";progress=0.;_work_age=0.

func _with_y(p: Vector3,y: float) -> Vector3:return Vector3(p.x,y,p.z)
func _world(rig: Skeleton3D,id: int) -> Transform3D:
 return rig.global_transform*rig.get_bone_global_pose(id)
func _path_add(p: Vector3) -> void:
 if _path.is_empty():
  _path.append(p);_distance.append(0.)
  return
 var length:=p.distance_to(_path.back())
 if length>.010:
  _length+=length;_path.append(p);_distance.append(_length)

func _path_at(u: float) -> Vector3:
 if _path.size()<2:return _path[0]
 var at:=clampf(u,0.,1.)*_length
 for j in range(1,_path.size()-1):
  var mid:=_distance[j]
  var turn:=minf(.084,minf(mid-_distance[j-1],_distance[j+1]-mid)*.45)
  if turn>.001 and absf(mid-at)<turn:
   var center:=_path[j]
   var before:=center+( _path[j-1]-center).normalized()*turn
   var after:=center+(_path[j+1]-center).normalized()*turn
   var w:=(at-mid+turn)/(2.*turn)
   return before.lerp(center,w).lerp(center.lerp(after,w),w)
 for j in range(1,_path.size()):
  if at<=_distance[j]:return _path[j-1].lerp(_path[j],(at-_distance[j-1])/(_distance[j]-_distance[j-1]))
 return _path.back()

func _walk_yaw(t: float) -> float:
 return lerp_angle(_stand_yaw,FACE_DESK,smoothstep(.055,.92,t))

func _flat_contact(side: int,center: Vector3,yaw: float) -> Transform3D:
 var turned:=Basis(Vector3.UP,yaw)
 var sign_f:=1. if side==0 else -1.
 var point:=center+turned*Vector3(sign_f*.096*_height,0.,.016 if side==0 else -.022)
 var rotation:=turned*_soles[side]
 point.y=SOLES.required_y(_shoe,side,rotation,Vector2(point.x,point.z),_height,null)+.002
 return Transform3D(rotation,point)

func _capture(roam,guide,rig: Skeleton3D) -> void:
 var stage=roam.stage
 var start:Vector3=roam.body.position
 _origin=_with_y(start,0.);_stand_yaw=roam.facing;_stand_height=_world(rig,guide.ids.Hips).origin.y
 _height=clampf(stage.pivot.scale.y,.74,1.30);_shoe=stage.visible_footwear()
 _path.clear();_distance.clear();_length=0.;_path_add(_origin)
 # The measured wooden back occupies x(-.50,-.04), z(-.93,-.77), and the
 # seat runs forward to z=-1.26. Approach around it, never through it.
 var right:=start.x>CHAIR_X
 var aisle_x:=.167 if right else -.701
 if start.z>-.745 and start.x>-.650 and start.x<.117:
  _path_add(Vector3(aisle_x,0.,maxf(start.z,-.707)))
 elif start.z>-1.29 and ((right and start.x<.100) or (not right and start.x>-.618)):
  _path_add(Vector3(aisle_x,0.,start.z))
 if start.z>-1.285:_path_add(Vector3(aisle_x,0.,FOOT_LANE_Z))
 _path_add(Vector3(CHAIR_X,0.,FOOT_LANE_Z))
 enter_seconds=clampf(.84+_length*1.01,1.39,2.38)
 exit_seconds=clampf(.87+_length*.98,1.40,2.30)
 _feet.clear();_soles.clear();_steps.clear();_work_age=0.
 for suffix in [".L",".R"]:
  var id:int=guide.ids["Foot"+suffix]
  var world:=_world(rig,id)
  var neutral:=rig.get_bone_global_rest(id).basis.orthonormalized()
  var relative:=world.basis.orthonormalized()*neutral.inverse()
  _soles.append(Basis(Vector3.UP,-_stand_yaw)*relative)
  _feet.append(Transform3D(relative,world.origin))
 var count:=clampi(ceili(_length/.225)+1,3,7)
 var lead:=0 if right else 1
 for n in count:
  var side:=(n+lead)%2
  var final_step:=n>=count-2
  var stride:=1./float(count)
  var stop:=float(n+1)*stride
  var center:=_path_at(1. if final_step else smoothstep(0.,1.,minf(.90,stop+.12)))
  var touchdown:=_flat_contact(side,center,FACE_DESK if final_step else _walk_yaw(stop+.12))
  _steps.append({"side":side,"from":float(n)*stride+.018*stride,"to":stop-.012*stride,"pose":touchdown})
 roam.drive=Vector3.ZERO

func _foot_at(side: int,t: float) -> Transform3D:
 var before:=_feet[side]
 for step: Dictionary in _steps:
  if int(step.side)!=side:continue
  var a:float=step.from;var b:float=step.to
  var next:Transform3D=step.pose
  if t<=a:return before
  if t<b:
   var swing_u:=clampf((t-a)/(b-a),0.,1.)
   var mix_f:=smoothstep(.12,.89,swing_u)
   var point:=before.origin.lerp(next.origin,mix_f)
   point.y+=.071*_height*smoothstep(0.,.28,swing_u)*(1.-smoothstep(.73,1.,swing_u))
   return Transform3D(Basis(before.basis.get_rotation_quaternion().slerp(next.basis.get_rotation_quaternion(),mix_f)),point)
  before=next
 return before

func step(roam,guide,wants_desk: bool,dt: float) -> void:
 var stage=roam.stage
 var rig:Skeleton3D=stage.rig
 if not guide.ids.has("Hips") or not guide.ids.has("Foot.R"):return
 if not wants_desk and phase.is_empty():return
 if phase.is_empty():
  _capture(roam,guide,rig);phase="enter"
 elif wants_desk:
  if phase!="seat":
   phase="enter";progress=minf(progress+dt/enter_seconds,1.)
   if progress>=1.:phase="seat"
 else:
  phase="exit";progress=maxf(progress-dt/exit_seconds,0.)
  if progress<=0.:
   reset();return
 if phase=="seat":_work_age+=dt
 _apply(stage,guide,rig,progress)

func _apply(stage,guide,rig: Skeleton3D,u: float) -> void:
 if u<=.00001:return
 var pivot:Node3D=stage.pivot
 var gait:=clampf(u/WALK_PART,0.,1.)
 var ground_center:=_path_at(smoothstep(0.,1.,gait))
 var sit:=smoothstep(.566,.938,u)
 var press:=smoothstep(.52,.72,u)*(1.-smoothstep(.77,1.,u))
 var motion_weight:=smoothstep(.008,.144,u)
 # The boot must gain its takeoff clearance before the slower body blend
 # finishes; sharing that blend leaves the first/last sole skimming a tile.
 var foot_weight:=smoothstep(.006,.048,u)
 var swing:=sin(TAU*gait*float(_steps.size())*.5)*smoothstep(0.,.19,gait)*(1.-smoothstep(.76,1.,gait))
 var hip:=_with_y(ground_center,_stand_height-.013*absf(swing))
 hip=hip.lerp(Vector3(CHAIR_X,CUSHION_TOP+.094*_height,SITTING_Z),sit)
 hip.z-=.030*press
 var yaw:=_walk_yaw(gait)
 var turn:=Basis(Vector3.UP,yaw)
 var gait_hips:=_world(rig,guide.ids.Hips).origin
 pivot.quaternion=(turn*Basis(Vector3.FORWARD,.022*swing)).get_rotation_quaternion()
 pivot.global_position+=gait_hips.lerp(hip,motion_weight)-_world(rig,guide.ids.Hips).origin
 var look:=angle_difference(yaw,atan2(CHAIR_X-hip.x,SITTING_Z-hip.z))
 var glance:=clampf(look,-1.07,1.07)*smoothstep(.04,.18,u)*(1.-smoothstep(.36,.63,u))
 guide.set_from_rest(rig,"Hips",Basis(Vector3.RIGHT,.064*sit),motion_weight)
 guide.set_from_rest(rig,"Spine",Basis.from_euler(Vector3(.191*sit+.258*press,.20*glance,.02*swing)),motion_weight)
 guide.set_from_rest(rig,"Chest",Basis.from_euler(Vector3(.294*sit+.235*press,.27*glance,.016*swing)),motion_weight)
 guide.set_from_rest(rig,"Head",Basis.from_euler(Vector3(.103*sit-.047*press,.62*glance+.014*sin(_work_age*1.1)*sit,-.023*glance)),motion_weight)
 var inv:=rig.global_transform.affine_inverse()
 for i in 2:
  var side: String=".L" if i==0 else ".R"
  var sign_f:=1. if i==0 else -1.
  var foot:=_foot_at(i,gait)
  guide.bend(rig,"Thigh"+side,"Shin"+side,"Foot"+side,inv*foot.origin,inv.basis*(turn*Vector3(sign_f*.07,.10,1.)),foot_weight)
  var id:int=guide.ids["Foot"+side]
  _set_world(rig,id,foot.basis*rig.get_bone_global_rest(id).basis.orthonormalized(),foot_weight)

  var palm:=smoothstep(.53,.73,u)
  if palm<.00001:continue
  var lift:=smoothstep(.70,.84,u)
  var reach:=smoothstep(.79,.991,u)
  var lap:=hip+Vector3(-.126*sign_f,-.038,-.215)
  var above_lip:=Vector3(CHAIR_X-.115*sign_f,.829,-1.414)
  var desk:=REST_HAND_L if i==0 else REST_HAND_R
  # Hands pass above the front lip, then actually rest on the writing top.
  # Only the held typing gesture has a tiny asymmetric fingertip rhythm.
  var tap:=sin(_work_age*(4.4 if i==0 else 2.9)+float(i)*.83)*smoothstep(.975,1.,u)
  desk.y+=.003*tap
  var hand:=lap.lerp(above_lip,lift).lerp(desk,reach)
  guide.bend(rig,"UpperArm"+side,"LowerArm"+side,"Hand"+side,inv*hand,inv.basis*(turn*Vector3(.78*sign_f,-.83,-.18)),palm)
  guide.set_from_rest(rig,"Hand"+side,Basis(Vector3.UP,-sign_f*1.06)*Basis(Vector3.BACK,-sign_f*.105),palm)
 if u>.08:stage.living.device.visible=false
 stage.hair_motion.refresh_attachment(rig)

func _set_world(rig: Skeleton3D,id: int,basis: Basis,mix_amount: float) -> void:
 var parent:=rig.get_bone_parent(id)
 var root_q:=rig.global_transform.basis.orthonormalized().get_rotation_quaternion()
 var parent_q:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
 var target:Quaternion=parent_q.inverse()*root_q.inverse()*basis.get_rotation_quaternion()
 rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(target.normalized(),mix_amount))
