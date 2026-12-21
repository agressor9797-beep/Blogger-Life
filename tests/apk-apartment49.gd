extends SceneTree
# Integration smoke for Android-exported Godot content using the real button,
# indexed viewport touches and a fresh user:// sandbox. Not a phone test.
var failures: Array[String] = []
var screens: Array[String] = []
var stage
var original_appearance: Dictionary
func _initialize():
    call_deferred("run")
func check(test: bool, message: String):
    if not test: failures.append(message)
    print("ok • " if test else "FAIL • ", message)
    return test
func ticks(count: int):
    for i in count:
        await physics_frame
func push_touch(position: Vector2, down: bool, index: int):
    var event := InputEventScreenTouch.new()
    event.window_id = root.get_window_id()
    event.index = index
    event.position = root.get_final_transform() * position
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()
func drag_touch(position: Vector2, relative: Vector2, index: int):
    var event := InputEventScreenDrag.new()
    event.window_id = root.get_window_id()
    event.index = index
    event.position = root.get_final_transform() * position
    event.relative = root.get_final_transform().basis_xform(relative)
    event.screen_relative = event.relative
    Input.parse_input_event(event)
    Input.flush_buffered_events()
func tap(position: Vector2):
    push_touch(position, true, 0)
    await ticks(2)
    push_touch(position, false, 0)
    await ticks(8)
func apartment_buttons() -> Array[Button]:
    var buttons: Array[Button] = []
    for item in stage.panel.root.find_children("*","Button",true,false):
        var button := item as Button
        if button.is_visible_in_tree() and button.text.strip_edges() == "Квартира": buttons.append(button)
    return buttons
func finish():
    if failures.is_empty():
        print("APK49 RESULT PASS ", str(root.size))
    else:
        print("APK49 RESULT FAIL ", JSON.stringify(failures))
    quit(0 if failures.is_empty() else 1)
func run():
    root.size = Vector2i(1600,720) if OS.get_cmdline_user_args().has("wide") else Vector2i(1280,720)
    check(ProjectSettings.get_setting("application/config/version") == "0.9.15-optimization-test", "effective version #49")
    check(ProjectSettings.get_setting("application/config/name") == "Blogger Life Atelier · Оптимизация 49", "separate desktop profile from #48")
    var entry = load(ProjectSettings.get_setting("application/run/main_scene"))
    if not check(entry is PackedScene, "packaged studio scene can load"):
        finish()
        return
    stage = entry.instantiate()
    root.add_child(stage)
    await ticks(8)
    if not check(stage.get("state") is Dictionary and is_instance_valid(stage.get("panel")), "editor initialized from packaged resources"):
        finish()
        return
    original_appearance = stage.state.duplicate(true)
    var old_mocap_script: Script = stage.mocap.get_script()
    # Camera transforms interpolate every frame; preserve what the player
    # actually set (orbit, zoom, aim and camera projection), not the tween.
    var old_camera_settings := [stage.angle,stage.spin,stage.target,stage.aim,stage.camera.fov,stage.camera.projection]
    var old_saves := [FileAccess.get_file_as_string("user://one-look.json"), FileAccess.get_file_as_string("user://atelier-looks-v1.json")]
    if not check(int(apartment_buttons().size()) == 1, "one visible «Квартира» entry"):
        finish()
        return
    var names: Array[String] = []
    for item in stage.panel.root.find_children("*","Button",true,false):
        var button := item as Button
        if button.is_visible_in_tree(): names.append(button.text)
    check(not names.has("Прогулка"), "no duplicate old «Прогулка» entry")
    check(not ("apartment" in stage.panel), "no old top-down apartment controller on editor")
    check(not FileAccess.file_exists("res://apartment.gd"), "old top-down GDScript not present")
    await tap(apartment_buttons()[0].get_global_rect().get_center())
    var roam = stage.get("roam")
    if not check(is_instance_valid(roam) and roam.cam.current, "touch opens the playable apartment"):
        finish()
        return
    check(roam.cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "entry uses perspective third-person camera")
    check(is_instance_valid(roam.room) and not stage.panel.root.visible, "room instantiated and editor hidden")
    check(roam.body is CharacterBody3D, "avatar has user-controlled physics body")
    check(stage.mocap.get_script() != old_mocap_script, "entry selects the apartment test solver")
    var start: Vector3 = roam.body.global_position
    var center: Vector2 = roam.hud.stick_center()
    var to: Vector2 = center + Vector2.UP * float(roam.hud.touch_radius)
    push_touch(center, true, 3)
    await ticks(1)
    drag_touch(to, to - center, 3)
    await ticks(24)
    var left: Vector2 = roam.hud.size * Vector2(.73, .41)
    var yaw0: float = roam.yaw
    push_touch(left, true, 7)
    await ticks(1)
    drag_touch(left + Vector2(30,0), Vector2(30,0), 7)
    await ticks(12)
    check(roam.hud.move_id == 3 and roam.hud.view_id == 7, "movement and camera coexist as two indexed inputs")
    check(roam.body.global_position.distance_to(start) > .09, "stick input moves One in new apartment")
    var approved_clip := OS.get_environment("APK49_EXPECT_CLIP")
    var clip_source := ""
    if roam.walk.get("tracks") is Dictionary:
        var bank: Dictionary = roam.walk.get("tracks")
        var selected := str(roam.walk.get("take"))
        clip_source = str(bank.get(selected, {}).get("source", ""))
        check(bool(stage.mocap.get("initialized")) and not bank.is_empty() and not clip_source.is_empty(), "selected capture is active in the apartment")
        print("Bank/default/active: ", bank.size(), "/", selected, "/", roam.walk.get("active_clip"))
    else:
        var legacy_capture = stage.mocap.get("ordinary_source")
        clip_source = "" if legacy_capture == null else str(legacy_capture)
        check(bool(stage.mocap.get("did_load")) and not clip_source.is_empty(), "bundled ordinary walking capture initialized")
    if not approved_clip.is_empty():
        check(clip_source.contains(approved_clip), "default uses the approved bundled capture")
    print("Capture: ", clip_source)
    check(absf(angle_difference(yaw0,roam.yaw)) > .03, "second finger rotates perspective")
    push_touch(left + Vector2(30,0), false, 7)
    push_touch(to, false, 3)
    await ticks(70)
    check(roam.hud.move_id < 0 and roam.hud.view_id < 0 and roam.hud.stick.length() < .001, "release clears input")
    var light_button = roam.hud.get("light_button")
    if check(is_instance_valid(light_button) and light_button.is_visible_in_tree(), "day/evening control visible"):
        var evening_before := bool(roam.evening)
        var ambient_before: Color = roam.cam.environment.ambient_light_color
        await tap(light_button.get_global_rect().get_center())
        await ticks(26)
        check(bool(roam.evening) != evening_before and roam.cam.environment.ambient_light_color != ambient_before, "day/evening touch changes room lighting")
        await tap(light_button.get_global_rect().get_center())
        await ticks(26)
        check(bool(roam.evening) == evening_before, "day/evening reversible")
    var graphics_button = roam.hud.get("graphics_button")
    if check(is_instance_valid(graphics_button) and graphics_button.is_visible_in_tree(), "the apartment offers the real «Графика» button"):
        await tap(graphics_button.get_global_rect().get_center())
        var gfx = stage.get("graphics")
        if check(is_instance_valid(gfx) and gfx.is_menu_open() and is_instance_valid(gfx.panel), "a touch opens the graphics menu"):
            var panel = gfx.panel
            check(panel.preset_buttons.size() == 4 and panel.value_buttons.size() == 7, "four presets and seven adjustable render options")
            await tap(panel.preset_buttons[0].get_global_rect().get_center())
            check(gfx.profile_index == 0 and Engine.max_fps == 30 and absf(root.scaling_3d_scale - .70) < .001, "low graphics changes actual 3D resolution and 30 FPS cap")
            await tap(panel.preset_buttons[2].get_global_rect().get_center())
            check(gfx.profile_index == 2 and Engine.max_fps == 60 and absf(root.scaling_3d_scale - 1.) < .001, "high graphics changes actual 3D resolution and 60 FPS cap")
            await tap(panel.value_buttons["fps"].get_global_rect().get_center())
            check(gfx.profile_index == -1 and Engine.max_fps == 30 and absf(root.scaling_3d_scale - 1.) < .001, "independent cap can be changed without changing 3D resolution")
            for key in ["scale", "shadows", "textures", "lighting", "aa", "detail"]:
                var before: Variant = gfx.values[key]
                await tap(panel.value_buttons[key].get_global_rect().get_center())
                check(gfx.values[key] != before, "touch independently changes render option: " + key)
            check(absf(root.scaling_3d_scale - float(gfx.values.scale)) < .001 and root.msaa_3d == int(gfx.values.aa), "applied renderer matches the chosen scale and antialiasing")
            check(roam.room.get("_lighting") == gfx.values.lighting and root.mesh_lod_threshold > 0., "applied apartment lighting and mesh detail are valid")
            var values := ConfigFile.new()
            check(values.load("user://atelier-graphics.cfg") == OK and values.get_value("graphics", "fps", 0) == 30, "graphics settings saved in separate local config")
            await tap(panel.close_button.get_global_rect().get_center())
            check(not gfx.is_menu_open() and roam.hud.is_visible_in_tree(), "touch dismisses settings and restores interactive apartment HUD")
    var room_labels: Array[String] = []
    for child in roam.hud.find_children("*", "Button", true, false):
        var b := child as Button
        room_labels.append(b.text.to_lower())
    check(not room_labels.has("бег") and not ("sprint_button" in roam.hud), "no sprint button, including hidden button instances")
    check(not ("sprint" in roam) and not roam.has_method("change_sprint"), "no playable sprint state or toggle")
    for old in ["run01", "run02", "run_start", "run_stop", "run_to_walk"]:
        check(not ResourceLoader.exists("res://data/mocap48/%s.json" % old), "no bundled running motion: " + old)
    var start_shift: Vector3 = roam.body.global_position
    push_touch(center, true, 3)
    await ticks(1)
    drag_touch(to, to - center, 3)
    var shift := InputEventKey.new()
    shift.physical_keycode = KEY_SHIFT
    shift.keycode = KEY_SHIFT
    shift.pressed = true
    Input.parse_input_event(shift)
    Input.flush_buffered_events()
    var fastest := 0.0
    var entered_run := false
    for i in 60:
        await physics_frame
        var v: Vector3 = roam.body.velocity
        fastest = maxf(fastest, Vector2(v.x,v.z).length())
        entered_run = entered_run or str(roam.walk.get("active_clip")).to_lower().contains("run") or str(roam.walk.get("state_key")).to_lower().contains("run")
    check(not entered_run and fastest < 1.42, "Shift and full stick do not engage running")
    check(roam.body.global_position.distance_to(start_shift) > .05, "movement still works with Shift held")
    var released := shift.duplicate() as InputEventKey
    released.pressed = false
    Input.parse_input_event(released)
    Input.flush_buffered_events()
    push_touch(to, false, 3)
    await ticks(70)
    if not check(roam.hud.exit_button != null and roam.hud.exit_button.is_visible_in_tree(), "real exit control visible"):
        finish()
        return
    await tap(roam.hud.exit_button.get_global_rect().get_center())
    if not check(not is_instance_valid(stage.get("roam")) and stage.panel.root.visible and stage.camera.current, "exit restores the editor and no old apartment"):
        finish()
        return
    check(stage.state == original_appearance, "walk does not modify avatar appearance")
    check(stage.mocap.get_script() == old_mocap_script, "return restores the original editor motion solver")
    check([stage.angle,stage.spin,stage.target,stage.aim,stage.camera.fov,stage.camera.projection] == old_camera_settings, "editor camera settings survived the apartment visit")
    check(FileAccess.get_file_as_string("user://one-look.json") == old_saves[0] and FileAccess.get_file_as_string("user://atelier-looks-v1.json") == old_saves[1], "the apartment did not rewrite profile or named-look files")
    await tap(apartment_buttons()[0].get_global_rect().get_center())
    var next = stage.get("roam")
    if check(is_instance_valid(next), "repeat entry creates an independent new session"):
        check(next.cam.projection == Camera3D.PROJECTION_PERSPECTIVE and next.cam.current, "repeat entry remains third-person")
        await tap(next.hud.exit_button.get_global_rect().get_center())
        check(not is_instance_valid(stage.get("roam")), "repeat exit cleans up room")
    var config_before := ConfigFile.new()
    if config_before.load("user://atelier-graphics.cfg") == OK:
        var expected := int(config_before.get_value("graphics", "fps", 0))
        stage.queue_free()
        await ticks(2)
        stage = entry.instantiate()
        root.add_child(stage)
        await ticks(8)
        var fresh_gfx = stage.get("graphics")
        check(is_instance_valid(fresh_gfx) and fresh_gfx.profile_index == -1 and Engine.max_fps == expected, "fresh studio scene reloads the custom graphics config")
        check(stage.state == original_appearance, "fresh game launch retains original avatar settings")
    finish()
