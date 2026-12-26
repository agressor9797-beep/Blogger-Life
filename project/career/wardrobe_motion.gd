extends RefCounted
## One brief look and reach at the armoire, then an open fitting stance.
## The collision capsule, gait, camera, garment and save stay untouched.
const PHASES := ["closet", "closet_exit"]
const SETTLE_SECONDS := .92
const EXIT_SECONDS := .38
const CABINET_SAFE_X := -3.72

var phase := ""
var done := false
var _age := 0.
var _exit_age := 0.
var _turn := 0.
var _near := 0.
var _front := 0.
var _arm := ".L"

func reset() -> void:
 phase="";done=false;_age=0.;_exit_age=0.

func _ease(a: float,b: float,t: float) -> float:
 return smoothstep(a,b,t)

func _start(roam,guide,rig: Skeleton3D) -> void:
 var shelf: Vector3=guide.SITES["closet"][1]
 var chest: Vector3=rig.get_bone_global_pose(guide.ids.Chest).origin
 var direction:=rig.to_local(shelf)-chest
 # Use whichever hand is already on the cabinet side. For the case where
 # One approaches facing away, reduce to a small check rather than pull an
 # arm behind the back or rotate planted shoes in place.
 _arm=".L" if direction.x>=0. else ".R"
 var ground:=Vector2(direction.x,direction.z)
 var distance: float=Vector2(roam.body.position.x-shelf.x,roam.body.position.z-shelf.z).length()
 _near=1.-_ease(.39,.91,distance)
 _front=_ease(-.42,.72,ground.normalized().y)
 _turn=clampf(atan2(ground.x,ground.y),-.90,.90)
 _age=0.

func step(roam,guide,next_phase: String,dt: float) -> void:
 var stage=roam.stage
 var rig: Skeleton3D=stage.rig
 if not guide.ids.has("Chest") or not guide.ids.has("Hand.L") or not guide.ids.has("Hand.R"):
  phase=next_phase;done=true;return
 if next_phase!=phase:
  if next_phase=="closet":
   _start(roam,guide,rig)
  elif phase.is_empty():
   # It can be dismissed before any physics sample, with nothing to unwind.
   phase=next_phase;done=true;return
  phase=next_phase;done=false;_exit_age=0.
 if phase=="closet":
  _age=minf(SETTLE_SECONDS,_age+dt)
  done=_age>=SETTLE_SECONDS
  _apply(stage,guide,rig,1.)
 else:
  _exit_age=minf(EXIT_SECONDS,_exit_age+dt)
  done=_exit_age>=EXIT_SECONDS
  if not done:_apply(stage,guide,rig,1.-_ease(0.,EXIT_SECONDS,_exit_age))

func _apply(stage,guide,rig: Skeleton3D,release: float) -> void:
 var settle:=_ease(0.,.26,_age)*release
 if settle<=.00001:return
 var look:=_ease(.045,.23,_age)*(1.-.72*_ease(.53,.87,_age))
 var reach:=_ease(.135,.39,_age)*(1.-_ease(.53,.86,_age))*release
 var lean:=_ease(.11,.33,_age)*(1.-_ease(.58,.88,_age))
 var side:=1. if _arm==".L" else -1.
 # Only the body above the waist settles; stationary legs and their world
 # basis remain the exact locomotion sample under the normal controller.
 guide.set_from_rest(rig,"Spine",Basis.from_euler(Vector3(.027+.043*lean,_turn*(.045+.08*look),-.022*side*lean)),settle)
 guide.set_from_rest(rig,"Chest",Basis.from_euler(Vector3(.037*lean,_turn*(.085+.16*look),-.05*side*lean)),settle)
 guide.set_from_rest(rig,"Head",Basis.from_euler(Vector3(.041*look,_turn*(.15+.42*look),.035*side*look)),settle)
 if reach>.00001:
  var upper: String="UpperArm"+_arm
  var lower: String="LowerArm"+_arm
  var hand: String="Hand"+_arm
  var shoulder: Vector3=rig.get_bone_global_pose(guide.ids[upper]).origin
  var elbow: Vector3=rig.get_bone_global_pose(guide.ids[lower]).origin
  var wrist: Vector3=rig.get_bone_global_pose(guide.ids[hand]).origin
  var length:=shoulder.distance_to(elbow)+elbow.distance_to(wrist)
  var amplitude:=_near*(.46+.54*_front)
  # The hand stays outside the chest and never penetrates the armoire face;
  # use actual limb lengths, so garments/body sliders do not over-stretch.
  var offset:=Vector3(side*(.21+.14*amplitude),-.56+.18*amplitude,.20+.26*amplitude)*length
  offset=offset.limit_length(.79*length)
  var world:=rig.to_global(shoulder+offset)
  world.x=maxf(world.x,CABINET_SAFE_X)
  var target:=rig.to_local(world)
  target=shoulder+(target-shoulder).limit_length(.81*length)
  guide.bend(rig,upper,lower,hand,target,Vector3(side*.83,-.69,-.21),reach)
  guide.set_from_rest(rig,hand,Basis.from_euler(Vector3(-.14,-side*.24,-side*.19)),reach*.65)
 stage.hair_motion.refresh_attachment(rig)
 stage.living.device.visible=false
