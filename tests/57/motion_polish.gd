extends SceneTree
## Public furniture interaction and transition regression test, Godot 4.5.1.
## Use --fixed-fps 60 and an empty disposable XDG_DATA_HOME.

var stage
var game
var roam
var failures: PackedStringArray = []
var count := 0

func _initialize() -> void:
    run.call_deferred()

func frames(n := 5) -> void:
    for i in n: await process_frame

func check(passed: bool, label: String) -> bool:
    count += 1
    if not passed: failures.append(label)
    return passed

func button(base: Node, labels: Array) -> Button:
    for item in base.find_children("*", "Button", true, false):
        var control := item as Button
        if control and control.is_visible_in_tree() and not control.disabled:
            if control.text in labels or control.tooltip_text in labels or str(control.name) in labels:
                return control
    return null

func tap(control: Control) -> bool:
    if not is_instance_valid(control) or not control.is_visible_in_tree(): return false
    var p := control.get_global_rect().get_center()
    if not root.get_visible_rect().has_point(p): return false
    for down in [true, false]:
        var event := InputEventScreenTouch.new()
        event.index = 0
        event.position = p
        event.pressed = down
        event.window_id = root.get_window_id()
        Input.parse_input_event(event)
        Input.flush_buffered_events()
        await frames(3)
    await frames(6)
    return true

func key(code: Key, down: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.window_id = root.get_window_id()
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func fixture(id: String) -> void:
    # Only the initial world placement is a fixture. Interactions use the live HUD.
    roam.body.position = roam.career_actions.SITES[id][0] + Vector3.UP * .015
    roam.body.velocity = Vector3.ZERO
    await frames(20)

func await_walkable() -> bool:
    for i in 150:
        if not roam.hud.modal_input and not roam.career_actions.posing(): return true
        await frames(1)
    return false

func desk() -> void:
    await fixture("desk")
    var aisle: Vector3 = roam.body.position
    if not check(game.nearby == "desk" and await tap(roam.hud.action_button), "physical PC opened with touch"): return
    if not check(game.pc.visible and roam.hud.modal_input, "PC modal is immediate"): return
    check(game.pc._frame.modulate.a < .25 and game.pc._backdrop.modulate.a < .05, "first beat leaves the character visible behind the PC")
    await frames(104)
    check(game.pc._frame.modulate.a > .98 and game.pc._backdrop.modulate.a > .98 and game.last_pose == "desk", "PC becomes fully opaque at its station")
    key(KEY_W, true)
    await frames(22)
    key(KEY_W, false)
    check(roam.body.position.distance_to(aisle) < .045, "walking remains locked while PC is open")
    check(await tap(button(game.pc, ["CloseStudio", "Закрыть ПК"])), "PC touch close still works")
    check(not game.pc.visible and await await_walkable(), "closing PC restores controls")
    check(roam.body.position.distance_to(aisle) < .045, "desk transition leaves the collision body in the aisle")
    check(await tap(roam.hud.action_button) and game.pc.visible, "PC can reopen")
    key(KEY_ESCAPE, true)
    key(KEY_ESCAPE, false)
    await frames(10)
    check(not game.pc.visible and await await_walkable(), "quick back during reveal clears its pose, modal and tween")

func wardrobe() -> void:
    await fixture("closet")
    var aisle: Vector3 = roam.body.position
    var wear: Dictionary = game.life.s.wardrobe.wear.duplicate(true)
    if not check(game.nearby == "closet" and await tap(roam.hud.action_button), "physical wardrobe opened with touch"): return
    if not check(game.closet.visible and roam.hud.modal_input, "wardrobe is modal"): return
    await frames(90)
    check(await tap(button(game.closet, ["Отмена"])), "wardrobe cancel remains available")
    check(not game.closet.visible and await await_walkable(), "wardrobe cancel restores controls")
    check(roam.body.position.distance_to(aisle) < .045, "wardrobe action does not move the collision body")
    check(game.life.s.wardrobe.wear == wear, "wardrobe cancel leaves the saved outfit untouched")
    # Seed only the existing towel flag: a separate hygiene suite exercises the shower.
    game.life.s.towel_mode = true
    game.apply_towel_mode()
    check(await tap(roam.hud.action_button) and game.closet.visible, "wardrobe reopens with the towel")
    check(await tap(button(game.closet, ["Отмена"])), "can cancel even before undressing")
    check(game.towel_mode() and await await_walkable(), "cancelled clothes change preserves towel and releases controls")
    check(await tap(roam.hud.action_button) and game.closet.visible, "wardrobe accepts another real touch")
    check(await tap(button(game.closet, ["RestorePreviousOutfit", "Надеть прежний комплект"])), "restore outfit action remains available")
    check(not game.towel_mode() and not game.closet.visible and await await_walkable(), "restore exits the towel and returns control")
    var fresh = preload("res://career/life.gd").new()
    check(fresh.load_game() and not fresh.s.towel_mode and fresh.s.wardrobe.wear == game.life.s.wardrobe.wear, "restored outfit was saved normally")
    key(KEY_W, true)
    await frames(21)
    key(KEY_W, false)
    check(roam.body.position.distance_to(aisle) > .05, "normal walking actually resumes after the wardrobe")

func finish() -> void:
    print("MOTION_POLISH_RESULT ", count, " checks, failures=", failures)
    if is_instance_valid(game): game.audio_session.director.shutdown()
    if is_instance_valid(stage): stage.queue_free()
    stage = null
    game = null
    roam = null
    await frames(15)
    quit(0 if failures.is_empty() else 1)

func run() -> void:
    if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
        printerr("MOTION_POLISH: supply an empty XDG_DATA_HOME, never a player save.")
        quit(2)
        return
    root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
    root.size = Vector2i(1280,720)
    Input.use_accumulated_input = false
    Input.emulate_mouse_from_touch = true
    stage = load("res://studio.tscn").instantiate()
    root.add_child(stage)
    await frames()
    game = stage.career_game
    game.audio_session.title.play_requested.emit()
    await frames()
    game.confirm_creation()
    await frames()
    game.start_dialog.get_ok_button().pressed.emit()
    await frames(14)
    roam = game.roam
    if not check(is_instance_valid(roam), "started a disposable career in the real apartment"):
        await finish()
        return
    game.life.real_seconds_per_game_hour = 1.0e8
    await desk()
    await wardrobe()
    await finish()
