extends RefCounted
## Contact-led bed action. Entry and waking have separate timing; all targets
## below are world contacts on the existing bed, not a tilted root at the toes.
const PHASES := ["bed_enter","bed","bed_exit"]
const ENTER_SECONDS := 3.95
const EXIT_SECONDS := 3.8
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

func reset() -> void:
 phase="";elapsed=0.;done=false;progress=0.

func _point(rig: Skeleton3D,id: int) -> Vector3:
 return rig.to_global(rig.get_bone_global_pose(id).origin)

func _capture(roam,guide,rig: Skeleton3D) -> void:
 _stand_yaw=roam.facing
 _stand_hips=_point(rig,guide.ids.Hips)
 _seat_z=clampf(_stand_hips.z-.068,-.75,-.38)
 _height=clampf(roam.stage.pivot.scale.y,.74,1.30)
 var head_reach:=_point(rig,guide.ids.Head).distance_to(_stand_hips)
 _rest_z=clampf(PILLOW_Z+head_reach*.982,-1.075,-.73)
 _ankles.clear();_ankle_rot.clear();_leg_reach.clear();_floor_ankle.clear();_bed_ankle.clear()
 _pillow_wrists.clear();_neutral_wrists.clear()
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

func _apply(stage,guide,rig: Skeleton3D,t: float,wake: bool) -> void:
 if (not wake and t<=.00001) or (wake and t>=.99999):return
 var pivot: Node3D=stage.pivot
 var influence:=1.-_ease(.882,1.,t) if wake else _ease(0.,.132,t)
 var align:=1.-_ease(.862,1.,t) if wake else _ease(.018,.285,t)
 var sit:=1.-_ease(.742,.895,t) if wake else _ease(.218,.442,t)
 var scoot:=1.-_ease(.272,.626,t) if wake else _ease(.523,.789,t)
 var down:=1.-_ease(.095,.492,t) if wake else _ease(.567,.977,t)
 var side:=1.-_ease(.141,.49,t) if wake else _ease(.593,.961,t)
 var chest_down:=1.-_ease(.078,.445,t) if wake else _ease(.558,.896,t)
 var head_down:=1.-_ease(.026,.287,t) if wake else _ease(.715,.982,t)
 var bias:=_pulse(.67,.756,.779,.893,t) if wake else _pulse(.215,.32,.384,.509,t)
 var side_weight:=sin(PI*scoot)
 var wake_reach:=_pulse(.119,.229,.39,.538,t) if wake else 0.
 var quiet:=sin(elapsed*1.36) if phase=="bed" else 0.
 var start: Vector3=_stand_hips
 var approach:=Vector3(AISLE_X,start.y,_seat_z+.021)
 var seat:=Vector3(SEAT_X,EDGE_TOP+.093*_height,_seat_z)
 var rest:=Vector3(REST_X,PAD_TOP+.136*_height,_rest_z)
 var hip:=start.lerp(approach,align).lerp(seat,sit).lerp(rest,scoot)
 # Lean over the feet before touching/leaving the edge; during lateral shift
 # the seated hip stays low rather than rising as an unweighted block.
 hip.x+=.12*bias
 hip.y-=.016*side_weight+.033*bias
 hip.z+=.078*side_weight
 var yaw:=lerp_angle(lerp_angle(_stand_yaw,AISLE_YAW,align),.041,scoot)
 var pitch:=REST_PITCH*down+.209*bias
 var roll:=SIDE_ROLL*side-.17*side_weight
 var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,roll)
 var gait_hips:=_point(rig,guide.ids.Hips)
 pivot.quaternion=basis.get_rotation_quaternion()
 pivot.global_position+=hip.lerp(gait_hips,1.-influence)-_point(rig,guide.ids.Hips)
 # Upper body follows intentionally late during entry; the face and shoulder
 # leave the pillow first on wake. Small relative offsets keep a soft S line.
 var upper_curve:=chest_down-down
 var head_curve:=head_down-down
 guide.set_from_rest(rig,"Spine",Basis.from_euler(Vector3(-.25*upper_curve+.225*bias+.025*side,-.077*side,.087*side)),influence)
 guide.set_from_rest(rig,"Chest",Basis.from_euler(Vector3(-.38*upper_curve+.29*bias+.018*side+.009*quiet,-.20*side+.16*wake_reach,.132*side)),influence)
 guide.set_from_rest(rig,"Head",Basis.from_euler(Vector3(-.45*head_curve-.067*side-.044*bias,.079*side+.17*wake_reach,.147*side)),influence)
 var inv:=rig.global_transform.affine_inverse()
 var facing:=Basis(Vector3.UP,yaw)
 var floor_basis:=Basis(Vector3.UP,lerp_angle(_stand_yaw,AISLE_YAW,align))
 var post:=Vector3(-2.971,EDGE_TOP+.057,_seat_z-.201)
 var forearm:=Vector3(-3.083,.785,-1.282)
 var near_push:=Vector3(-3.03,.754,-.974)
 for i in 2:
  var left:=i==0
  var suffix: String=".L" if left else ".R"
  var sign_f:=1. if left else -1.
  var step_w:=_ease(.918,.997,t) if left else _ease(.865,.964,t)
  if not wake:step_w=_ease(.038,.164,t) if left else _ease(.142,.279,t)
  var floor_goal:=Vector3(AISLE_X-.043,_floor_ankle[i],_seat_z-sign_f*.099+.025*sign_f)
  var ground_foot:=floor_goal.lerp(_ankles[i],step_w) if wake else _ankles[i].lerp(floor_goal,step_w)
  ground_foot.y+=.057*_height*sin(PI*step_w)
  var bed_foot:=Vector3(-3.289 if left else -3.096,_bed_ankle[i],_rest_z+_leg_reach[i]*(.915 if left else .797))
  var tuck: float
  var swing: float
  var land: float
  if wake:
   # Farther (top) leg leads toward the aisle while the bottom heel still
   # bears weight. Both finish before the real seated preparation for stance.
   tuck=_ease(.39,.515,t) if left else _ease(.285,.405,t)
   swing=_ease(.435,.621,t) if left else _ease(.337,.546,t)
   land=_ease(.527,.682,t) if left else _ease(.473,.644,t)
  else:
   tuck=_ease(.594,.736,t) if left else _ease(.515,.648,t)
   swing=_ease(.653,.838,t) if left else _ease(.563,.767,t)
   land=_ease(.799,.943,t) if left else _ease(.723,.884,t)
  var foot:=bed_foot.lerp(ground_foot,swing) if wake else ground_foot.lerp(bed_foot,swing)
  var clearance:=bed_foot.y+.115*_height
  if wake:foot.y=lerpf(lerpf(bed_foot.y,clearance,tuck),ground_foot.y,land)
  else:foot.y=lerpf(lerpf(ground_foot.y,clearance,tuck),bed_foot.y,land)
  var knee_world: Vector3=facing*Vector3(sign_f*.05,0.,1.)
  var mattress_knee:=Vector3(.92,.10 if left else -.025,.24)
  knee_world=knee_world.lerp(mattress_knee,(1.-land) if wake else tuck)
  # During the lateral swing the ankle passes nearly along the ordinary
  # outward hint. Lift the knee plane through that interval so it cannot
  # switch sides when projected onto the femur-to-ankle axis.
  var knee_arc:=_pulse(.35,.465,.625,.698,t) if wake else _pulse(.469,.585,.719,.84,t)
  # Shorter legs sweep a steeper angle without moving the quilt or aisle.
  var short_leg_lift:=.42*(1.-smoothstep(.91,.99,_height)) if wake else 0.
  knee_world.y+=(.87+short_leg_lift)*knee_arc
  guide.bend(rig,"Thigh"+suffix,"Shin"+suffix,"Foot"+suffix,inv*foot,inv.basis*knee_world,influence)
  var flat_q: Quaternion=floor_basis.get_rotation_quaternion()*_ankle_rot[i]
  var bed_q: Quaternion=_bed_foot_basis(i).get_rotation_quaternion()*_ankle_rot[i]
  _set_world(rig,guide.ids["Foot"+suffix],flat_q.slerp(bed_q,1.-land if wake else tuck),influence)

  var lap:=hip+facing*Vector3(.125*sign_f,-.09,.22)
  var hand: Vector3
  var rested: float
  if wake:
   if left:
    hand=HAND_PILLOW.lerp(forearm,_ease(.075,.249,t)).lerp(post,_ease(.25,.49,t)).lerp(lap,_ease(.731,.865,t))
   else:
    hand=HAND_REST.lerp(near_push,_ease(.13,.272,t)).lerp(lap,_ease(.456,.649,t))
   rested=1.-_ease(.09,.405,t)
  else:
   if left:
    hand=lap.lerp(post,_ease(.265,.438,t)).lerp(forearm,_ease(.657,.815,t)).lerp(HAND_PILLOW,_ease(.809,.978,t))
   else:
    hand=lap.lerp(HAND_REST,_ease(.604,.937,t))
   rested=_ease(.657,.975,t)
  var resting_elbow:=Vector3(-.42,-.95,.36) if left else Vector3(-.32,-.17,.92)
  var elbow_out: Vector3=(facing*Vector3(.78*sign_f,-.28,-.43)).lerp(resting_elbow,rested)
  guide.bend(rig,"UpperArm"+suffix,"LowerArm"+suffix,"Hand"+suffix,inv*hand,inv.basis*elbow_out,influence)
  var wrist_out:=Basis(Vector3.UP,lerp_angle(yaw,1.18,.4))*Basis(Vector3.RIGHT,-.77 if left else -.48)
  var pressing: Quaternion=wrist_out.get_rotation_quaternion()*_neutral_wrists[i]
  _set_world(rig,guide.ids["Hand"+suffix],pressing.slerp(_pillow_wrists[i],rested),influence)
 # The outfit, material, and expression objects are unchanged. Only the
 # already-used blink parameter closes the eyes at pillow contact.
 var face=stage.expression
 var close:=1.-_ease(.038,.197,t) if wake else _ease(.835,.989,t)
 if face.material!=null and close>0.:
  face.material.set_shader_parameter("look",Vector4(face.gaze.x*(1.-close),face.gaze.y*(1.-close),maxf(face.closure,close*.98),face.weights.z*(1.-close)))
 # Keep the scalp attached to the final articulated rig, not the preceding
 # locomotion sample. Interior guide simulation remains a single update.
 stage.hair_motion.refresh_attachment(rig)
 stage.living.device.visible=false

func _set_world(rig: Skeleton3D,id: int,wanted: Quaternion,mix_amount: float) -> void:
 var parent:=rig.get_bone_parent(id)
 var rig_rotation:=rig.global_transform.basis.orthonormalized().get_rotation_quaternion()
 var parent_rotation:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
 var target:=parent_rotation.inverse()*rig_rotation.inverse()*wanted
 rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id).slerp(target.normalized(),mix_amount))
