extends RefCounted
## Contact-led bed action. Entry and waking have separate timing; all targets
## below are world contacts on the existing bed, not a tilted root at the toes.
const PHASES := ["bed_enter","bed","bed_exit"]
const ENTER_SECONDS := 3.84
const EXIT_SECONDS := 3.69
const AISLE_X := -2.44
const SEAT_X := -2.87
const REST_X := -3.32
const PILLOW_Z := -1.57
const PAD_TOP := .66
const EDGE_TOP := .623
const AISLE_YAW := PI*.5
const SIDE_ROLL := 1.14
const REST_PITCH := -1.503
const SOLES := preload("res://sole_profiles.gd")
const HAND_PILLOW := Vector3(-3.23,.790,-1.507)
const HAND_REST := Vector3(-3.098,.731,-1.154)

var phase := ""
var elapsed := 0.
var done := false
var progress := 0.
var _stand_hips := Vector3.ZERO
var _stand_yaw := 0.
var _seat_z := 0.
var _rest_z := 0.
var _height := 1.
var _ankles: Array[Vector3] = []
var _ankle_rot: Array[Quaternion] = []
var _leg_reach: Array[float] = []
var _floor_ankle: Array[float] = []
var _bed_ankle: Array[float] = []
var _pillow_wrists: Array[Quaternion] = []
var _neutral_wrists: Array[Quaternion] = []
var _wake_idle_feet: Array[Vector3] = []
var _wake_idle_rotation: Array[Quaternion] = []

func reset() -> void:
 phase="";elapsed=0.;done=false;progress=0.

func _point(rig: Skeleton3D,id: int) -> Vector3:
 return rig.to_global(rig.get_bone_global_pose(id).origin)

func _capture(roam,guide,rig: Skeleton3D) -> void:
 _stand_yaw=roam.facing
 _stand_hips=_point(rig,guide.ids.Hips)
 _seat_z=clampf(_stand_hips.z-.17,-.84,-.61)
 _height=clampf(roam.stage.pivot.scale.y,.74,1.30)
 var head_reach:=_point(rig,guide.ids.Head).distance_to(_stand_hips)
 _rest_z=clampf(PILLOW_Z+head_reach*.982,-1.075,-.73)
 _ankles.clear();_ankle_rot.clear();_leg_reach.clear();_floor_ankle.clear();_bed_ankle.clear()
 _pillow_wrists.clear();_neutral_wrists.clear()
 _wake_idle_feet.clear();_wake_idle_rotation.clear()
 var unyaw:=Basis(Vector3.UP,-_stand_yaw)
 var body_basis:=rig.global_transform.basis.orthonormalized()
 var shoe: int=roam.stage.visible_footwear()
 for side:String in [".L",".R"]:
  var foot: int=guide.ids["Foot"+side]
  var shin: int=guide.ids["Shin"+side]
  var thigh: int=guide.ids["Thigh"+side]
  var w_foot:=_point(rig,foot)
  var w_shin:=_point(rig,shin)
  _ankles.append(w_foot)
  _ankle_rot.append((unyaw*body_basis*rig.get_bone_global_pose(foot).basis.orthonormalized()).get_rotation_quaternion())
  _leg_reach.append(_point(rig,thigh).distance_to(w_shin)+w_shin.distance_to(w_foot))
  var i:=_ankles.size()-1
  _floor_ankle.append(_sole_height(rig,foot,i,shoe,Basis(Vector3.UP,AISLE_YAW)*Basis(_ankle_rot[i]),.0))
  _bed_ankle.append(_sole_height(rig,foot,i,shoe,_bed_foot_basis(i)*Basis(_ankle_rot[i]),.645 if i==0 else .628))
  var wrist: int=guide.ids["Hand"+side]
  var rest:=rig.get_bone_global_rest(wrist).basis.orthonormalized()
  _neutral_wrists.append(rest.get_rotation_quaternion())
  _pillow_wrists.append((Basis(Vector3.UP,1.34 if i==0 else .96)*Basis(Vector3.BACK,-.08 if i==0 else .11)*Basis(Vector3.RIGHT,.32 if i==0 else .14)*rest).get_rotation_quaternion())
 roam.drive=Vector3.ZERO

func _bed_foot_basis(side: int) -> Basis:
 # Different toe angles; the resting contact is the side/heel of each sole.
 return Basis(Vector3.UP,.43 if side==0 else .68)*Basis(Vector3.RIGHT,-.39 if side==0 else -.24)*Basis(Vector3.BACK,-.69 if side==0 else -1.03)

func _sole_height(rig: Skeleton3D,foot: int,side: int,shoe: int,world_basis: Basis,surface: float) -> float:
 var rest:=rig.get_bone_global_rest(foot).basis.orthonormalized()
 var rotated:=world_basis*rest.inverse()
 var low:=0.
 for sample: Vector3 in SOLES.flat_points[SOLES.kind(shoe)][side]:
  low=minf(low,(rotated*sample).y*_height)
 return surface-low+.003

func _ease(start: float,end: float,t: float) -> float:
 return smoothstep(start,end,t)

func _pulse(start: float,peak_a: float,peak_b: float,end: float,t: float) -> float:
 return _ease(start,peak_a,t)*(1.-_ease(peak_b,end,t))

func step(roam,guide,next_phase: String,dt: float) -> void:
 var stage=roam.stage
 var rig: Skeleton3D=stage.rig
 if not guide.ids.has("Hips") or not guide.ids.has("Foot.R"):
  # A nonstandard diagnostic rig must not leave the simulation locked.
  phase=next_phase;done=true
  return
 if next_phase!=phase:
  if phase.is_empty() or next_phase=="bed_enter":_capture(roam,guide,rig)
  phase=next_phase;elapsed=0.;done=false
 else:
  elapsed+=dt
 match phase:
  "bed_enter":
   done=elapsed>=ENTER_SECONDS
   progress=clampf(elapsed/ENTER_SECONDS,0.,1.)
   _apply(stage,guide,rig,progress,false)
  "bed":
   progress=1.;done=true
   _apply(stage,guide,rig,1.,false)
  "bed_exit":
   done=elapsed>=EXIT_SECONDS
   var wake:=clampf(elapsed/EXIT_SECONDS,0.,1.)
   progress=1.-wake
   _apply(stage,guide,rig,wake,true)

# A planted foot has constant world translation AND world rotation. These
# independent steps are not driven by the yaw of the pelvis.
func _floor_step(i: int,t: float,wake: bool) -> float:
 if wake:return _ease(.819,.914,t) if i==1 else _ease(.915,1.,t)
 return _ease(.051,.169,t) if i==0 else _ease(.172,.306,t)

func _floor_point(i: int) -> Vector3:
 return Vector3(-2.479 if i==0 else -2.449,_floor_ankle[i],_seat_z+(-.084 if i==0 else .094))

func _quilt_point(i: int) -> Vector3:
 return Vector3(-3.289 if i==0 else -3.096,_bed_ankle[i],_rest_z+_leg_reach[i]*(.915 if i==0 else .797))

func _flight(i: int,t: float,wake: bool) -> Vector3:
 # Bend/take weight off one foot, travel sideways just clear of the seam,
 # then lower the heel. The delays and the path are not reversed on wake.
 var start:=0.
 var finish:=0.
 if wake:
  start=.365 if i==0 else .201
  finish=.670 if i==0 else .550
 else:
  start=.478 if i==0 else .536
  finish=.773 if i==0 else .902
 var a:=clampf((t-start)/(finish-start),0.,1.)
 var air:=_ease(0.,.755,a) if wake else _ease(.232,.923,a)
 var from:=_quilt_point(i) if wake else _floor_point(i)
 var to:=_floor_point(i) if wake else _quilt_point(i)
 var position:=from.lerp(to,air)
 var above:=maxf(from.y,to.y)+(.074 if i==0 else .073)*_height
 # The outer edge is not a horizontal tween of the end contacts. Move the
 # boot in X only once fully lifted; when waking, clear the edge in X before
 # feeding the weight down to the floor. Keep the turn during flight only.
 if wake:
  position.y=lerpf(lerpf(from.y,above,_ease(0.,.29,a)),to.y,_ease(.652,1.,a))
  position.z-=.077*sin(PI*air)
 else:
  position.y=lerpf(lerpf(from.y,above,_ease(0.,.394,a)),to.y,_ease(.664,1.,a))
  position.z-=(.181 if i==0 else .038)*sin(PI*air)
 return position

# Approach ankles can be captured between steps. Releasing into that stale
# pose leaves the nominal supporting shoe above the floor on a compact rig.
# The idle pose already computed this frame is our final planted destination.
func _capture_wake_idle(stage,rig: Skeleton3D,guide) -> void:
 var pivot: Node3D=stage.pivot
 var prior_rotation:=pivot.quaternion
 # The locomotion pose is rebuilt before fixtures, but the stage node can
 # retain the bed's previous X/Z tilt. Sample the neutral aisle orientation.
 pivot.quaternion=Quaternion(Vector3.UP,_stand_yaw)
 var shoe: int=stage.visible_footwear()
 for suffix: String in [".L",".R"]:
  var id: int=guide.ids["Foot"+suffix]
  var world_pose:=rig.global_transform*rig.get_bone_global_pose(id)
  var relative:=world_pose.basis*rig.get_bone_global_rest(id).basis.orthonormalized().inverse()
  var offset_y:=0.
  var i:=_wake_idle_feet.size()
  for point: Vector3 in SOLES.flat_points[SOLES.kind(shoe)][i]:
   offset_y=minf(offset_y,(relative*point).y)
  # Use actual transformed stock hull height rather than an ankle radius
  # or the residual tilt of the frame where the player tapped the bed.
  var heel:=world_pose.origin
  heel.y=.003-offset_y
  _wake_idle_feet.append(heel)
  _wake_idle_rotation.append(world_pose.basis.orthonormalized().get_rotation_quaternion())
 pivot.quaternion=prior_rotation

# Solve vertical reach in the same rig coordinates as RoomActions.bend.
# This matters for short morphs: the pivot scales vertically but not in X/Z,
# so a world-space leg length cannot be used as a spherical limit.
func _wake_stance_drop(rig: Skeleton3D,guide,t: float) -> float:
 if _height>=.99 or t<=.731:return 0.
 var inv:=rig.global_transform.affine_inverse()
 var up:=inv.basis*Vector3.UP
 var up_squared:=up.length_squared()
 if up_squared<.0001:return 0.
 var required:=0.
 for i in 2:
  var left:=i==0
  var suffix: String=".L" if left else ".R"
  var u:=_floor_step(i,t,true)
  var lift:=.059*_height*sin(PI*u)
  var support:=1.-_ease(.004,.033,lift)
  if support<=.0001:continue
  var floor_goal:=_floor_point(i).lerp(_wake_idle_feet[i],u)
  var thigh:=rig.get_bone_global_pose(guide.ids["Thigh"+suffix]).origin
  var knee:=rig.get_bone_global_pose(guide.ids["Shin"+suffix]).origin
  var ankle:=rig.get_bone_global_pose(guide.ids["Foot"+suffix]).origin
  var reach:=thigh.distance_to(knee)+knee.distance_to(ankle)-.004
  var offset:=inv*floor_goal-thigh
  var excess:=offset.length_squared()-reach*reach
  if reach<=.001 or excess<=0.:continue
  # Lowering the pelvis adds world-up to the target in rig space. Take
  # the nearest root of that reach equation instead of guessing a dip.
  var projection:=offset.dot(up)
  if projection>=0.:continue
  var discriminant:=projection*projection-up_squared*excess
  var drop:=(-projection-sqrt(maxf(0.,discriminant)))/up_squared
  required=maxf(required,drop*support)
 return minf(required,.105)*_ease(.731,.798,t)*(1.-_ease(.978,1.,t))

func _apply(stage,guide,rig: Skeleton3D,t: float,wake: bool) -> void:
 if (not wake and t<=.00001) or (wake and t>=.99999):return
 var short_return:=wake and _height<.99 and t>.731
 if short_return and _wake_idle_feet.is_empty():_capture_wake_idle(stage,rig,guide)
 var pivot: Node3D=stage.pivot
 var influence:=1.-_ease(.974,1.,t) if wake else _ease(.004,.107,t)
 var align:=1.-_ease(.811,.997,t) if wake else _ease(.06,.308,t)
 var sit:=1.-_ease(.746,.895,t) if wake else _ease(.217,.433,t)
 # Seated hip and chest transfer into the mattress in one arc. On waking
 # head and loaded forearm move first; knees and waist join before vertical.
 var shift:=1.-_ease(.151,.603,t) if wake else _ease(.534,.916,t)
 var down:=1.-_ease(.099,.68,t) if wake else _ease(.44,.957,t)
 var side:=1.-_ease(.178,.623,t) if wake else _ease(.521,.947,t)
 var shoulders:=1.-_ease(.037,.591,t) if wake else _ease(.435,.899,t)
 var nod:=1.-_ease(.013,.372,t) if wake else _ease(.597,.983,t)
 var forward:=_pulse(.602,.749,.791,.904,t) if wake else _pulse(.200,.328,.405,.508,t)
 var push:=_pulse(.700,.803,.855,.929,t) if wake else 0.
 var glance:=_pulse(.015,.118,.218,.441,t) if not wake else 0.
 var breath:=sin(elapsed*1.36) if phase=="bed" else 0.
 var start: Vector3=_stand_hips
 var seat:=Vector3(-2.890,EDGE_TOP+.101*_height,_seat_z)
 var rest:=Vector3(REST_X,PAD_TOP+.122*_height,_rest_z)
 var approach:=Vector3(-2.438,start.y,_seat_z+.034)
 var step_beat:=_pulse(.063,.141,.184,.307,t) if not wake else _pulse(.819,.879,.928,.995,t)
 var hip:=start.lerp(approach,align).lerp(seat,sit).lerp(rest,shift)
 hip.x+=.125*forward+.071*push-.035*step_beat
 hip.y-=.036*sin(PI*shift)+.021*forward+.023*step_beat
 hip.z+=.044*sin(PI*shift)+.026*step_beat
 var yaw:=lerp_angle(lerp_angle(_stand_yaw,AISLE_YAW,align),.041,shift)
 var pitch:=REST_PITCH*down+.278*forward
 var roll:=SIDE_ROLL*side-.12*sin(PI*shift)
 var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,roll)
 var gait_hips:=_point(rig,guide.ids.Hips)
 if short_return:
  hip.y=lerpf(hip.y,gait_hips.y,_ease(.771,.980,t))
 pivot.quaternion=basis.get_rotation_quaternion()
 pivot.global_position+=hip.lerp(gait_hips,1.-influence)-_point(rig,guide.ids.Hips)
 if short_return:
  var stance_drop:=_wake_stance_drop(rig,guide,t)
  pivot.global_position.y-=stance_drop
  hip.y-=stance_drop
 var shoulder_lead:=shoulders-down
 var head_lead:=nod-down
 var look_yaw:=angle_difference(yaw,atan2(REST_X-hip.x,PILLOW_Z-hip.z))
 look_yaw=clampf(look_yaw,-1.05,1.05)*glance
 guide.set_from_rest(rig,"Spine",Basis.from_euler(Vector3(-.36*shoulder_lead+.206*forward+.025*side,-.077*side+.25*look_yaw,.091*side)),influence)
 guide.set_from_rest(rig,"Chest",Basis.from_euler(Vector3(-.52*shoulder_lead+.307*forward+.018*side+.009*breath,-.20*side+.43*look_yaw,.139*side)),influence)
 guide.set_from_rest(rig,"Head",Basis.from_euler(Vector3(-.43*head_lead-.067*side-.07*forward-.10*glance,.079*side+.92*look_yaw,.15*side-.095*glance)),influence)
 var inv:=rig.global_transform.affine_inverse()
 var facing:=Basis(Vector3.UP,yaw)
 var left_post:=Vector3(-3.020,EDGE_TOP+.056,_seat_z-.169)
 var right_post:=Vector3(-2.944,EDGE_TOP+.064,_seat_z+.186)
 var forearm:=Vector3(-3.101,.766,-1.274)
 var wake_post:=Vector3(-3.085,.737,-.927)
 for i in 2:
  var left:=i==0
  var suffix: String=".L" if left else ".R"
  var sign_f:=1. if left else -1.
  var step_w:=_floor_step(i,t,wake)
  var floor_goal:=_floor_point(i)
  var return_ankle:=_wake_idle_feet[i] if short_return else _ankles[i]
  var ground_foot:=floor_goal.lerp(return_ankle,step_w) if wake else _ankles[i].lerp(floor_goal,step_w)
  ground_foot.y+=.059*_height*sin(PI*step_w)
  var foot:=ground_foot
  if (wake and t<.725) or (not wake and t>.444):foot=_flight(i,t,wake)
  var mattress_blend:=1.-_ease(.22,.662,t) if wake else _ease(.476,.837,t)
  var mattress_knee:=Vector3(.92,.10 if left else -.025,.24)
  var knee_world: Vector3=(facing*Vector3(sign_f*.07,0.,1.)).lerp(mattress_knee,mattress_blend)
  # Anticipate opening the lead knee while the heel still has support,
  # especially on tall rigs. Both poles stay clear of the straight-leg axis.
  var knee_arc:=_pulse(.288,.379,.583,.687,t) if wake else _pulse(.485,.565,.748,.841,t)
  if wake and not left:knee_arc=_pulse(.144,.319,.583,.687,t)
  var short_lift:=.42*(1.-smoothstep(.91,.99,_height)) if wake else 0.
  knee_world.y+=(.64+short_lift)*knee_arc
  knee_world.z+=((-.54 if left else .24) if wake else (-.63 if left else .32))*knee_arc
  # The trailing knee must stay outside the bed apron until the foot
  # bears no weight. When the lead foot lands on wake, keep that knee
  # in the aisle until the torso has followed it.
  if not left:
   var apron:=_pulse(.505,.549,.583,.656,t) if not wake else _pulse(.445,.531,.602,.682,t)
   knee_world+=Vector3(.32,.08,0.)*apron
  # Leave the lower leg on its own pillow-side plane while the lead leg
  # opens to the aisle. Turn the knee pole about the actual thigh/ankle line:
  # ankle, floor and quilt contacts stay exactly where the motion put them.
  if wake and left:
   var thigh_id: int=guide.ids["Thigh.L"]
   var leg_axis:=foot-_point(rig,thigh_id)
   if leg_axis.length_squared()>.0001:
    knee_world=knee_world.rotated(leg_axis.normalized(),deg_to_rad(60.)*_pulse(.245,.351,.444,.548,t))
  guide.bend(rig,"Thigh"+suffix,"Shin"+suffix,"Foot"+suffix,inv*foot,inv.basis*knee_world,influence)
  var start_q: Quaternion=Basis(Vector3.UP,_stand_yaw).get_rotation_quaternion()*_ankle_rot[i]
  if short_return:start_q=_wake_idle_rotation[i]
  var planted_q: Quaternion=Basis(Vector3.UP,AISLE_YAW).get_rotation_quaternion()*_ankle_rot[i]
  var floor_q:=planted_q.slerp(start_q,step_w) if wake else start_q.slerp(planted_q,step_w)
  var bed_q: Quaternion=_bed_foot_basis(i).get_rotation_quaternion()*_ankle_rot[i]
  var roll_sole:=1.-_ease(.371 if left else .208,.620 if left else .520,t) if wake else _ease(.487 if left else .552,.757 if left else .873,t)
  _set_world(rig,guide.ids["Foot"+suffix],floor_q.slerp(bed_q,roll_sole),influence)

  var lap:=hip+facing*Vector3(.119*sign_f,-.085,.216)
  var relaxed:=HAND_PILLOW if left else HAND_REST
  var hand: Vector3
  var rested: float
  if wake:
   if left:
    hand=relaxed.lerp(forearm,_ease(.048,.172,t)).lerp(wake_post,_ease(.158,.33,t)).lerp(lap,_ease(.694,.863,t))
   else:
    hand=relaxed.lerp(right_post,_ease(.132,.384,t)).lerp(lap,_ease(.63,.764,t))
   rested=1.-_ease(.061,.368,t)
  else:
   if left:
    hand=lap.lerp(left_post,_ease(.213,.361,t)).lerp(forearm,_ease(.656,.823,t)).lerp(relaxed,_ease(.812,.977,t))
   else:
    hand=lap.lerp(right_post,_ease(.393,.546,t)).lerp(relaxed,_ease(.706,.941,t))
   rested=_ease(.657,.975,t)
  var resting_elbow:=Vector3(-.42,-.95,.36) if left else Vector3(-.32,-.17,.92)
  var elbow_out: Vector3=(facing*Vector3(.78*sign_f,-.28,-.43)).lerp(resting_elbow,rested)
  var arm_release:=1.-_ease(.814,.970,t) if wake else 1.
  var hand_weight:=influence*arm_release
  guide.bend(rig,"UpperArm"+suffix,"LowerArm"+suffix,"Hand"+suffix,inv*hand,inv.basis*elbow_out,hand_weight)
  var planted_yaw:=1.26 if left else -1.02
  var press_mix:=_pulse(.192,.379,.663,.858,t) if not wake else _pulse(.091,.285,.658,.862,t)
  var wrist_out:=Basis(Vector3.UP,lerp_angle(yaw,planted_yaw,press_mix))*Basis(Vector3.RIGHT,-.58 if left else -.44)
  var pressing: Quaternion=wrist_out.get_rotation_quaternion()*_neutral_wrists[i]
  _set_world(rig,guide.ids["Hand"+suffix],pressing.slerp(_pillow_wrists[i],rested),hand_weight)
 # Blend into the existing lid closure at pillow contact. Stage restores
 # normal expressions automatically once the return steps have finished.
 var face=stage.expression
 var close:=1.-_ease(.052,.230,t) if wake else _ease(.824,.981,t)
 if face.material!=null and close>0.:
  face.material.set_shader_parameter("look",Vector4(face.gaze.x*(1.-close),face.gaze.y*(1.-close),maxf(face.closure,close*.98),face.weights.z*(1.-close)))
 stage.hair_motion.refresh_attachment(rig)
 stage.living.device.visible=false

func _set_world(rig: Skeleton3D,id: int,wanted: Quaternion,mix_amount: float) -> void:
 var parent:=rig.get_bone_parent(id)
 var rig_rotation:=rig.global_transform.basis.orthonormalized().get_rotation_quaternion()
 var parent_rotation:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
 var target:=parent_rotation.inverse()*rig_rotation.inverse()*wanted
 rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(target.normalized(),mix_amount))
