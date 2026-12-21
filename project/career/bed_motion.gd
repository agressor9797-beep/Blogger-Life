extends RefCounted
## Bodyweight-led bed choreography. Targets are world-space contacts on the
## authored mattress and floor; the original collision capsule stays in the aisle.
const PHASES := ["bed_enter","bed","bed_exit"]
const ENTER_SECONDS := 3.25
const EXIT_SECONDS := 3.48
const AISLE_X := -2.44
const SEAT_X := -2.87
const REST_X := -3.34
const PILLOW_Z := -1.58
const PAD_TOP := .66
const EDGE_TOP := .623
const AISLE_YAW := PI*.5
const SOLES := preload("res://sole_profiles.gd")
const BED_FOOT_TILT := -.88
const BED_REST_TWIST := .3285

var phase:=""
var elapsed:=0.
var done:=false
var progress:=0.
var _stand_hips:=Vector3.ZERO
var _stand_yaw:=0.
var _seat_z:=0.
var _rest_z:=0.
var _rest_hip_y:=0.
var _height:=1.
var _ankles:Array[Vector3]=[]
var _ankle_rot:Array[Quaternion]=[]
var _leg_reach:Array[float]=[]
var _floor_ankle:Array[float]=[]
var _bed_ankle:Array[float]=[]
var _exit_rest_u:=1.

func reset() -> void:
 phase="";elapsed=0.;done=false;progress=0.

func _point(rig:Skeleton3D,id:int) -> Vector3:
 return rig.to_global(rig.get_bone_global_pose(id).origin)

func _capture(roam,guide,rig:Skeleton3D) -> void:
 _stand_yaw=roam.facing
 _stand_hips=_point(rig,guide.ids.Hips)
 _seat_z=clampf(_stand_hips.z-.07,-.76,-.38)
 _height=clampf(roam.stage.pivot.scale.y,.74,1.30)
 # Target the pillow with the actor's current head reach rather than move a
 # feet-anchored root by a fixed offset for every different body.
 var h_reach:=_point(rig,guide.ids.Head).distance_to(_stand_hips)
 _rest_z=clampf(PILLOW_Z+h_reach*.982,-1.03,-.74)
 _rest_hip_y=PAD_TOP+.099*_height
 _ankles.clear();_ankle_rot.clear();_leg_reach.clear();_floor_ankle.clear();_bed_ankle.clear()
 var unyaw:=Basis(Vector3.UP,-_stand_yaw)
 var rig_basis:=rig.global_transform.basis.orthonormalized()
 for side:String in [".L",".R"]:
  var foot:int=guide.ids["Foot"+side]
  var shin:int=guide.ids["Shin"+side]
  var thigh:int=guide.ids["Thigh"+side]
  var w_foot:=_point(rig,foot)
  var w_shin:=_point(rig,shin)
  _ankles.append(w_foot)
  _ankle_rot.append((unyaw*rig_basis*rig.get_bone_global_pose(foot).basis.orthonormalized()).get_rotation_quaternion())
  _leg_reach.append(_point(rig,thigh).distance_to(w_shin)+w_shin.distance_to(w_foot))
  var i:=_ankles.size()-1
  var shoe: int=roam.stage.visible_footwear()
  var bed_basis:=Basis(Vector3.RIGHT,BED_FOOT_TILT)*Basis(Vector3.UP,-BED_REST_TWIST*.52)
  _floor_ankle.append(_sole_height(rig,foot,i,shoe,Basis(Vector3.UP,AISLE_YAW)*Basis(_ankle_rot[i]),.0))
  _bed_ankle.append(_sole_height(rig,foot,i,shoe,bed_basis*Basis(_ankle_rot[i]),.658 if i==0 else .676))
 # The contact sequence, not residual stick input, governs the new steps.
 roam.drive=Vector3.ZERO

func _sole_height(rig:Skeleton3D,foot:int,side:int,shoe:int,world_basis:Basis,surface:float) -> float:
 # The profiles were measured separately for bare feet and each shoe.
 # A local quilt plane instead of the walking terrain grid grounds the heel.
 var rest:=rig.get_bone_global_rest(foot).basis.orthonormalized()
 var rotated:=world_basis*rest.inverse()
 var low:=0.
 for sample:Vector3 in SOLES.flat_points[SOLES.kind(shoe)][side]:
  low=minf(low,(rotated*sample).y*_height)
 return surface-low+.004

func _between(a:float,b:float,x:float) -> float:
 return smoothstep(a,b,x)

func _exit_u(seconds:float) -> float:
 # Wake, push up, pivot feet through the air, sit on both feet, stand,
 # and finally take two small planted steps back to the original aisle.
 if _exit_rest_u<.47:return lerpf(_exit_rest_u,0.,_between(.08,1.3,seconds))
 if seconds<.16:return _exit_rest_u
 if seconds<1.90:return lerpf(_exit_rest_u,.47,(seconds-.16)/1.74)
 if seconds<2.10:return .47
 if seconds<2.76:return lerpf(.47,.235,(seconds-2.10)/.66)
 return lerpf(.235,0.,clampf((seconds-2.76)/(EXIT_SECONDS-2.76),0.,1.))

func step(roam,guide,next_phase:String,dt:float) -> void:
 var stage=roam.stage
 var rig:Skeleton3D=stage.rig
 if not guide.ids.has("Hips") or not guide.ids.has("Foot.R"):
  # A nonstandard diagnostic rig must not leave the simulation locked.
  phase=next_phase;done=true
  return
 if next_phase!=phase:
  if phase.is_empty() or next_phase=="bed_enter":_capture(roam,guide,rig)
  if next_phase=="bed_exit":_exit_rest_u=progress
  phase=next_phase;elapsed=0.;done=false
 else:
  elapsed+=dt
 match phase:
  "bed_enter":
   done=elapsed>=ENTER_SECONDS
   progress=clampf(elapsed/ENTER_SECONDS,0.,1.)
  "bed":
   progress=1.;done=true
  "bed_exit":
   progress=_exit_u(elapsed);done=elapsed>=(1.3 if _exit_rest_u<.47 else EXIT_SECONDS)
 _apply(stage,guide,rig,progress)

func _apply(stage,guide,rig:Skeleton3D,u:float) -> void:
 if u<=.00001:return
 var pivot:Node3D=stage.pivot
 var align:=_between(0.,.255,u)
 var sit:=_between(.235,.466,u)
 var turn:=_between(.52,.81,u)
 var lower:=_between(.58,.975,u)
 var rise_arc:=_between(.23,.36,u)*(1.-_between(.36,.47,u))
 var body_yaw:=lerp_angle(lerp_angle(_stand_yaw,AISLE_YAW,align),0.,turn)
 var twist:=_between(.54,.77,u)*(1.-.55*_between(.79,.99,u))*.73
 var pitch:=.072*rise_arc - 1.345*lower - .075*_between(.32,.44,u)*(1.-_between(.49,.61,u))
 var breath:=sin(elapsed*1.72)*.008 if phase=="bed" else 0.
 var weight:=_between(0.,.145,u)
 var starting_hips:=_point(rig,guide.ids.Hips)
 var aisle:=Vector3(AISLE_X,_stand_hips.y,_seat_z+.021)
 var seat:=Vector3(SEAT_X,EDGE_TOP+.092*_height,_seat_z)
 var rest_pose:=Vector3(REST_X,_rest_hip_y,_rest_z)
 var hip:=_stand_hips.lerp(aisle,align).lerp(seat,sit).lerp(rest_pose,turn)
 hip.y+=.023*sin(PI*align)*(1.-sit)+.033*sin(PI*turn)
 var basis:=Basis(Vector3.UP,body_yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,-twist)
 pivot.quaternion=basis.get_rotation_quaternion()
 # Remove the angled root's baked translation of the pelvis; it is the
 # measured pelvis, not the root near the toes, that touches the bed.
 pivot.global_position+=hip-_point(rig,guide.ids.Hips)
 pivot.global_position+=starting_hips.lerp(_stand_hips,weight)-_stand_hips if u<.145 else Vector3.ZERO

 guide.set_from_rest(rig,"Spine",Basis(Vector3.RIGHT,.16*rise_arc-.038*lower),weight)
 guide.set_from_rest(rig,"Chest",Basis.from_euler(Vector3(.095*rise_arc-.015*lower+breath,.037*turn,-.048*sin(PI*turn))),weight)
 guide.set_from_rest(rig,"Head",Basis.from_euler(Vector3(-.12*rise_arc+.09*lower,-.09*lower,.026*sin(PI*turn))),weight)
 var inv:=rig.global_transform.affine_inverse()
 var facing:=Basis(Vector3.UP,body_yaw)
 var control_yaw:=Basis(Vector3.UP,lerp_angle(_stand_yaw,AISLE_YAW,align))
 var raised:=_between(.49,.668,u)
 var legs_cross:=_between(.629,.86,u)
 var foot_settle:=_between(.82,.998,u)
 var arm_support:=_between(.305,.474,u)*(1.-_between(.69,.846,u))
 for i in 2:
  var left:=i==0
  var side: String=".L" if left else ".R"
  var sign_f:=1. if left else -1.
  var step_start:=.025 if left else .115
  var step_w:=_between(step_start,step_start+.125,u)
  var ankle_floor_y:=_floor_ankle[i]
  var floor_goal:=Vector3(AISLE_X-.043,ankle_floor_y,_seat_z-sign_f*.103+.035*sign_f)
  var ground_foot:=_ankles[i].lerp(floor_goal,step_w)
  ground_foot.y+=.085*_height*sin(PI*step_w)
  var mattress_foot:=Vector3(REST_X+sign_f*.085,_bed_ankle[i],minf(.147,_rest_z+_leg_reach[i]*.959)+sign_f*.018)
  var foot:=ground_foot.lerp(mattress_foot,legs_cross)
  foot.y=lerpf(ground_foot.y,mattress_foot.y+.145*_height,raised)
  foot.y=lerpf(foot.y,mattress_foot.y,foot_settle)
  var knee_world:Vector3=facing*Vector3(sign_f*.08,0.,1.)
  knee_world=knee_world.lerp(Vector3(sign_f*.09,1.,.12),_between(.47,.76,u))
  guide.bend(rig,"Thigh"+side,"Shin"+side,"Foot"+side,inv*foot,inv.basis*knee_world,weight)
  var flat_q:Quaternion=control_yaw.get_rotation_quaternion()*_ankle_rot[i]
  var bed_q:Quaternion=(Basis(Vector3.RIGHT,BED_FOOT_TILT)*Basis(Vector3.UP,-twist*.52)).get_rotation_quaternion()*_ankle_rot[i]
  _set_world(rig,guide.ids["Foot"+side],flat_q.slerp(bed_q,raised),weight)

  var lap:=hip+facing*Vector3(.147*sign_f,-.085,.25)
  # Separate end contacts: bracing hand releases onto the quilt, the
  # other rests over the lower abdomen instead of both wrists floating.
  var relaxed:=Vector3(REST_X+.19,PAD_TOP+.058,_rest_z+.035) if left else Vector3(REST_X-.033,_rest_hip_y+.113*_height,_rest_z-.101)
  var hand:=lap.lerp(relaxed,lower)
  var support_point:=Vector3(-2.975,EDGE_TOP+.063,_seat_z-.191)
  if left:hand=hand.lerp(support_point,arm_support)
  var elbow_out:Vector3=facing*Vector3(sign_f*.82,-.26,-.33)
  elbow_out=elbow_out.lerp(Vector3(sign_f,.24,-.21),lower)
  guide.bend(rig,"UpperArm"+side,"LowerArm"+side,"Hand"+side,inv*hand,inv.basis*elbow_out,weight)
  var relaxed_wrist:=Basis(Vector3.UP,-.66*sign_f)*Basis(Vector3.BACK,-.24*sign_f)
  guide.set_from_rest(rig,"Hand"+side,relaxed_wrist,weight*(.57 if left and arm_support>.18 else .83))
 stage.living.device.visible=false

func _set_world(rig:Skeleton3D,id:int,wanted:Quaternion,mix_amount:float) -> void:
 var parent:=rig.get_bone_parent(id)
 var rig_rotation:=rig.global_transform.basis.orthonormalized().get_rotation_quaternion()
 var parent_rotation:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
 var target:=parent_rotation.inverse()*rig_rotation.inverse()*wanted
 rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(target.normalized(),mix_amount))
