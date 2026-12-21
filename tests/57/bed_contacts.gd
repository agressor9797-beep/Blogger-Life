extends SceneTree
# Run in a disposable profile with Godot 4.5.1 and --fixed-fps 60:
# XDG_DATA_HOME="$(mktemp -d)" godot --headless --path project -s ../tests/57/bed_contacts.gd --fixed-fps 60
const SOLE_GEOMETRY := preload("res://sole_profiles.gd")
const BODY_PARTS := ["Head", "Foot.L", "Foot.R", "Shin.L", "Shin.R", "Hand.L", "Hand.R"]
var stage
var game
var roam
var failures: PackedStringArray = []
var previous: Dictionary = {}
var fastest := 0.0
var fastest_knee := 0.0
var fastest_hand := 0.0
var wake_knee_clearance := INF
var wake_knee_samples := 0
var aisle := Vector3.ZERO
var drift := 0.0
var seated_frames := 0
var waking_seat_frames := 0
var foot_samples: Dictionary = {}
var support_turn_degrees := 0.0
var support_turn_source := ""
var gesture_frame := 0
var lowest_sole := INF
var support_samples := 0
var transfer_tilt := [0.0, 0.0]
var seated_streak := 0
var waking_seat_streak := 0

func _initialize() -> void:
    run.call_deferred()

func settle(n := 5) -> void:
    for i in n: await process_frame

func expect(ok: bool, label: String) -> void:
    if not ok: failures.append(label)

func tap(target: Node, caption: String) -> bool:
    for item in target.find_children("*", "Button", true, false):
        var button: Button = item
        if not button.is_visible_in_tree() or button.disabled: continue
        if button.text != caption and button.tooltip_text != caption: continue
        var position := button.get_global_rect().get_center()
        for down in [true, false]:
            var touch := InputEventScreenTouch.new()
            touch.index = 0
            touch.position = position
            touch.pressed = down
            Input.parse_input_event(touch)
            await settle(2)
        return true
    return false

func point(label: String) -> Vector3:
    var rig: Skeleton3D = stage.rig
    return rig.to_global(rig.get_bone_global_pose(rig.find_bone(label)).origin)

func footprint(side: String, index: int) -> Array[Vector3]:
    var rig: Skeleton3D = stage.rig
    var foot := rig.find_bone("Foot" + side)
    var pose := rig.global_transform * rig.get_bone_global_pose(foot)
    var rest := rig.get_bone_global_rest(foot).basis.orthonormalized()
    var q := pose.basis * rest.inverse()
    var points: Array[Vector3] = []
    for v: Vector3 in SOLE_GEOMETRY.flat_points[SOLE_GEOMETRY.kind(stage.visible_footwear())][index]:
        points.append(pose.origin + q * v)
    return points

func observe_support(waking: bool) -> void:
    for side in [0, 1]:
        var foot := footprint(".L" if side == 0 else ".R", side)
        var lowest := INF
        var highest := -INF
        var front := Vector3.ZERO
        var rear := Vector3.ZERO
        var front_count := 0
        var rear_count := 0
        for i in foot.size():
            var p := foot[i]
            lowest = minf(lowest, p.y)
            highest = maxf(highest, p.y)
            if SOLE_GEOMETRY.flat_points[SOLE_GEOMETRY.kind(stage.visible_footwear())][side][i].z > .02:
                front += p
                front_count += 1
            else:
                rear += p
                rear_count += 1
        if front_count == 0 or rear_count == 0: continue
        rear /= float(rear_count)
        front /= float(front_count)
        var shoe_yaw := Vector2(front.x - rear.x, front.z - rear.z).angle()
        # With essentially all of the sole near the floor, rolling through a
        # planted tip is no longer an explanation for a whole-shoe swivel.
        lowest_sole = minf(lowest_sole, lowest)
        var flat := lowest > -.045 and lowest < .025 and highest - lowest < .065
        if flat: support_samples += 1
        var key := str(waking) + ":" + str(side)
        if flat and foot_samples.has(key):
            var start: Dictionary = foot_samples[key]
            var degrees := absf(rad_to_deg(angle_difference(start.yaw, shoe_yaw)))
            if degrees > support_turn_degrees:
                support_turn_degrees = degrees
                support_turn_source = key + ":" + str(gesture_frame)
        elif flat:
            foot_samples[key] = {"yaw": shoe_yaw}
        else:
            foot_samples.erase(key)

func sample(wake: bool) -> void:
    gesture_frame += 1
    observe_support(wake)
    var world: Vector3 = roam.body.position
    drift = maxf(drift, Vector2(world.x - aisle.x, world.z - aisle.z).length())
    for bone in BODY_PARTS:
        var p := point(bone)
        if previous.has(bone):
            var last: Vector3 = previous[bone]
            if bone.begins_with("Shin"): fastest_knee = maxf(fastest_knee, p.distance_to(last))
            elif bone.begins_with("Hand"): fastest_hand = maxf(fastest_hand, p.distance_to(last))
            else: fastest = maxf(fastest, p.distance_to(last))
        previous[bone] = p
    # Observe the contact itself, independent of the choreography's timeline.
    var hip := point("Hips")
    if hip.x < -2.985 and hip.x > -3.245:
        var chest_axis := (point("Chest") - hip).normalized()
        var idx := 1 if wake else 0
        transfer_tilt[idx] = maxf(transfer_tilt[idx], acos(clampf(chest_axis.y, -1.0, 1.0)))
    var l := point("Foot.L")
    var r := point("Foot.R")
    if wake and l.y > .65 and r.x > -2.85:
        # The inside leg is still on/over the mattress while the outside
        # foot has moved to the aisle; the left knee must clear the thigh.
        var thigh := point("Thigh.R")
        var lower := point("Shin.R")
        var knee := point("Shin.L")
        wake_knee_clearance = minf(wake_knee_clearance,
            knee.distance_to(Geometry3D.get_closest_point_to_segment(knee, thigh, lower)))
        wake_knee_samples += 1
    var grounded := maxf(l.y, r.y) < .17 and minf(l.x, r.x) - hip.x > .20
    var sitting := grounded and hip.y > .66 and hip.y < .79 and hip.x < -2.72
    if wake:
        waking_seat_streak = waking_seat_streak + 1 if sitting else 0
        waking_seat_frames = maxi(waking_seat_frames, waking_seat_streak)
    else:
        seated_streak = seated_streak + 1 if sitting else 0
        seated_frames = maxi(seated_frames, seated_streak)

func knee_flex(side: String) -> float:
    var hip := point("Thigh" + side)
    var knee := point("Shin" + side)
    var ankle := point("Foot" + side)
    return PI - (hip - knee).angle_to(ankle - knee)

func check_side_rest() -> void:
    var head := point("Head")
    var shoulders := point("UpperArm.L") - point("UpperArm.R")
    var thighs := point("Thigh.L") - point("Thigh.R")
    var knee_l := point("Shin.L")
    var knee_r := point("Shin.R")
    var l_flex := knee_flex(".L")
    var r_flex := knee_flex(".R")
    var near_hand := minf(point("Hand.L").distance_to(head), point("Hand.R").distance_to(head))
    expect(absf(shoulders.y) > shoulders.length() * .49, "shoulders rest on a visible side angle, not flat on the back")
    expect(absf(thighs.y) > thighs.length() * .43, "pelvis rolls with the shoulders")
    expect(shoulders.y * thighs.y > 0., "pelvis and shoulders roll to the same side")
    expect(knee_l.distance_to(knee_r) > .095 and absf(knee_l.z - knee_r.z) > .045,
        "knees are staggered along the mattress")
    expect(maxf(l_flex, r_flex) > .55 and minf(l_flex, r_flex) > .21, "relaxed bent knees")
    expect(near_hand < .42, "a relaxed hand rests by the pillow")
    print("BED_SIDE57 roll=%.3f/%.3f knees=%.3f/%.3f hand=%.3f" % [
        shoulders.y / shoulders.length(), thighs.y / thighs.length(), l_flex, r_flex, near_hand])

func check_sleep_appearance() -> void:
    var look: Variant = stage.expression.material.get_shader_parameter("look")
    expect(look is Vector4 and look.z > .95, "eyelids close for the held sleep pose")
    var hair = stage.hair_motion
    var rig: Skeleton3D = stage.rig
    var head := rig.get_bone_global_pose(hair.head_index) * (hair.head_bind as Transform3D)
    var chest := rig.get_bone_global_pose(hair.chest_index) * (hair.chest_bind as Transform3D)
    var hair_head: Variant = hair.material.get_shader_parameter("head_in_chest")
    var hair_chest: Variant = hair.material.get_shader_parameter("chest_pose")
    expect(hair_head is Transform3D and hair_head.is_equal_approx(chest.affine_inverse() * head)
        and hair_chest is Transform3D and hair_chest.is_equal_approx(chest),
        "hair shader is attached to the bed-posed head and chest")

func run() -> void:
    if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
        printerr("BED_CONTACTS57: supply a fresh XDG_DATA_HOME; do not run on a player save.")
        quit(2)
        return
    root.size = Vector2i(1280,720)
    Input.emulate_mouse_from_touch = true
    stage = load("res://studio.tscn").instantiate()
    root.add_child(stage)
    await settle()
    game = stage.career_game
    game.audio_session.title.play_requested.emit()
    await settle()
    game.confirm_creation()
    await settle()
    game.start_dialog.get_ok_button().pressed.emit()
    await settle(10)
    roam = game.roam
    # Position fixture only: all subsequent input uses ordinary viewport touch.
    roam.body.position = roam.career_actions.SITES["bed"][0] + Vector3.UP * .015
    roam.body.velocity = Vector3.ZERO
    for i in 12: await physics_frame
    aisle = roam.body.position
    game.life.real_seconds_per_game_hour = 1.0e8
    expect(game.nearby == "bed", "real proximity exposes bed")
    expect(await tap(roam.hud, "Кровать"), "tap apartment HUD bed action")
    expect(await tap(game.overlay, "2 ч · Спать"), "tap apartment sleep duration")
    for i in 420:
        await physics_frame
        sample(false)
        if game.bed_phase == "sleep": break
    expect(game.bed_phase == "sleep", "entry stabilizes before sleep")
    expect(seated_frames >= 5, "entry holds a two-feet grounded seat")
    var head := point("Head")
    expect(head.z > -1.73 and head.z < -1.44 and head.y >= .8 and head.y < .95, "head contacts pillow, not headboard")
    check_side_rest()
    check_sleep_appearance()
    expect(game.life.activity().get("kind", "") == "sleep", "ordinary sleep activity stays active")
    if game.life.activity().get("kind", "") == "sleep":
        game.life.advance_minutes(int(game.life.activity().end) - int(game.life.s.minute), "sleep")
    for i in 420:
        await physics_frame
        sample(true)
        if game.bed_phase.is_empty(): break
    expect(game.bed_phase.is_empty(), "wake returns locomotion")
    expect(waking_seat_frames >= 5, "wake holds a two-feet grounded seat")
    expect(fastest < .055, "head/foot speed under 5.5 cm per 60 Hz frame")
    expect(fastest_knee < .075, "no abrupt knee flip between 60 Hz samples")
    expect(fastest_hand < .073, "no abrupt hand snap returning to regular movement")
    expect(wake_knee_samples >= 5 and wake_knee_clearance > .087, "waking knee clears the opposite thigh during transfer")
    expect(drift < .10, "physical capsule stays in aisle")
    expect(support_samples >= 50, "observed actual measured sole contact")
    expect(support_turn_degrees < 49., "no prolonged flat-foot turn in place")
    expect(lowest_sole > -.031, "shoe sole never sinks visibly below the floor")
    expect(transfer_tilt[0] > deg_to_rad(38.) and transfer_tilt[1] > deg_to_rad(36.),
        "chest and pelvis move together through transfer instead of upright sliding")
    print("BED_SUPPORT turn=", support_turn_degrees, " key=", support_turn_source, " support_frames=", support_samples, " lowest_sole=", lowest_sole, " overlap_degrees=", rad_to_deg(transfer_tilt[0]), "/", rad_to_deg(transfer_tilt[1]))
    print("BED_CONTACTS57 ", failures, " max_step=", fastest, " max_knee_step=", fastest_knee, " max_hand_step=", fastest_hand, " wake_knee_clearance=", wake_knee_clearance, " capsule_drift=", drift, " seat_frames=", seated_frames, "/", waking_seat_frames)
    game.audio_session.director.shutdown()
    stage.queue_free()
    stage = null; game = null; roam = null
    await settle(15)
    quit(0 if failures.is_empty() else 1)
