extends SceneTree
# Runs against original #62 or #63; only a disposable XDG profile is used.
# Use a GLES desktop display and --fixed-fps 60 --resolution 960x540.
var w; var g;var r
var evidence:=OS.get_environment("ATELIER_ROOM_EVIDENCE")
var result:={"frames":{},"occlusion":{}}
func _initialize():
	RenderingServer.render_loop_enabled=false
	launch.call_deferred()
func ticks(n):
	for i in n:await physics_frame
func snap(label:String,at:Vector3,target:Vector3):
	r.cam.look_at_from_position(at,target,Vector3.UP)
	for i in 2:
		RenderingServer.force_draw(false,0.016)
		await process_frame
	var image:=root.get_texture().get_image()
	var err:=image.save_png(evidence.path_join(label+".png"))
	assert(err==OK)
	result.frames[label]={"size":str(image.get_size()),"camera":str(r.cam.global_transform),"dawn_gold_night":str(r._clock_now),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
func launch():
	w=load("res://studio.tscn").instantiate();root.add_child(w);await ticks(5)
	g=w.career_game
	w.panel.root.show();g.apply_starter();g.life.s.profile.created=true;g.open_world();await ticks(20);r=g.roam
	assert(is_instance_valid(r))
	w.graphics.select_preset(2,false);w.graphics.set_option("scale",1.0)
	g.life.real_seconds_per_game_hour=1.0e8
	# Calculation uses the real third-person controller and its actual static collision shapes.
	r.set_physics_process(false)
	for layer in w.find_children("*","CanvasLayer",true,false):layer.hide()
	w.pivot.visible=true
	w.pivot.position.x=.58;w.pivot.position.z=.30
	w.spin=PI-.36;w.angle=w.spin;w.pivot.rotation.y=w.spin
	r.room.set_actor_position(w.pivot.position)
	w.expression.rng.seed=64;w.expression.blink_wait=3.
	w.state.foot=0;w.apply();w.time=0.;r.facing=w.spin;r.body.position=Vector3(.58,0,.30)
	for j in 35:
		r.motion.sync_physical(r.body.position,r.facing,Vector3.ZERO,1./60.)
		w.animate(1./60.)
	w.rig.force_update_all_bone_transforms()
	if r.has_method("contacts68"):r.contacts68()
	r.cam.fov=46.
	for hh in [1125,780,420,1320]:
		r._clock_minute=-1;r.career_set_clock(hh)
		await snap("wide%d"%hh,Vector3(-.84,2.07,2.65),Vector3(.58,1.01,.30))
		if hh==1125:
			await snap("close",Vector3(.02,1.65,1.55),Vector3(.58,1.35,.30))
			await snap("face",Vector3(1.05,1.62,-.80),Vector3(.58,1.45,.30))
	var fl:=FileAccess.open(evidence.path_join("metrics.json"),FileAccess.WRITE);fl.store_string(JSON.stringify(result,"\t"));fl.close()
	r.exit_test()
	w.queue_free();await ticks(10);quit(0)
