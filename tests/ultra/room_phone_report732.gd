extends SceneTree
# Real room, graphics menu and lightweight recording plumbing. Headless makes no FPS claims.
# Use a fresh XDG_DATA_HOME and -- --legacy56 --diagnostics-test. No repo saves touched.
var errors:=PackedStringArray()
var checks:=0
func check(b:bool,label:String):
	checks+=1
	if not b:errors.append(label)
func _initialize(): call_deferred("go")
func go():
	var stage=load("res://studio.tscn").instantiate()
	root.add_child(stage)
	var game=stage.career_game
	if game.is_created():print("Use a fresh save");quit(2);return
	var created=game.life.create_profile63("career",stage.state,{"owned":game.FREE.duplicate(),"wear":stage.panel.lookbook.snapshot()})
	if not created:quit(3);return
	game.open_world()
	var r=game.roam
	stage.graphics.select_preset(3,false)
	stage.graphics.set_option("diagnostics_enabled",true)
	check(r.hud.diagnostics_button.visible,"entry from actual gameplay HUD")
	r.open_diagnostics_panel()
	var d=r.diagnostics
	check(d.panel.is_visible_in_tree(),"actual diagnostics UI")
	var values:Dictionary=stage.graphics.values.duplicate(true)
	var old_fps:=Engine.max_fps
	var opts:={"qa_headless":true,"qa_duration_s":.55,"qa_warmup_s":.15}
	for adaptive:bool in [false,true]:
		var seed:float=d._governor_seed(adaptive,d._room_has_ultra())
		var key:="adaptive" if adaptive else "fixed"
		var pos:Vector3=r.body.position
		var minute:float=game.life.s.minute
		var row={"mode":0,"scale":seed,"clean_scale":key,"capture_profile":"frame_clock","sample_pss":false}
		check(d.start([row],opts),"start "+key)
		if not d.active():print("CANNOT START: ",d.last_error);quit(4);return
		check(not r.hud.visible and not d.panel.visible and not d._draw_panel,"quiet UI")
		check(not d._collect_counters and not d._render_timer and not d._pss_recording_enabled,"no in-run PSS/GPU timings")
		check(Engine.max_fps==30 and is_equal_approx(r.get_viewport().scaling_3d_scale,seed),"real viewport seed")
		var until:=Time.get_ticks_msec()+8000
		while d.active() and Time.get_ticks_msec()<until:await process_frame
		if d.active():print("TIMEOUT");quit(5);return
		check(d.report_path.get_file().begins_with("Atelier-Diagnostic73.2-"),"shareable filename")
		var saved=JSON.parse_string(FileAccess.get_file_as_string(d.report_path))
		var c:Dictionary=saved.cases[0]
		check(int(saved.build.build_number)==73 and saved.build.revision=="73.2","saved JSON revision")
		check(c.case_id=="clean_30_"+key and not c.scale_trace.is_empty(),"manifest and scale trace")
		var cp:Dictionary=c.clean_protocol
		check(cp.adaptive_policy==("gameplay_ultra732" if adaptive else null),"saved applied policy")
		check(cp.initial_scale==seed and cp.allowed_scales.size()==(8 if adaptive else 1),"saved actual ladder")
		check(c.scenario_label==("Адаптивные 50–100% (старт 85%)" if adaptive else "Фиксированные 50%"),"truthful user label")
		check(c.telemetry_samples.is_empty() and not c.config.pss_recording_enabled and not cp.pss,"no heavy counters")
		check(c.config.renderer==null and c.config.driver==null and c.stats.average_fps==null,"no fabricated headless hardware data")
		check(r.body.position.distance_to(pos)<.0001 and is_equal_approx(minute,game.life.s.minute),"position and career clock restored")
		check(stage.graphics.values==values and Engine.max_fps==old_fps and stage.graphics._benchmark_governor==null,"settings restored")
		print("report_732 actual ",key," seed=",cp.initial_scale," ladder=",cp.allowed_scales," actual_draws=",c.stats.sample_count)
	d.close();stage.graphics.set_option("diagnostics_enabled",false)
	check(not r.hud.diagnostics_button.visible and r.diagnostics==null,"fully disabled")
	stage.free()
	print("ULTRA_732_ROOM_REPORT checks=",checks," errors=",errors)
	quit(int(not errors.is_empty()))
