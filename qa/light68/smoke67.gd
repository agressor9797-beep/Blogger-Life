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
	var sphere:=SphereShape3D.new();sphere.radius=.045
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=sphere;q.exclude=[r.body.get_rid()];q.collision_mask=1
	var ray:=PhysicsRayQueryParameters3D.new();ray.exclude=[r.body.get_rid()];ray.collision_mask=1
	var n=0;var hits=0;var hidden=0;var blocked=0;var shortest=1000.
	for point in [Vector3(.32,0,-.98),Vector3(.55,0,-.62),Vector3(-.72,0,-.68),Vector3(.18,0,-.42)]:
		r.body.position=point
		for pitch in [-.10,.18,.38]:
			for deg in range(0,360,10):
				r.yaw=deg_to_rad(deg);r.pitch=pitch;r.orbit_distance=2.25
				r.update_camera(0.0,true)
				q.transform=Transform3D(Basis.IDENTITY,r.cam.global_position)
				if not r.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():hits+=1
				# Occlusion of head center (not the whole silhouette) is counted separately.
				ray.from=r.cam.global_position;ray.to=point+Vector3.UP*1.54
				if not r.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():blocked+=1
				n+=1;hidden+=int(r.inside_avatar);shortest=minf(shortest,r.distance_now)
	result.occlusion={"poses":n,"camera_sphere_wall_overlaps":hits,"head_center_ray_blocked":blocked,"avatar_hidden":hidden,"shortest_arm_m":shortest}
	print("ROOM ",result.occlusion)
	var cases=0
	for tier in 3:
		w.graphics.select_preset(tier,false)
		for minute in range(0,1440,15):
			r._clock_minute=-1;r.career_set_clock(minute)
			assert(r.cam.environment.ambient_light_energy>0.)
			assert(r.cam.environment!=w.camera.environment)
			for row in r.studio_lights:
				assert(row[0].basis.is_finite() and abs(row[0].basis.determinant()-1.)<.001)
			if w.graphics.lighting_profile()==0:assert(r.room.room_material.get_shader_parameter("day_window64")==0.)
			cases+=1
	var lights=r.studio_lights.duplicate()
	r.exit_test()
	for row in lights:assert(row[0].basis.is_equal_approx(row[3]))
	print("PASS ",cases," clock and graphics combinations, studio restored")
	w.queue_free();await ticks(10);quit()
