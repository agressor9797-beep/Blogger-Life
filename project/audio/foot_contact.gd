extends RefCounted
## Foot-contact Foley, after the final pose/IK. Never moves a bone or the actor.
## No timer-based footsteps: individual feet must first swing, then touch ground.
const Soles = preload("res://sole_profiles.gd")
const CONTACT_M := 0.0035
const LIFT_M := 0.020
const SHUFFLE_LIFT_M := 0.0105
const MIN_MOTION_MPS := 0.035

var roam
var audio
var stance_armed := [false, false]
var _last_y := Vector2(INF, INF)
var _shoe := -1
var _rug: MeshInstance3D
var _feet := PackedInt32Array([-1, -1])
var _inverse_rest := [Basis.IDENTITY,Basis.IDENTITY]
var last_side := -1
var _since71:=1.
var _speed71:=0.
var _interval71:=1./60.
var _landing71:=Vector2.ZERO

func bind(apartment, director) -> void:
    roam = apartment
    audio = director
    if is_instance_valid(roam.room):
        _rug = roam.room.get_node_or_null("AtelierOriginalFurniture/Rug") as MeshInstance3D
    var rig: Skeleton3D = roam.stage.rig
    for side in 2:
        var bone := rig.find_bone("Foot.L" if side == 0 else "Foot.R")
        _feet[side] = bone
        if bone >= 0:
            _inverse_rest[side] = rig.get_bone_global_rest(bone).basis.orthonormalized().inverse()
    reset()

func reset() -> void:
    stance_armed[0] = false
    stance_armed[1] = false
    _last_y = Vector2(INF,INF)
    last_side = -1
    _landing71=Vector2.ZERO

func surface_at(world_point: Vector3) -> String:
    # _rug may swap its actual mesh between daytime and sunset. Test footprint
    # in that mesh's coordinates, not the capsule centre or the nearest fixture.
    if is_instance_valid(_rug):
        var p := _rug.to_local(world_point)
        var a := _rug.get_aabb()
        if p.x >= a.position.x and p.x <= a.end.x and p.z >= a.position.z and p.z <= a.end.z:
            return "carpet"
    var p: Vector3 = roam.room.to_local(world_point)
    # Exact visible ceramic rectangle from thirdperson_room._build_floor().
    if p.x >= roam.room.bathroom_door.x and p.x <= roam.room.EAST and p.z >= .80 and p.z <= roam.room.SOUTH:
        return "tile"
    return "wood"

func _fallback_point(side: int, shoe: int) -> Vector3:
    # Legacy capture / diagnostic IK-off path: inspect the posed outsole in the
    # same metric and bind conventions as the solver, never invent a cadence.
    var stage = roam.stage
    var b: Transform3D = stage.rig.get_bone_global_pose(_feet[side])
    var turn := Basis(Vector3.UP,stage.spin)
    var scale_y: float = stage.pivot.scale.y
    var ankle: Vector3 = stage.pivot.position + turn * Vector3(b.origin.x, b.origin.y * scale_y, b.origin.z)
    var orient: Basis = turn * b.basis.orthonormalized() * _inverse_rest[side]
    var lowest := Vector3(0,INF,0)
    for vertex: Vector3 in Soles.flat_points[Soles.kind(shoe)][side]:
        var v := orient * vertex
        if v.y < lowest.y:
            lowest = v
    return ankle + Vector3(lowest.x, lowest.y * scale_y, lowest.z)

func step(actual_velocity: Vector3, _dt: float, suppressed: bool) -> void:
    _since71=minf(1.,_since71+maxf(.0,_dt))
    if suppressed or not is_instance_valid(roam) or audio == null or actual_velocity.length_squared() < MIN_MOTION_MPS * MIN_MOTION_MPS:
        reset()
        return
    var stage = roam.stage
    _speed71=actual_velocity.length()
    _interval71=maxf(.001,_dt)
    var shoe: int = stage.visible_footwear()
    if shoe != _shoe:
        _shoe = shoe
        reset()
    var modern: bool = not roam.legacy_gait and roam.walk == roam.motion
    if modern and (roam.walk.state_key in ["idle","pivot"] or not roam.walk.data_pose):
        reset()
        return
    var solver = stage.mocap
    var has_contact: bool = modern and roam.walk.ik_enabled and not stage.diagnostic_no_ik50 and solver.initialized and solver.previous_plan == roam.walk.plan_serial
    for side in 2:
        if _feet[side] < 0:
            continue
        var position: Vector3 = solver.planted_point[side] if has_contact else _fallback_point(side,shoe)
        # All walkable apartment floor finishes in #56 share world height zero.
        var confidence: float = roam.walk.contacts[side] if modern else -1.
        observe(side,position,confidence,shoe)

func observe(side: int, p: Vector3, confidence: float, shoe: int) -> void:
    var y := p.y
    var prev := _last_y[side]
    _last_y[side] = y
    if is_finite(prev):
        _landing71[side]=maxf((prev-y)/_interval71,_landing71[side]*exp(-_interval71*16.))
    if y >= LIFT_M or (confidence >= 0. and confidence < .28 and y >= SHUFFLE_LIFT_M):
        stance_armed[side] = true
    if not stance_armed[side] or y > CONTACT_M or y > prev + .001:
        return
    # Never wait for retargeted confidence to rise here: in #56 slow clips a
    # descending outsole already makes geometric contact up to 22 ticks before
    # the source performer's recorded stance weight rises. Geometry owns impact.
    stance_armed[side] = false
    last_side = side
    var style:="bare" if shoe==0 else "shoe"
    if audio.has_method("footfall71"):
        audio.footfall71(surface_at(p),style,p,_speed71,_landing71[side],_since71)
        _since71=0.
    else:
        audio.footstep(surface_at(p),style,p)
    _landing71[side]=0.
