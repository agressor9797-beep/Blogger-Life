extends SceneTree
## ZIP/PCK-integrity test; headless does not prove a rendered GPU backend.
var cases: Array[String] = []
var failed: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	cases.append(label)
	if not ok:
		failed.append(label)
	print("ok ",label) if ok else print("FAIL ",label)
	return ok

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func tap(button: Button) -> void:
	for down in [true,false]:
		var ev := InputEventScreenTouch.new()
		ev.window_id = root.get_window_id()
		ev.index = 0
		ev.position = root.get_final_transform() * button.get_global_rect().get_center()
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await frames(3)

func finish() -> void:
	print("APK55 ",cases.size()," checked, ",failed.size()," failed: ",failed)
	quit(0 if failed.is_empty() else 1)

func run() -> void:
	root.size = Vector2i(1280,720)
	var expected := OS.get_environment("APK55_EXPECT_VARIANT")
	var method := "gl_compatibility" if expected == "gles" else "mobile"
	check(ProjectSettings.get_setting("application/config/version") == "0.9.21-sunset-test", "packaged version №55")
	check(ProjectSettings.get_setting("atelier/diagnostics50/export_variant") == expected, "packaged renderer variant")
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == method and ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile") == method, "matching requested renderer on desktop/mobile")
	var bridge = load("res://diagnostics50_android.gd")
	if check(bridge is Script, "stock Android report/PSS bridge loads from APK"):
		check(bridge.sdk_level() == 0 and bridge.process_memory() == null and bridge.device_metrics().android_thermal_status == null, "non-Android JVM data remains explicitly unavailable")
		check(bridge.save_report("test.json","{}") == "", "desktop cannot be passed off as Android export")
		check(not bridge.request_report_file("test.json","{}",func(_v):pass) and not bridge.share_report("test.json","{}",func(_v):pass), "desktop doesn't claim Android chooser")
		check(bridge._safe_name("../a.json") == "" and bridge._safe_name("Atelier-Diagnostic54-20261221.json") != "", "report filename traversal rejected")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		print("APK55 ACTIVE ",JSON.stringify({"requested":method,"active":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"reported_version":RenderingServer.get_video_adapter_api_version(),"adapter":RenderingServer.get_video_adapter_name(),"fallback":RenderingServer.get_current_rendering_method()!=method,"platform":OS.get_name()}))
	else:
		print("APK55 headless; no actual GPU adapter claim")
	var main = load(ProjectSettings.get_setting("application/run/main_scene"))
	if not check(main is PackedScene, "packaged normal startup scene present"):
		finish()
		return
	var stage = main.instantiate()
	root.add_child(stage)
	await frames(10)
	var entry: Button = null
	for candidate in stage.panel.root.find_children("*","Button",true,false):
		if candidate.is_visible_in_tree() and candidate.text == "Квартира":
			entry = candidate
			break
	if not check(entry != null, "real entry «Квартира» is visible"):
		finish()
		return
	var prior: Dictionary = stage.state.duplicate(true)
	await tap(entry)
	await frames(6)
	var roam = stage.get("roam")
	if not check(is_instance_valid(roam) and roam.cam.current, "ordinary touch opens real third-person apartment"):
		finish()
		return
	check(int(roam.get("period54"))==1, "new gameplay opens at sunset")
	check(roam.room._kitchen_instance55.mesh==roam.room._kitchen_sunset55,"sunset uses the refined real kitchen surface")
	check(roam.room._kitchen_sunset55.get_surface_count()==1,"updated kitchen keeps one surface")
	var time_button: Button = roam.hud.find_child("TimeOfDay",true,false)
	if check(is_instance_valid(time_button), "sunset/day/evening switch is visible"):
		await tap(time_button)
		check(int(roam.get("period54"))==2, "previous evening available")
		await tap(time_button)
		check(int(roam.get("period54"))==0, "daytime available")
		await frames(60)
		check(roam.room._kitchen_instance55.mesh==roam.room._kitchen_original55,"original kitchen is restored outside sunset")
		await tap(time_button)
		check(int(roam.get("period54"))==1, "switch returns to sunset")
	var control_button: Button = roam.hud.find_child("TouchControls",true,false)
	if check(is_instance_valid(control_button) and control_button.is_visible_in_tree(), "real touch controls entry is visible"):
		await tap(control_button)
		check(roam.hud.controls_open(), "one tap opens joystick settings")
		var close_touch: Button = roam.hud.find_child("TouchDone",true,false)
		if check(is_instance_valid(close_touch), "joystick settings has a done button"):
			await tap(close_touch)
		check(not roam.hud.controls_open(), "settings returns to the apartment")
	var button: Button = roam.hud.get("diagnostics_button")
	check(is_instance_valid(button) and not button.is_visible_in_tree() and not is_instance_valid(roam.diagnostics), "diagnostics completely off by default")
	stage.graphics.set_option("diagnostics_enabled", true)
	await frames(3)
	if not check(button != null and button.is_visible_in_tree(), "actual diagnostic launch button"):
		finish()
		return
	await tap(button)
	await frames(6)
	var diag = roam.get("diagnostics")
	if check(is_instance_valid(diag) and diag.is_open(), "actual touch opens diagnosis panel"):
		check(stage.state == prior and not diag.active(), "opening diagnostics alone doesn't modify avatar or start profiling")
		var before := bool(diag.optimized_room_lighting())
		check(diag.can_switch_room_lighting(), "both lighting paths are packed")
		var compare: Button = diag.panel.find_child("DiagnosticsLightingAB",true,false)
		check(is_instance_valid(compare) and not compare.disabled, "A/B button is active")
		diag.toggle_room_lighting()
		check(diag.optimized_room_lighting()!=before, "switch to other room renderer")
		diag.toggle_room_lighting()
		check(diag.optimized_room_lighting()==before, "return to original lighting")
		var scales_button: Button = diag.panel.find_child("DiagnosticsScaleOverhead",true,false)
		check(is_instance_valid(scales_button) and not scales_button.disabled, "clean scale and overhead suite button is active")
		var timing_button: Button = diag.panel.find_child("DiagnosticsPssAB",true,false)
		check(is_instance_valid(timing_button) and not timing_button.disabled, "PSS A/B button is active")
		diag.close()
	await frames(7)
	check(not diag.is_open(), "diagnostic panel closes and does not change saves")
	stage.graphics.set_option("diagnostics_enabled", false)
	await frames(3)
	check(not is_instance_valid(roam.diagnostics) and not button.visible, "off switch removes diagnostic runtime and HUD")
	check(stage.graphics.OPTIONS.scale.has(0.60) and stage.graphics.OPTIONS.scale.has(0.55) and stage.graphics.OPTIONS.scale.has(0.50), "60/55/50 render scales packed")
	stage.queue_free()
	await frames(2)
	finish()
