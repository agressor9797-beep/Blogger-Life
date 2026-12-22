extends SceneTree
# Fixed camera, fixed t=0 pose + key light. Same script runs against release 62.
func _initialize():call_deferred("go")
func go():
 var path=OS.get_environment("ONE_CAPTURE_DIR")
 if path.is_empty():quit(2);return
 var st=load("res://studio.tscn").instantiate();root.add_child(st)
 st.set_process(false);st.panel.hide();st.panel.root.hide();st.panel.visible=false
 st.state["rehearsal62"]=true;st.state.hair=0;st.apply()
 st.spin=.20;st.angle=.20;st.pivot.rotation.y=.20
 st.expression.rng.seed=6301;st.expression.blink_wait=4.
 st.animate(1./60.)
 st.expression.automatic=false;st.expression.mood=0;st.expression.gaze=Vector2.ZERO
 st.expression.material.set_shader_parameter("look",Vector4.ZERO)
 var c:Camera3D=st.camera;c.position=Vector3(0,1.56,2);c.rotation=Vector3.ZERO;c.size=.39
 for i in range(3):await RenderingServer.frame_post_draw
 for test in [["face0",0,0.],["face50",50,0.],["face100",100,0.],["blink65",50,.65]]:
  st.state.lips=test[1];st.state.nose=test[1];st.morphs.apply(st.state,st.rig)
  st.expression.material.set_shader_parameter("look",Vector4(0,0,test[2],0))
  for i in 2:await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(path+"/"+test[0]+".png")
 # A force applied through the same production hair spring+guide shader:
 # fixed turn and windless 90 Hz physics; simulation time identical in both builds.
 st.state.lips=50;st.state.nose=42;st.apply()
 st.expression.material.set_shader_parameter("look",Vector4.ZERO)
 st.spin=PI+.43;st.angle=st.spin;st.pivot.rotation.y=st.spin
 c.position=Vector3(0,1.46,2);c.size=.64
 st.hair_motion.ready=false
 for i in 18:st.hair_motion.update(st.rig,st.spin-.40+.40*smoothstep(0.,18.,i),1./60.)
 for i in 2:await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/hair.png")
 # Inspect, don't remodel, the actual relaxed hand/cast fingernails at close range.
 st.spin=.20;st.angle=.20;st.pivot.rotation.y=.20
 var rig:Skeleton3D=st.rig
 var wrist=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Hand.L")).origin
 var tip=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Middle3.L")).origin
 var center:Vector3=wrist.lerp(tip,.64)
 c.size=.192;c.position=center+Vector3(.34,.10,.21);c.look_at(center)
 for i in 2:await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/hand.png")

 st.free();quit()
