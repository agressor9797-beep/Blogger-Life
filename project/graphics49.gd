extends Node
## A rendering profile is independent of One's look / wardrobe and physics.
signal closed
signal changed
signal calibration_status(message: String)
const PATH := "user://atelier-graphics.cfg"
const GRAPHICS_CONFIG_VERSION := 3
const NAMES := ["Низкие","Средние","Высокие","Ультра"]
const SCALES := [.50,.55,.60,.65,.70,.80,.85,.95,1.,1.10]
const QUALITY := [
	{"fps":60,"scale":.70,"shadows":0,"textures":0,"lighting":0,"aa":0,"detail":0},
	{"fps":60,"scale":.95,"shadows":1,"textures":1,"lighting":1,"aa":1,"detail":1},
	{"fps":60,"scale":1.,"shadows":2,"textures":2,"lighting":2,"aa":2,"detail":2},
	{"fps":60,"scale":1.,"shadows":3,"textures":2,"lighting":2,"aa":2,"detail":3},
]
const OPTIONS := {
	"fps":[30,60,90,120,144],"indirect":[0,1,2],"bloom":[false,true],"scale":SCALES,"adaptive_30":[false,true],"diagnostics_enabled":[false,true],"shadows":[0,1,2,3],"textures":[0,1,2],
	"lighting":[0,1,2],"aa":[0,1,2],"detail":[0,1,2,3],
}
const WINDOW := preload("res://graphics49_panel.gd")
const ADAPT := preload("res://adaptive_scale521.gd")
var _governor := ADAPT.new()
# Isolated test runs exercise the same policy at the same clock point; do not mutate saved preferences/history.
var _benchmark_governor: RefCounted
var _adaptive_active := false
var _adaptive_ultra := false
var _adaptive_paused := false
var _adaptive_suspended := false
var stage
var values: Dictionary = {}
var profile_index := 1
var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
var panel
var calibrating := false
var storage_error := false
var _calc_epoch := 0
var _studio_lights: Array[DirectionalLight3D] = []
var _light_energy: Array[float] = []
var _last_room: Node3D
var _atlas := 0
var _viewport: Viewport
var _showing := false
var _hud_was_visible := false
var _precal_values: Dictionary = {}
var _precal_profile := 1

func setup(host: Node3D, legacy_quality: int) -> void:
	stage=host
	_viewport=stage.get_viewport()
	profile_index=2 if forward else clampi(legacy_quality,0,2)
	values=_preset_values(profile_index)
	_viewport.size_changed.connect(_adaptive_discontinuity)
	# Don't let a user's frame cap or custom values contaminate deterministic
	# catalog captures. A #48 look can still seed an ordinary first launch.
	if stage.shot=="":
		var file := ConfigFile.new()
		if file.load(PATH)==OK:
			var p := int(file.get_value("graphics","profile",profile_index))
			if p in [-1,0,1,2,3]:
				profile_index=p
				values=_preset_values(p if p>=0 else 1)
			for key in OPTIONS:
				var stored: Variant = file.get_value("graphics",key,values[key])
				if key in ["adaptive_30","diagnostics_enabled","bloom"]:
					if typeof(stored)==TYPE_BOOL:values[key]=stored
				elif typeof(stored) in [TYPE_INT,TYPE_FLOAT] and stored in OPTIONS[key]:
					values[key]=stored
			# Old Ultra always opted into a governor and started at 85%. Migrate
			# only the legacy Ultra preset (including custom Ultra with Auto 3D on).
			# Explicit custom fixed scales remain untouched.
			var schema:=int(file.get_value("graphics","schema",1))
			var migrated:=schema<GRAPHICS_CONFIG_VERSION
			# Preserve manually selected limits. Upgrade only the old built-in
			# defaults for a desktop preset that previously targeted 30 fps.
			if migrated and profile_index in [0,1,3] and values.fps==30:
				values.fps=60
				values.adaptive_30=false
			if profile_index==3 or (schema<2 and has_ultra_quality() and bool(values.adaptive_30)):
				values.scale=1.0
				values.adaptive_30=false
			if migrated:persist()
	for n in stage.get_children():
		if n is DirectionalLight3D:
			_studio_lights.append(n)
			_light_energy.append(n.light_energy)
	apply()

func open() -> void:
	if _showing:
		return
	_showing=true
	if is_instance_valid(stage.roam):
		_hud_was_visible=stage.roam.hud.visible
		stage.roam.hud.clear_input()
		stage.roam.hud.hide()  # stops HUD _input, letting modal receive multitouch
	else:
		stage.panel.drag=false
		stage.panel.touches.clear()
	if not is_instance_valid(panel):
		panel=WINDOW.new()
		panel.graphics=self
		var layer := CanvasLayer.new()
		layer.layer=25
		layer.process_mode=Node.PROCESS_MODE_ALWAYS
		add_child(layer)
		layer.add_child(panel)
	panel.show()
	panel.refresh()

func close() -> void:
	cancel_calibration()
	_showing=false
	if is_instance_valid(panel):
		panel.hide()
	if is_instance_valid(stage.roam):
		stage.roam.hud.modal_input=false
		if _hud_was_visible:
			stage.roam.hud.show()
	_hud_was_visible=false
	closed.emit()

func is_menu_open() -> bool:
	return _showing

func _preset_values(i: int) -> Dictionary:
	var built: Dictionary=QUALITY[i].duplicate()
	built["adaptive_30"]=false
	built["indirect"]=[0,0,1,2][i]
	built["bloom"]=i>=2
	built["diagnostics_enabled"]=bool(values.get("diagnostics_enabled",false))
	return built

func select_preset(index: int, save: bool=true) -> void:
	if index<0 or index>=QUALITY.size():
		return
	profile_index=index
	values=_preset_values(index)
	apply()
	if save:persist()
	changed.emit()

func set_option(key: String,value: Variant) -> void:
	if not OPTIONS.has(key) or value not in OPTIONS[key]:return
	if value==values[key] and not (key=="scale" and bool(values.adaptive_30)):return
	values[key]=value
	if key=="scale" or (key=="fps" and value!=30):values["adaptive_30"]=false # selecting an explicit scale means fixed
	if key=="adaptive_30" and value:values["fps"]=30
	profile_index=-1
	for i in QUALITY.size():
		if _preset_values(i)==values:profile_index=i
	apply()
	persist()
	changed.emit()

func persist() -> void:
	if stage.shot!="":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("graphics","profile",profile_index)
	cfg.set_value("graphics","schema",GRAPHICS_CONFIG_VERSION)
	for key in OPTIONS:
		cfg.set_value("graphics",key,values[key])
	storage_error=cfg.save(PATH)!=OK

func lighting_profile() -> int:
	return int(values.get("lighting",1))

func apply() -> void:
	if not is_instance_valid(_viewport):
		return
	_sync_adaptive_room()
	if not _adaptive_suspended:
		_view_scale(_governor.scale_value() if _adaptive_active else float(values.scale))
	_viewport.msaa_3d=int(values.aa) as Viewport.MSAA
	# Real renderer threshold is expressed in screen-space pixels. LODs are
	# precomputed on imported meshes, not on bones or collision geometry.
	_viewport.mesh_lod_threshold=[3.,1.,.75,.43][int(values.detail)]
	Engine.max_fps=int(values.fps)
	if forward:
		# Skin diffusion is a full-screen pass. Keep it off at detail 0/1.
		# one.gdshader computes projected radius for both camera projections.
		var diffusion := [RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED,
			RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED,
			RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_LOW,
			RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM]
		RenderingServer.sub_surface_scattering_set_scale(.05,0.)
		RenderingServer.sub_surface_scattering_set_quality(diffusion[int(values.detail)])
	RenderingServer.global_shader_parameter_set("atelier_texture_bias",[1.37,0.,-.12][int(values.textures)])
	var shadows: int = values.shadows
	var normal_atlas := int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"))
	if OS.has_feature("mobile"):
		normal_atlas=int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size.mobile"))
	var atlas := [1024,normal_atlas,maxi(normal_atlas,2048),4096][shadows] as int
	if _atlas!=atlas:
		RenderingServer.directional_shadow_atlas_set_size(atlas,true)
		_atlas=atlas
	if is_instance_valid(stage.key_light):
		stage.key_light.shadow_enabled=shadows>0
		if forward:
			stage.key_light.light_angular_distance=[0.,0.,.30,.52][shadows]
			stage.key_light.shadow_blur=[1.,1.,1.15,1.30][shadows]
			stage.key_light.directional_shadow_blend_splits=shadows>=2
		stage.key_light.directional_shadow_max_distance=[9.,9.,10.5,12.][shadows]
	if is_instance_valid(stage.roam):
		apply_room(stage.roam.room)
		if stage.roam.has_method("set_diagnostics_enabled"):
			stage.roam.set_diagnostics_enabled(bool(values.diagnostics_enabled))
		stage.roam.apply_daylight(0.)
	else:
		apply_studio()

func apply_studio() -> void:
	var lighting: int = values.lighting
	for i in _studio_lights.size():
		var gain := light_factor(i,lighting)
		_studio_lights[i].light_energy=_light_energy[i]*gain*([2.35,1.30,1.90,1.85][i] if forward else 1.)
		_studio_lights[i].visible=gain>0.
	if is_instance_valid(stage.camera) and stage.camera.environment:
		stage.camera.environment.ambient_light_energy=[.60,.52,.52][lighting]
		apply_environment(stage.camera.environment,false)

# Configure the real camera environment once on entry or settings changes.
# The separate UI, sky portal and offscreen portraits keep their own passes.
func apply_environment(env:Environment,apartment:bool) -> void:
	if not forward or env==null:return
	var tier:=int(values.indirect)
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.13 if apartment else 1.19
	if not apartment:
		env.adjustment_enabled=true
		env.adjustment_contrast=1.065
		env.adjustment_saturation=1.12
	env.tonemap_white=4.5
	env.ssao_enabled=tier>0
	env.ssao_radius=.48 if apartment else .14
	env.ssao_intensity=1.32 if apartment else .72
	env.ssao_power=1.32
	env.ssao_detail=.42
	env.ssao_horizon=.08
	env.ssao_light_affect=.16 if apartment else .08
	env.ssil_enabled=apartment and tier==2
	env.ssil_radius=1.45
	env.ssil_intensity=.42
	env.ssil_sharpness=.88
	env.ssil_normal_rejection=.94
	env.glow_enabled=bool(values.bloom)
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity=.19 if apartment else .13
	env.glow_strength=.86
	env.glow_hdr_threshold=1.03
	env.glow_hdr_scale=1.25
	env.glow_bloom=0.

func studio_light_base(index: int) -> float:
	return _light_energy[index]

func light_factor(index: int, tier: int) -> float:
	if tier==0:
		# Two lamps instead of four; a stronger diffuse ambient prevents black
		# sides while keeping the main silhouette light in the same position.
		return [1.,0.,.86,0.][index]
	return 1. if tier==1 else [1.,1.10,1.08,1.06][index]

func apply_room(room: Node3D) -> void:
	if is_instance_valid(room):
		room.set_render_quality(int(values.lighting),int(values.detail))
		if is_instance_valid(stage.roam):apply_environment(stage.roam.cam.environment,true)
	_last_room=room

# Governor never calls a viewport resize, touches canvas/UI sizing, or changes the walking clock.
func _view_scale(s: float) -> void:
	if not is_equal_approx(_viewport.scaling_3d_scale,s):
		_viewport.scaling_3d_scale=s

# On-demand view for the graphics menu; does not keep a telemetry or UI update loop.
func has_ultra_quality() -> bool:
	return int(values.get("detail", -1))==3 and int(values.get("shadows", -1))==3 and int(values.get("lighting", -1))==2

func adaptive_status_text() -> String:
	if not _adaptive_active or _adaptive_suspended:return ""
	return "Авто 3D: %d%%  ·  цель 30 к/с" % roundi(_governor.scale_value()*100.0)

func set_adaptive_suspended(paused: bool) -> void:
	if _adaptive_suspended==paused:return
	_adaptive_suspended=paused
	_adaptive_discontinuity()
	if not paused and is_instance_valid(_viewport):
		_sync_adaptive_room()
		_view_scale(_governor.scale_value() if _adaptive_active else float(values.scale))

func _adaptive_discontinuity() -> void:
	_governor.discontinuity(Time.get_ticks_usec())

func _sync_adaptive_room() -> void:
	if not is_instance_valid(stage):return
	var active: bool=stage.shot=="" and is_instance_valid(stage.roam) and not calibrating and profile_index!=3 and bool(values.adaptive_30) and int(values.fps)==30
	var ultra:bool=active and has_ultra_quality()
	if active==_adaptive_active and ultra==_adaptive_ultra:return
	_adaptive_active=active
	_adaptive_ultra=ultra
	_adaptive_paused=false
	if active:_governor.reset(.85 if ultra else .50,Time.get_ticks_usec(),ultra)
	if not _adaptive_suspended:
		_view_scale(_governor.scale_value() if active else float(values.scale))

func benchmark_scale_start(enabled: bool, initial: float) -> void:
	_benchmark_governor = ADAPT.new() if enabled else null
	if _benchmark_governor != null:
		_benchmark_governor.reset(initial,Time.get_ticks_usec(),has_ultra_quality())
		_view_scale(_benchmark_governor.scale_value())

func _step_adaptive() -> void:
	if _benchmark_governor != null:
		if stage.roam.suspended or stage.roam.leaving:return
		if _benchmark_governor.sample(Time.get_ticks_usec()):_view_scale(_benchmark_governor.scale_value())
		return
	_sync_adaptive_room()
	if not _adaptive_active or _adaptive_suspended:return
	var paused: bool=_showing or stage.roam.suspended or stage.roam.leaving
	if not paused and is_instance_valid(stage.roam.diagnostics):
		paused=stage.roam.diagnostics.is_open() or stage.roam.diagnostics.active()
	if paused != _adaptive_paused:
		_adaptive_paused=paused
		_adaptive_discontinuity()
	if not paused and _governor.sample(Time.get_ticks_usec()):
		_view_scale(_governor.scale_value())

func _process(_dt: float) -> void:
	# Stage disables its own _process in the apartment, not this child.
	if not is_instance_valid(stage):return
	_step_adaptive()
	var room: Node3D = stage.roam.room if is_instance_valid(stage.roam) else null
	if is_instance_valid(room):
		if not room.is_inside_tree():return # detached baseline / One-only diagnostic
		if room!=_last_room:apply_room(room)
		room.cull_exterior(stage.roam.cam)
	elif _last_room!=null:
		_last_room=null
		apply_studio()

func cancel_calibration() -> void:
	if not calibrating:
		return
	_calc_epoch+=1
	calibrating=false
	values=_precal_values
	profile_index=_precal_profile
	apply()
	calibration_status.emit("Автоподбор отменён. Настройки не изменены.")
	changed.emit()

func calibrate() -> void:
	if calibrating:return
	if get_tree().paused and not is_instance_valid(stage.roam):
		calibration_status.emit("Автоподбор доступен в квартире.")
		return
	if DisplayServer.get_name()=="headless":
		calibration_status.emit("Для замера требуется окно с 3D-графикой.")
		return
	if not is_instance_valid(stage.roam):
		# Benchmark the actual furnished apartment rather than the lighter
		# character editor. Return through the ordinary apartment exit.
		close()
		stage.panel.enter_home()
		await get_tree().process_frame
		if not is_instance_valid(stage.roam):
			return
		open()
	calibrating=true
	_calc_epoch+=1
	var epoch := _calc_epoch
	var candidate := 0
	var selected_stats := Vector2.ZERO
	var chosen_cap := int(values.fps)
	# Auto-tune is still available, but if the player starts at fixed native
	# resolution, compare quality tiers at 100% instead of silently lowering it.
	var fixed_native: bool=not bool(values.adaptive_30) and is_equal_approx(float(values.scale),1.0)
	_precal_values=values.duplicate()
	_precal_profile=profile_index
	changed.emit()
	for i in range(3,-1,-1):
		# No samples on resizes or idle delta while shaders change. Record wall
		# time between rendered frames; bracket each run after a warm-up.
		select_preset(i,false)
		if fixed_native:
			values.scale=1.0
			values.adaptive_30=false
			apply()
		values.fps=chosen_cap
		Engine.max_fps=0
		calibration_status.emit("Замер 3D: "+NAMES[i]+"…")
		var warmup := Time.get_ticks_msec()+670
		while Time.get_ticks_msec()<warmup:
			await RenderingServer.frame_post_draw
			if epoch!=_calc_epoch:
				return
		var samples: Array[float] = []
		var start := Time.get_ticks_usec()
		var last := start
		while last-start<1250000 or samples.size()<11:
			await RenderingServer.frame_post_draw
			if epoch!=_calc_epoch:
				return
			var now := Time.get_ticks_usec()
			samples.append(float(now-last)/1000.)
			last=now
			if last-start>3300000:break
		samples.sort()
		var mean: float = float(last-start)/1000./maxi(samples.size(),1)
		var p90: float = samples[clampi(ceili(samples.size()*.9)-1,0,samples.size()-1)]
		var min_fps := .89*chosen_cap
		var p90_limit := 1.34*1000./chosen_cap
		if (1000./mean>=min_fps and p90<=p90_limit) or i==0:
			candidate=i
			selected_stats=Vector2(1000./mean,p90)
			break
	profile_index=candidate
	values=_preset_values(candidate)
	values.fps=chosen_cap
	if fixed_native:
		values.scale=1.0
		values.adaptive_30=false
		if not is_equal_approx(float(QUALITY[candidate].scale),1.0):profile_index=-1
	calibrating=false
	apply()
	persist()
	calibration_status.emit("%s · %.0f к/с · 90%% кадров до %.0f мс" % [NAMES[candidate],selected_stats.x,selected_stats.y])
	changed.emit()

