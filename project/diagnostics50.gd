extends Node
## Off by default. Report no private IDs and no network/telemetry upload.
const STATS := preload("res://performance_stats50.gd")
const MODES := preload("res://diagnostic_modes50.gd")
const PLATFORM := preload("res://diagnostics50_android.gd")
const PANEL := preload("res://diagnostics50_panel.gd")
const SCHEMA := 2
const BUILD := 93  # Windows Forward+
const BUILD_REVISION := "93-FORWARD"
const SCALE_POLICY := preload("res://adaptive_scale521.gd")
const LEGACY_SCALES := [1.0, .85, .75, .65, .50]
const SCALES := [1.0, .85, .75, .65, .60, .55, .50]
const PROFILES := ["frame_clock","panel_only","counters_only","full"]
const CASE_IDS := ["full", "empty", "apartment-only", "one-only", "no-hair", "no-foot-ik", "no-active-morphs", "no-shadows", "no-aux-lights", "no-transparent"]
const CASE_LABELS := MODES.NAMES
const ROUTE := "apartment-corridor-v1"
const ROOT := "user://diagnostics63"
const WINDOW_FRAMES := 240
const SAMPLE_FRAME_LIMIT := 180000  # Whole session; keeps lossless compact JSON below mobile upload limit.
const SECOND := 1000000
signal updated

var roam
var modes
var panel
var state := "idle"
var report: Dictionary = {}
var report_path := ""
var last_error := ""
var latest: Dictionary = {}
var recent: PackedInt32Array = []
var live_summary: Dictionary = {}
var current_fps: Variant = null
var display_state := ""
var labels_changed := false
var _viewport: Viewport
var _watching := false
var _last_draw := 0
var _last_ui := 0
var _last_metrics := 0
var _capture_profile := "full"
var _draw_panel := true
var _collect_counters := true
var _render_timer := false
var _display_snapshot: Dictionary = {}
var _pss_recording_enabled := false
var _recent_last := 0
var _captured := 0
var _captured_total := 0
var _session_plan: Array[Dictionary] = []
var _cursor := 0
var _prep_started := 0
var _warmup_until := 0
var _record_started := 0
var _record_until := 0
var _active_case: Dictionary = {}
var _intervals: PackedInt32Array = []
var _samples: Array[Dictionary] = []
var _scale_trace: Array[Dictionary] = []
var _previous_tier := -1
var _snapshot: Dictionary = {}
var _options: Dictionary = {}
var _memory: Variant = null
var _pre_draw_count := -1
var _route_ticks := 0
var _route_distance := 0.0
var _route_last_pos := Vector3.ZERO
var _waypoints: Dictionary = {}
var _testing_headless := false
var _quit := false
var _now := 0

func _ready() -> void:
	name = "AtelierDiagnostics50"
	_viewport = get_viewport()
	set_process(false)
	var layer := CanvasLayer.new()
	layer.layer = 26
	add_child(layer)
	panel = PANEL.new()
	panel.runner = self
	layer.add_child(panel)
	updated.connect(panel.refresh)
	_viewport.size_changed.connect(_viewport_changed)

func active() -> bool:
	return state == "warmup" or state == "recording"

func is_open() -> bool:
	return is_instance_valid(panel) and panel.visible

func modal() -> bool:
	return active() or is_open() and not panel.live_view

func open() -> void:
	if _quit or is_open(): return
	roam.hud.clear_input()
	roam.hud.hide()
	# PSS is opt-in. Opening the panel must not block gameplay on getMemoryInfo().
	_memory = null
	panel.open_menu()
	_watch(true)
	updated.emit()

func close() -> void:
	if active(): cancel("manual_close")
	if is_instance_valid(panel): panel.hide()
	_watch(false)
	if not _quit and is_instance_valid(roam) and not roam.leaving:
		roam.hud.clear_input()
		roam.hud.modal_input = false
		roam.hud.show()

func exit_live_to_menu() -> void:
	if not is_open(): return
	roam.hud.clear_input()
	roam.hud.hide()
	panel.open_menu()
	updated.emit()

func show_live() -> void:
	if active(): return
	panel.open_live()
	roam.hud.clear_input()
	roam.hud.modal_input = false
	roam.hud.show()
	_watch(true)

func stop_for_exit() -> void:
	_quit = true
	if active(): cancel("apartment_exit")
	_watch(false)

func interrupt(reason: String) -> void:
	if active(): cancel(reason)
	_last_draw = 0
	_recent_last = 0
	recent.clear()

func _viewport_changed() -> void:
	if active(): cancel("viewport_resized")

func _set_render_timer(on: bool) -> void:
	if _render_timer == on: return
	_render_timer = on
	if is_instance_valid(_viewport) and DisplayServer.get_name() != "headless":
		RenderingServer.viewport_set_measure_render_time(_viewport.get_viewport_rid(),on)

func _watch(on: bool) -> void:
	if _watching == on: return
	_watching = on
	set_process(on)
	if on:
		_last_draw = 0
		_recent_last = 0
		_last_metrics = 0
		_last_ui = 0
		_pre_draw_count = -1
		recent.clear()
		latest = {}
		live_summary = STATS.summarize(recent)
		if DisplayServer.get_name() != "headless":
			_set_render_timer(_collect_counters)
			RenderingServer.frame_post_draw.connect(_on_frame)
	else:
		_set_render_timer(false)
		if RenderingServer.frame_post_draw.is_connected(_on_frame):
			RenderingServer.frame_post_draw.disconnect(_on_frame)

func _exit_tree() -> void:
	_watch(false)

func can_switch_room_lighting() -> bool:
	return is_instance_valid(roam) and is_instance_valid(roam.room) and roam.room.has_method("set_optimized_lighting51") and roam.room.has_method("is_optimized_lighting51")

func optimized_room_lighting() -> bool:
	return can_switch_room_lighting() and bool(roam.room.is_optimized_lighting51())

func toggle_room_lighting() -> void:
	if active() or not can_switch_room_lighting(): return
	roam.room.set_optimized_lighting51(not optimized_room_lighting())
	_live_reset()
	updated.emit()

func _light87_target() -> Node:
	if not is_instance_valid(roam):return null
	for target in [roam,roam.room]:
		if is_instance_valid(target) and target.has_method("set_optimized_lighting87") and target.has_method("is_optimized_lighting87"):
			return target
	return null

func can_switch_light87() -> bool:
	return RenderingServer.get_current_rendering_method()=="gl_compatibility" and is_instance_valid(_light87_target())

func optimized_light87() -> bool:
	var target:=_light87_target()
	return is_instance_valid(target) and bool(target.call("is_optimized_lighting87"))

func _set_light87(enabled:bool) -> void:
	var target:=_light87_target()
	if is_instance_valid(target):target.call("set_optimized_lighting87",enabled)

func benchmark_light87() -> void:
	if not can_switch_light87():return
	# Two reference and two optimized legs, at native 100%, same route/mode and
	# capped 30 FPS. ABBA order reduces warm-up/thermal drift. No panel or PSS.
	var compare:Array=[]
	for enabled in [false,true,true,false]:
		compare.append({"mode":0,"scale":1.0,"clean_scale":"native","capture_profile":"frame_clock","sample_pss":false,"optimized_light87":enabled})
	start(compare,{"quick":true,"light87_comparison":true})

func start(plan: Array, options: Dictionary = {}) -> bool:
	if _quit or active() or not is_instance_valid(roam) or not roam.is_inside_tree() or roam.suspended or plan.is_empty() or plan.size() > 25: return false
	_testing_headless = bool(options.get("qa_headless", false)) and OS.is_debug_build() and "--diagnostics-test" in OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" and not _testing_headless:
		last_error = "Нужно окно с работающим 3D-рендером."
		updated.emit()
		return false
	var cleaned: Array[Dictionary] = []
	for item in plan:
		if not item is Dictionary: return false
		var mode := int(item.get("mode", -1))
		var make_scale := float(item.get("scale", -1.0))
		var keep_scale := is_equal_approx(make_scale,-1.0)
		if mode < 0 or mode >= CASE_IDS.size() or (not keep_scale and (make_scale < .499 or make_scale > 1.101)): return false
		var this_scale := keep_scale
		for allowed in SCALES:
			if is_equal_approx(make_scale,float(allowed)): this_scale = true
		if not this_scale: return false
		var row := {"mode":mode,"scale":make_scale}
		if item.has("clean_scale"):
			if not _valid_clean_seed(str(item.clean_scale), make_scale, _room_has_ultra()) or mode!=0 or bool(options.get("pss_comparison",false)):return false
			if bool(options.get("uncapped",false)) or str(item.get("capture_profile",""))!="frame_clock" or bool(item.get("sample_pss",false)):return false
			row["clean_scale"]=str(item.clean_scale)
		if item.has("optimized_light87"):
			if not can_switch_light87() or typeof(item.optimized_light87)!=TYPE_BOOL or mode!=0 or not is_equal_approx(make_scale,1.0):return false
			if str(item.get("clean_scale",""))!="native":return false
			row["optimized_light87"]=item.optimized_light87
		if item.has("optimized_room_lighting"):
			if not can_switch_room_lighting() or typeof(item.optimized_room_lighting) != TYPE_BOOL: return false
			row["optimized_room_lighting"] = item.optimized_room_lighting
		if item.has("sample_pss"):
			if typeof(item.sample_pss) != TYPE_BOOL: return false
			row["sample_pss"] = item.sample_pss
		if item.has("capture_profile"):
			if not str(item.capture_profile) in PROFILES: return false
			row["capture_profile"] = str(item.capture_profile)
		if bool(row.get("sample_pss",false)) and not str(row.get("capture_profile","full")) in ["full","counters_only"]: return false
		cleaned.append(row)
	_options = {"uncapped":bool(options.get("uncapped", false)),
		"duration_s":12.0 if bool(options.get("quick", false)) else 60.0,
		"warmup_s":3.0 if bool(options.get("quick", false)) and not bool(options.get("lighting_comparison", false)) and not bool(options.get("scale_overhead_comparison", false)) and not bool(options.get("light87_comparison",false)) else 5.0,
		"lighting_comparison":bool(options.get("lighting_comparison",false)),
		"light87_comparison":bool(options.get("light87_comparison",false)),
		"pss_comparison":bool(options.get("pss_comparison",false)),
		"scale_overhead_comparison":bool(options.get("scale_overhead_comparison",false))}
	if _testing_headless:
		_options.duration_s = clampf(float(options.get("qa_duration_s", .4)), .2, 60.0)
		_options.warmup_s = clampf(float(options.get("qa_warmup_s", .3)), .1, 5.0)
	_session_plan = cleaned
	_cursor = 0
	_captured_total = 0
	last_error = ""
	report_path = ""
	_display_snapshot = PLATFORM.display_snapshot() # never queried during warmup or recording
	report = {"schema":"atelier.diagnostics", "schema_version":SCHEMA,
		"build":{"build_number":BUILD, "revision":BUILD_REVISION, "version":ProjectSettings.get_setting("application/config/version"), "engine":Engine.get_version_info().string, "debug_build":OS.is_debug_build(), "export_variant":ProjectSettings.get_setting("atelier/diagnostics50/export_variant", "desktop"), "application_id":PLATFORM.package_id(), "android_package_expected":ProjectSettings.get_setting("atelier/android/package_id",null), "application_id_source":"Android Context.getPackageName; null off Android/unavailable"},
		"created_utc":Time.get_datetime_string_from_system(true) + "Z",
		"clock":{"source":"RenderingServer.frame_post_draw", "monotonic":"Time.get_ticks_usec", "presentation_verified":false, "slices_boundary":"complete_intervals_only"},
		"status":"running", "cancel_reason":null, "case_count_requested":cleaned.size(), "case_plan":cleaned,
		"test_options":_options.duplicate(), "device":_device(), "cases":[],
		"definitions":{"average_fps":"count / total_interval_seconds", "one_percent_low_fps":"1 / mean(slowest ceil(1% * N) intervals in seconds)",
		"p99_frame_ms":"nearest rank, separate from 1% low", "cpu_render_ms":"viewport render CPU only; not scripts/physics/whole process", "gpu_render_ms":"viewport render GPU timestamp if the renderer reports it; not present duration", "ram_pss_kib":"Android app process proportional set size (KiB)", "visible_primitives":"engine 3D visible-pass primitive submissions, not unique or pixels-visible triangles", "view_dimensions":"active Viewport texture; 3D bilinear target from Godot 4.5.1 internal size formula", "capture_overhead":"frame_clock: rendered interval timestamps and route only; panel_only: includes 4 Hz rolling HUD; counters_only: includes GPU timing and 1 Hz render counters; full: both. No PSS during warmup or ordinary recording. Frame-post-draw is an engine event, not Android display presentation.",
		"display_dimensions":"render_window_px is DisplayServer.window_get_size(); ui_viewport_px is the window surface in canvas_items/expand, canvas_*_units are logical UI layout units. viewport_texture_reported_px is the legacy stretch-affected getter. Derived 3D dimensions use the window surface times the 3D scale. display_mode_px is Android Display.Mode, typically in natural orientation; android_window_bounds_px is WindowMetrics (API 30+), not a claim about panel-native resolution.",
		"pss_measurement":"Synchronous Android PSS transaction at frame_post_draw; time units microseconds. The full transaction includes Godot/Java wrapper and the MemoryInfo calls, while get_memory_info_us is the duration of Debug.getMemoryInfo itself. Null means not attempted or unavailable.",
		"next_interval_index":"Zero-based index into frame_intervals_us for the interval starting at the sampling callback (PSS-on AND off controls). Null when not captured before case end."}}
	_snapshot = {"scale":_viewport.scaling_3d_scale,"mode":_viewport.scaling_3d_mode,
		"fps_cap":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),"keep_screen_on":DisplayServer.screen_is_kept_on(),"room_lighting51":optimized_room_lighting(),"light87_state":optimized_light87(),"play":roam.begin_diagnostic_session()}
	if is_instance_valid(roam.graphics_menu) and roam.graphics_menu.has_method("set_adaptive_suspended"): roam.graphics_menu.set_adaptive_suspended(true)
	# Keep the normal game HUD visible identically across the scale comparison,
	# but lock the GUI buttons so touches do not change the route or scene.
	_snapshot["hud_mouse_behavior"] = int(roam.hud.mouse_behavior_recursive)
	roam.hud.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	roam.hud.modal_input = true
	DisplayServer.screen_set_keep_on(true)
	modes = MODES.new()
	roam.diagnostic_modes = modes
	if _options.uncapped:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	roam.hud.clear_input()
	roam.hud.hide()
	_watch(true)
	_begin_case()
	return active()

func _room_has_ultra() -> bool:
	return is_instance_valid(roam) and is_instance_valid(roam.graphics_menu) and roam.graphics_menu.has_ultra_quality()

static func _governor_seed(adaptive:bool,ultra:bool)->float:
	# Use the deterministic fresh-apartment seed, not a thermally accumulated
	# tier at the arbitrary moment the tester opened this menu.
	return .85 if adaptive and ultra else .50

static func _valid_clean_seed(policy:String,scale:float,ultra:bool)->bool:
	if policy=="native": return is_equal_approx(scale,1.0)
	if policy not in ["fixed","adaptive"]: return false
	# Continue accepting legacy explicit 50% runs for cross-build analysis.
	return is_equal_approx(scale,.50) or is_equal_approx(scale,_governor_seed(policy=="adaptive",ultra))

static func _clean_protocol(adaptive:bool,ultra:bool,initial_scale:float)->Dictionary:
	var tiers:Array=(SCALE_POLICY.ULTRA_TIERS if ultra else SCALE_POLICY.TIERS) if adaptive else [initial_scale]
	return {"game_hud":false,"diagnostic_hud":false,"render_counters":false,"pss":false,
		"cap":30,"adaptive_policy":("gameplay_ultra732" if ultra else "gameplay_521") if adaptive else null,
		"initial_scale":initial_scale,"allowed_scales":tiers.duplicate(),"scale_trace_time_origin":"warmup_start"}

func benchmark_governor(adaptive: bool) -> void:
	# Two independent matched 60-second routes, selectable in either order. The
	# diagnostic overlay, ordinary HUD, render counters and synchronous PSS are all off.
	start([{"mode":0,"scale":_governor_seed(adaptive,_room_has_ultra()),"clean_scale":"adaptive" if adaptive else "fixed","capture_profile":"frame_clock","sample_pss":false}])

func benchmark_native() -> void:
	# Native 100%, 30 FPS cap, no diagnostic HUD, counters or synchronous PSS.
	start([{"mode":0,"scale":1.0,"clean_scale":"native","capture_profile":"frame_clock","sample_pss":false}])

func benchmark_selected(mode: int, scale: float, uncapped: bool) -> void:
	start([{"mode":mode,"scale":scale}], {"uncapped":uncapped})

func benchmark_suite(uncapped: bool, native_only: bool=false) -> void:
	var suite := [{"mode":0,"scale":1.0}]
	for m in range(1, CASE_IDS.size()): suite.append({"mode":m,"scale":1.0})
	if not native_only:
		for s in range(1, LEGACY_SCALES.size()): suite.append({"mode":0,"scale":LEGACY_SCALES[s]})
	start(suite, {"quick":true,"uncapped":uncapped})

func benchmark_room_lighting(uncapped: bool) -> void:
	if not can_switch_room_lighting(): return
	# Reverse order in the second pair to reduce one-way warm-up bias.
	var compare := [{"mode":0,"scale":1.0,"optimized_room_lighting":false},
		{"mode":0,"scale":1.0,"optimized_room_lighting":true},
		{"mode":0,"scale":.65,"optimized_room_lighting":true},
		{"mode":0,"scale":.65,"optimized_room_lighting":false}]
	start(compare, {"quick":true,"uncapped":uncapped,"lighting_comparison":true})

func scale_overhead_plan() -> Array:
	# Two clean 55% controls bracket the overhead tests (thermal/order sanity check).
	# All passes keep the ordinary gameplay HUD and the same camera/motion workload.
	var legs := [[.60,"frame_clock"],[.55,"frame_clock"],[.55,"panel_only"],[.55,"counters_only"],[.55,"full"],[.55,"frame_clock"],[.50,"frame_clock"]]
	var plan := []
	for leg in legs: plan.append({"mode":0,"scale":leg[0],"optimized_room_lighting":true,"capture_profile":leg[1]})
	return plan

func benchmark_scale_overhead(uncapped: bool) -> void:
	if can_switch_room_lighting():
		start(scale_overhead_plan(), {"quick":true,"uncapped":uncapped,"scale_overhead_comparison":true})

func benchmark_pss(uncapped: bool) -> void:
	if not can_switch_room_lighting(): return
	# Match frame clock, shadows, render scale, appearance, route and all the
	# non-PSS counters. Alternating repeated controls show thermal/order drift.
	var compare := []
	for enabled in [false,true,false,true]:
		compare.append({"mode":0,"scale":.65,"optimized_room_lighting":true,"sample_pss":enabled})
	start(compare, {"quick":true,"uncapped":uncapped,"pss_comparison":true})

func _begin_case() -> void:
	state = "warmup"
	var requested: Dictionary = _session_plan[_cursor]
	_capture_profile = str(requested.get("capture_profile","full"))
	_draw_panel = _capture_profile in ["panel_only","full"]
	_collect_counters = _capture_profile in ["counters_only","full"]
	_set_render_timer(_collect_counters)
	_pss_recording_enabled = bool(requested.get("sample_pss", false))
	if is_instance_valid(panel):
		if _draw_panel: panel.open_running()
		else: panel.hide()
	if _options.get("scale_overhead_comparison",false): roam.hud.show()
	# Restore previous isolation masks before resetting transforms/rig.
	modes.restore()
	if requested.has("optimized_light87"):_set_light87(bool(requested.optimized_light87))
	if requested.has("optimized_room_lighting") and can_switch_room_lighting():
		roam.room.set_optimized_lighting51(bool(requested.optimized_room_lighting))
	roam.reset_diagnostic_pose()
	modes.setup(roam.stage, roam)
	var scale := float(_snapshot.scale) if float(requested.scale)<0.0 else float(requested.scale)
	_viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_viewport.scaling_3d_scale = scale
	var scale_policy:=str(requested.get("clean_scale",""))
	var clean:=not scale_policy.is_empty()
	if clean:
		Engine.max_fps=30
		roam.hud.hide()
	if is_instance_valid(roam.graphics_menu):
		roam.graphics_menu.benchmark_scale_start(scale_policy=="adaptive",scale)
	_scale_trace=[]
	_previous_tier=-1
	var ok := bool(modes.apply_mode(int(requested.mode)))
	_active_case = {"scenario_id":CASE_IDS[requested.mode], "scenario_label":CASE_LABELS[requested.mode], "mode":requested.mode,
		"requested_duration_s":_options.duration_s, "requested_warmup_s":_options.warmup_s,
		"config":_configuration(scale), "scale_selection":str(requested.get("clean_scale","preset" if float(requested.scale)<0.0 else "fixed")), "toggles":modes.report(),
		"status":"running", "wall_overrun_s":0.0, "route_dist_m":0.0, "route_physics_steps":0}
	if clean:
		_active_case["case_id"]="clean_30_"+scale_policy
		var protocol:=_clean_protocol(scale_policy=="adaptive",_room_has_ultra(),scale)
		var tiers:Array=protocol.allowed_scales
		_active_case["scenario_label"]=("Адаптивные %d–%d%% (старт %d%%)" % [roundi(tiers.front()*100.),roundi(tiers.back()*100.),roundi(scale*100.)]) if scale_policy=="adaptive" else "Фиксированные %d%%" % roundi(scale*100.0)
		_active_case["clean_protocol"]=protocol
	if requested.has("optimized_light87"):
		var active_87:=optimized_light87()
		_active_case["case_id"]="light87_%s_%d" % ["optimized" if active_87 else "reference",_cursor+1]
		_active_case["scenario_label"]="Свет %s · 100%%" % ("№87" if active_87 else "№86")
		_active_case["light87_actual"]=active_87
	if _options.get("scale_overhead_comparison",false):
		_active_case.scenario_label = "Свет №51 · %d%% · %s" % [roundi(scale*100.), {"frame_clock":"без панели и счётчиков","panel_only":"только панель","counters_only":"только счётчики","full":"панель и счётчики"}[_capture_profile]]
		_active_case["case_id"] = "scale_%d_%s_%d" % [roundi(scale*100.),_capture_profile,_cursor+1]
	if _options.pss_comparison:
		_active_case.scenario_label = "Замер памяти: " + ("вкл" if _pss_recording_enabled else "выкл")
		_active_case["case_id"] = "pss_%s_%d" % ["on" if _pss_recording_enabled else "off",_cursor + 1]
	_prep_started = Time.get_ticks_usec()
	_warmup_until = _prep_started + roundi(float(_options.warmup_s) * SECOND)
	_record_started = 0
	_record_until = 0
	_captured = 0
	_route_ticks = 0
	_route_distance = 0.0
	_waypoints = {}
	_route_last_pos = roam.body.position
	_intervals = PackedInt32Array()
	_samples = []
	_live_reset()
	if not ok:
		# Keep the requested case in the report, never label a failed mask as measured.
		_finalize_case("unavailable", _prep_started, "isolation_mask_unavailable")
		_advance_case.call_deferred()
	updated.emit()

func _live_reset() -> void:
	_last_draw = 0
	_recent_last = 0
	_last_metrics = 0
	_memory = null
	recent.clear()
	live_summary = STATS.summarize(recent)
	current_fps = null

func _advance_case() -> void:
	if not active(): return
	_cursor += 1
	if _cursor >= _session_plan.size(): _finish_session("complete", "")
	else: _begin_case()

func _process(_delta: float) -> void:
	if roam.suspended: return
	_now = Time.get_ticks_usec()
	if active() and _active_case.has("clean_protocol"):
		var tier:=roundi(_viewport.scaling_3d_scale*100.)
		if tier!=_previous_tier:
			_scale_trace.append({"t_us":_now-_prep_started,"stage":state,"scale_percent":tier})
			_previous_tier=tier
	# Flush a run even if a driver stops drawing altogether. A headless test
	# never invents presented draws; its resulting cases are insufficient.
	if state == "warmup" and _now >= _warmup_until:
		state = "recording"
		_record_started = _now
		_record_until = _record_started + roundi(float(_options.duration_s) * SECOND)
		_last_draw = 0
		_last_metrics = 0
		_route_last_pos = roam.body.position
	elif state == "recording" and _now >= _record_until:
		_finalize_case("complete", _now)
		_advance_case()
	if _draw_panel and _now - _last_ui >= 250000:
		_last_ui = _now
		live_summary = STATS.summarize(recent)
		current_fps = _rolling_fps()
		if is_instance_valid(panel): updated.emit()

func _rolling_fps() -> Variant:
	var span := 0
	var count := 0
	for i in range(recent.size() - 1, -1, -1):
		span += recent[i]
		count += 1
		if span >= SECOND: break
	return float(count) * SECOND / float(span) if count > 0 else null

func _on_frame() -> void:
	if _quit or roam.suspended or not _watching: return
	var stamp := Time.get_ticks_usec()
	var seq := Engine.get_frames_drawn()
	if seq == _pre_draw_count: return
	_pre_draw_count = seq
	if _draw_panel and _recent_last > 0 and stamp > _recent_last:
		recent.append(stampi(stamp - _recent_last))
		if recent.size() > WINDOW_FRAMES: recent.remove_at(0)
	_recent_last = stamp
	if state == "recording" and stamp < _record_until:
		if _last_draw > 0 and stamp > _last_draw:
			if _captured_total >= SAMPLE_FRAME_LIMIT:
				cancel("sample_limit")
				return
			_intervals.append(stampi(stamp - _last_draw))
			_captured += 1
			_captured_total += 1
		_last_draw = stamp
	if _collect_counters and stamp - _last_metrics >= SECOND:
		_last_metrics = stamp
		var recording := state == "recording" and stamp < _record_until and _record_started > 0
		# Both legs mark the same post-draw interval, including the first
		# sampling callback (which often precedes the first full interval).
		var obs := {}
		if recording:
			obs = {"requested":_pss_recording_enabled, "attempted":false, "ok":false,
				"transaction_us":null, "get_memory_info_us":null, "since_frame_start_us":null,
				"next_interval_index":_captured}
			if _pss_recording_enabled and OS.has_feature("android") and Engine.has_singleton("AndroidRuntime"):
				obs.attempted = true
				var started := Time.get_ticks_usec()
				_memory = PLATFORM.process_memory(obs)
				var ended := Time.get_ticks_usec()
				obs.transaction_us = ended - started
				obs.since_frame_start_us = started - stamp
				obs.ok = _memory != null
		latest = _metrics(stamp)
		if recording:
			latest["pss_measurement"] = obs
			_samples.append(latest.duplicate())

func stampi(interval: int) -> int:
	return mini(interval, 2147483647)

func _metrics(stamp: int) -> Dictionary:
	var rid := _viewport.get_viewport_rid()
	var c := RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var g := RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var p: Vector3 = roam.body.position
	return {"t_s":float(stamp - _record_started) / SECOND if state == "recording" else null,
		"cpu_render_ms":c if c > 0.0 and is_finite(c) else null,
		"gpu_render_ms":g if g > 0.0 and is_finite(g) else null,
		"visible_primitives":_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"visible_draw_calls":_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"total_draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"ram_pss_kib":_memory, "body_xz_m":[p.x,p.z]}

func _configuration(request_scale: float) -> Dictionary:
	var pix: Vector2 = _viewport.get_texture().get_size()
	if pix.x < 1.0 or pix.y < 1.0: pix = _viewport.get_visible_rect().size
	var effective := _viewport.scaling_3d_scale
	var renderer := RenderingServer.get_current_rendering_method()
	var has_renderer := DisplayServer.get_name() != "headless"
	var refresh_hz := DisplayServer.screen_get_refresh_rate() if has_renderer else 0.0
	if not has_renderer: effective = 0.0
	var gm = roam.graphics_menu
	var preset := "Недоступен"
	var choices: Dictionary = {}
	if is_instance_valid(gm):
		preset = "Пользовательские" if gm.profile_index < 0 else str(gm.NAMES[gm.profile_index])
		choices = gm.values.duplicate()
	var win_size := DisplayServer.window_get_size() if has_renderer else Vector2i.ZERO
	# Godot 4.5.1 Window ViewportTexture.get_size() applies the logical
	# stretch again, while the actual canvas_items/expand output fits its
	# client surface. Never use the former to infer a physical 3D buffer.
	var window_surface: bool = has_renderer and _viewport == roam.get_window() and ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items" and ProjectSettings.get_setting("display/window/stretch/aspect") == "expand" and win_size.x > 0 and win_size.y > 0
	var canvas_factor: Vector2 = roam.get_window().get_final_transform().get_scale() if _viewport is Window else Vector2.ONE
	return {"requested_render_scale":request_scale,
		"render_window_px":[win_size.x,win_size.y] if has_renderer else null,
		"ui_viewport_px":[win_size.x,win_size.y] if window_surface else null,
		"viewport_texture_reported_px":[int(pix.x),int(pix.y)] if has_renderer else null,
		"canvas_stretch_factor":[canvas_factor.x,canvas_factor.y],
		"display_mode_px":_display_snapshot.get("display_mode_px"),
		"display_mode_refresh_hz":_display_snapshot.get("display_mode_refresh_hz"),
		"android_window_bounds_px":_display_snapshot.get("android_window_bounds_px"),
		"project_base_canvas_units":[ProjectSettings.get_setting("display/window/size/viewport_width"),ProjectSettings.get_setting("display/window/size/viewport_height")],
		"project_stretch_mode":ProjectSettings.get_setting("display/window/stretch/mode"),
		"project_stretch_aspect":ProjectSettings.get_setting("display/window/stretch/aspect"),
		"capture_profile":_capture_profile,"diagnostic_hud":_draw_panel,"render_counters":_collect_counters,"render_time_queries":_render_timer and has_renderer, "effective_render_scale":effective if has_renderer else null,
		"render_width_px":_internal_dimension(win_size.x,effective) if window_surface else null,
		"render_height_px":_internal_dimension(win_size.y,effective) if window_surface else null,
		"viewport_width_px":win_size.x if window_surface else null, "viewport_height_px":win_size.y if window_surface else null,
		"render_scale_source":"window_surface_bilinear_formula" if window_surface else "unavailable",
		"canvas_width_units":_viewport.get_visible_rect().size.x,"canvas_height_units":_viewport.get_visible_rect().size.y,
		"orientation":"landscape" if pix.x >= pix.y else "portrait",
		"renderer":renderer if has_renderer else null,
		"requested_renderer":ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"renderer_fallback":renderer != str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) if has_renderer else null,
		"driver":_str_or_null(RenderingServer.get_current_rendering_driver_name()) if has_renderer else null,
		"api_version":_str_or_null(RenderingServer.get_video_adapter_api_version()) if has_renderer else null,
		"gpu_vendor":_str_or_null(RenderingServer.get_video_adapter_vendor()) if has_renderer else null,
		"gpu_name":_str_or_null(RenderingServer.get_video_adapter_name()) if has_renderer else null,
		"preset":preset,"graphics_values":choices,"fps_cap":Engine.max_fps,"vsync_mode":int(DisplayServer.window_get_vsync_mode()),
		"vsync_off_requested":bool(_options.get("uncapped", false)),"display_refresh_hz":refresh_hz if refresh_hz > 0.0 and is_finite(refresh_hz) else null,
		"physics_ticks_per_second":Engine.physics_ticks_per_second,"scene_route_id":ROUTE,
		"pss_recording_enabled":_pss_recording_enabled, "pss_target_hz":1 if _pss_recording_enabled else 0,
		"room_lighting_path":"optimized51" if optimized_room_lighting() else "reference50",
		"mocap_variant":"legacy46" if roam.legacy_gait else "walk48-49","time_of_day":["day","sunset","evening"][clampi(int(roam.get("period54")),0,2)], "desk_lamp":false, "camera_fixed":true,
		"look_parameters":_look_workload(),
		"camera_position_m":_xyz(roam.cam.position),"camera_rotation_rad":_xyz(roam.cam.rotation)}

# C++ multiplies target dimensions by the float32 viewport scale before
# truncating. GDScript floats are double; emulate the actual last rounding.
func _internal_dimension(target:float,s:float)->int:
	return clampi(int(PackedFloat32Array([target*s])[0]),1,16384)

func _xyz(v:Vector3)->Array:
	return [v.x,v.y,v.z]

func _str_or_null(value: String) -> Variant:
	return value if not value.strip_edges().is_empty() else null

func _look_workload()->Dictionary:
	# Only non-personal visual selections, never the entered character name/save.
	var fields:Dictionary=roam.stage.state
	var visual:Dictionary={}
	for key in ["top","bottom","foot","hair","fringe","vest","denims","leggings","style","length","density","volume","height","weight","legLength","chest","chain","glasses","band","watch"]:
		if fields.has(key):visual[key]=fields[key]
	return visual

func _device() -> Dictionary:
	var src := PLATFORM.device_metrics(bool(_options.get("pss_comparison",false)))
	src["platform"] = OS.get_name()
	if src.get("os_version") == null: src["os_version"] = OS.get_version()
	if src.get("device_model") == null: src["device_model"] = _str_or_null(OS.get_model_name())
	return src

func movement_input() -> Vector2:
	if state != "recording" or modes == null or not modes.character_updates_enabled() or _record_started <= 0: return Vector2.ZERO
	var wall := float(Time.get_ticks_usec() - _record_started) / SECOND
	if wall < 0.0 or wall >= float(_options.duration_s): return Vector2.ZERO
	var t := fposmod(wall, 12.0)
	var target := Vector3.ZERO
	if t >= 1.0 and t < 3.4: target = Vector3(.35,0,-.71)
	elif t >= 4.15 and t < 7.35: target = Vector3(.38,0,2.34)
	elif t >= 8.15 and t < 10.85: target = roam.room.spawn_point
	else: return Vector2.ZERO
	var d := Vector2(target.x - roam.body.position.x, target.z - roam.body.position.z)
	if d.length_squared() < .0144: return Vector2.ZERO
	return d.normalized() * lerpf(.30,.70,smoothstep(.12,.48,d.length()))

func route_stepped() -> void:
	if state != "recording": return
	_route_ticks += 1
	_route_distance += _route_last_pos.distance_to(roam.body.position)
	_route_last_pos = roam.body.position
	var wall := float(Time.get_ticks_usec() - _record_started) / SECOND
	var lap := floori(wall/12.0)
	var step := fposmod(wall,12.0)
	var landed := ""
	if step >= 1.0 and step < 4.15 and _route_last_pos.z < -.48: landed="desk_approach"
	elif step >= 4.15 and step < 8.15 and _route_last_pos.z > 2.10: landed="entry"
	elif step >= 8.15 and _route_last_pos.distance_to(roam.room.spawn_point) < .20: landed="spawn_return"
	if not landed.is_empty():_waypoints["%d:%s" % [lap+1,landed]]=true

func cancel(reason: String = "manual_cancel") -> void:
	if not active(): return
	_finalize_case("cancelled", Time.get_ticks_usec(), reason)
	_finish_session("cancelled", reason)

func _finalize_case(status: String, stamp: int, reason: String = "") -> void:
	if _active_case.is_empty() or _active_case.status != "running": return
	for sample in _samples:
		var obs: Dictionary = sample.pss_measurement
		if int(obs.next_interval_index) >= _intervals.size():
			obs.next_interval_index = null
	var stats := STATS.summarize(_intervals)
	var measured_s := (float(mini(stamp,_record_until) - _record_started) / SECOND) if _record_started > 0 else 0.0
	var warmup_s := maxf(0.0, float((_record_started if _record_started > 0 else stamp) - _prep_started) / SECOND)
	_active_case.merge({"status":"insufficient" if status == "complete" and (int(stats.sample_count) < 2 or float(stats.elapsed_sample_seconds) < measured_s * .60) else status,
		"reason":reason if not reason.is_empty() else null,"warmup_wall_s":warmup_s,"duration_wall_s":measured_s,
		"wall_overrun_s":maxf(0.0,float(stamp - _record_until) / SECOND) if _record_until > 0 else 0.0,
		"frame_intervals_us":Array(_intervals),"stats":stats,"telemetry_samples":_samples,
		"route_dist_m":_route_distance,"route_physics_steps":_route_ticks,
		"route_waypoints_reached":_waypoints.keys(),"route_expected_waypoints":floori(measured_s/12.0)*3 if modes.character_updates_enabled() else 0,
		"route_reproducibility":"wall-clock targets; actual positions/physics recorded; slow hardware may miss a waypoint",
		"frame_coverage_ratio":float(stats.elapsed_sample_seconds) / measured_s if measured_s > 0.0 else null},true)
	if _active_case.has("clean_protocol"):
		_active_case["scale_trace"]=_scale_trace.duplicate(true)
		_active_case["final_render_scale"]=_viewport.scaling_3d_scale
	report.cases.append(_active_case)

func _finish_session(final_state: String, reason: String) -> void:
	if modes != null:
		modes.restore()
		roam.diagnostic_modes = null
		modes = null
	if not _snapshot.is_empty():
		if is_instance_valid(roam.graphics_menu):roam.graphics_menu.benchmark_scale_start(false, .50)
		_viewport.scaling_3d_mode = int(_snapshot.mode) as Viewport.Scaling3DMode
		_viewport.scaling_3d_scale = float(_snapshot.scale)
		Engine.max_fps = int(_snapshot.fps_cap)
		DisplayServer.screen_set_keep_on(bool(_snapshot.keep_screen_on))
		if DisplayServer.window_get_vsync_mode() != int(_snapshot.vsync):
			DisplayServer.window_set_vsync_mode(int(_snapshot.vsync) as DisplayServer.VSyncMode)
		if _options.get("light87_comparison",false):_set_light87(bool(_snapshot.get("light87_state",true)))
		if (_options.get("lighting_comparison",false) or _options.get("pss_comparison",false) or _options.get("scale_overhead_comparison",false)) and can_switch_room_lighting():
			roam.room.set_optimized_lighting51(bool(_snapshot.room_lighting51))
		roam.hud.mouse_behavior_recursive = int(_snapshot.hud_mouse_behavior) as Control.MouseBehaviorRecursive
		roam.restore_diagnostic_session(_snapshot.play)
		_snapshot.clear()
		if is_instance_valid(roam.graphics_menu) and roam.graphics_menu.has_method("set_adaptive_suspended"): roam.graphics_menu.set_adaptive_suspended(false)
	_capture_profile = "full"
	_draw_panel = true
	_collect_counters = true
	_set_render_timer(_watching and not _quit)
	_pss_recording_enabled = false
	state = final_state
	report.status = final_state
	report.cancel_reason = reason if not reason.is_empty() else null
	report.finished_utc = Time.get_datetime_string_from_system(true) + "Z"
	report.device_end = _device()
	_memory = report.device_end.get("ram_pss_kib")
	_save_local()
	if is_instance_valid(panel) and not _quit:
		roam.hud.hide()
		panel.open_menu()
	updated.emit()

# Display refresh may be NaN from drivers without a timing mode. JSON
# must remain RFC-compliant even if other measured data are non-finite.
func _json_safe(value: Variant) -> Variant:
	if typeof(value)==TYPE_FLOAT:
		return value if is_finite(float(value)) else null
	if value is Dictionary:
		var obj: Dictionary = {}
		for key in value: obj[key]=_json_safe(value[key])
		return obj
	if value is Array:
		var result: Array = []
		result.resize(value.size())
		for i in value.size(): result[i]=_json_safe(value[i])
		return result
	return value

func _save_local() -> void:
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	if err != OK and err != ERR_ALREADY_EXISTS:
		last_error = "Не удалось создать папку отчётов."; return
	var ts := Time.get_datetime_string_from_system(true).replace(":","-")
	var file_name := "Atelier-Diagnostic%s-%s-%04d.json" % [BUILD_REVISION,ts,int(Time.get_ticks_msec() % 10000)]
	var p := ROOT + "/" + file_name
	var payload := JSON.stringify(_json_safe(report))
	if payload.to_utf8_buffer().size() >= 5*1024*1024:
		last_error = "Отчёт превышает предел отправки 5 МиБ."; return
	var file := FileAccess.open(p + ".tmp",FileAccess.WRITE)
	if file == null:
		last_error = "Не удалось сохранить JSON."; return
	file.store_string(payload)
	file.flush()
	err = file.get_error()
	file.close()
	if err != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(p + ".tmp"),ProjectSettings.globalize_path(p)) != OK:
		last_error = "Ошибка записи JSON."; return
	report_path = p

func export_latest() -> void:
	if report_path.is_empty() or active(): return
	if OS.get_name() != "Android":
		var opened := OS.shell_open(ProjectSettings.globalize_path(ROOT))
		last_error = "Папка отчёта открыта." if opened == OK else ProjectSettings.globalize_path(report_path)
		updated.emit()
		return
	var payload := FileAccess.get_file_as_string(report_path)
	if payload.is_empty():
		last_error = "Не удалось прочитать отчёт для экспорта."; updated.emit(); return
	var name_only := report_path.get_file()
	var out := PLATFORM.save_report(name_only,payload)
	if not out.is_empty():
		last_error = "Сохранено: " + out
	else:
		if PLATFORM.request_report_file(name_only,payload,_on_platform_export):
			last_error = "Выбери место сохранения или приложение для отправки."
		else:
			last_error = "Сохранение в «Загрузки» недоступно. Можно скопировать JSON."
	updated.emit()

func _on_platform_export(result: String) -> void:
	last_error = (result if result.begins_with("Открыто") else "Сохранено: "+result) if not result.is_empty() else "Файл не экспортирован. Отчёт остался в игре."
	updated.emit()

func share_latest() -> void:
	if report_path.is_empty() or active() or OS.get_name() != "Android":return
	var payload := FileAccess.get_file_as_string(report_path)
	if payload.is_empty():return
	if PLATFORM.share_report(report_path.get_file(),payload,_on_platform_export):
		last_error = "Открываю меню «Поделиться»."
	else:
		last_error = "Не удалось открыть «Поделиться». Попробуй «Сохранить JSON»."
	updated.emit()

func copy_latest() -> void:
	if report_path.is_empty() or active(): return
	var payload := FileAccess.get_file_as_string(report_path)
	if payload.is_empty(): return
	if payload.to_utf8_buffer().size() > 700000:
		last_error = "Отчёт слишком большой для буфера Android. Используй «Сохранить JSON»."
	else:
		DisplayServer.clipboard_set(payload)
		last_error = "JSON скопирован."
	updated.emit()

func load_most_recent_report() -> void:
	if active() or not report_path.is_empty(): return
	var directory := DirAccess.open(ROOT)
	if directory == null: return
	var files := directory.get_files()
	files.sort()
	for i in range(files.size()-1,-1,-1):
		if not files[i].ends_with(".json"): continue
		var p := ROOT + "/" + files[i]
		var data = JSON.parse_string(FileAccess.get_file_as_string(p))
		if not data is Dictionary or data.get("schema", "") != "atelier.diagnostics": continue
		report = data
		report_path = p
		break

func elapsed_label() -> String:
	if not active(): return ""
	var t := Time.get_ticks_usec()
	var pending := ceili(float(maxi(0,(_warmup_until if state == "warmup" else _record_until) - t)) / SECOND)
	var title := str(_active_case.get("scenario_label",""))
	if _options.get("lighting_comparison",false):
		var config: Dictionary = _active_case.get("config",{})
		title = "%s · 3D %d%%" % ["Свет №51" if config.get("room_lighting_path")=="optimized51" else "Эталон №50", roundi(float(config.get("requested_render_scale",1.0))*100.0)]
	return "%d/%d · %s · %s: %d с" % [_cursor+1,_session_plan.size(),title,"Прогрев" if state == "warmup" else "Замер",pending]
