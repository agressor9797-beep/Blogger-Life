extends SceneTree
# Diagnostic document only: actual unmodified Godot garment/body shaders on real MoCap.
# Only the comparison camera, UI visibility, profile, render scale, stick and clock are controlled.
var w;var r
func _initialize():
 RenderingServer.render_loop_enabled=false
 run.call_deferred()
func shot(tick:int):
 var cam=Camera3D.new();root.add_child(cam)
 var pose=w.parts.body.global_transform
 var target=pose*Vector3(0.,.935,-.073)
 var eye=pose*Vector3(.048,1.02,-.88)
 cam.global_position=eye;cam.look_at(target,Vector3.UP);cam.fov=36.;cam.near=.04
 var previous=root.get_camera_3d();cam.environment=previous.environment;cam.current=true
 root.scaling_3d_scale=1.
 # Allow transforms/viewport changes to reach the render server before readback.
 w.pivot.visible=true # comparison camera is clear, so disable game-camera near-plane cull for the still only
 cam.force_update_transform()
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false,1./60.)
 print("MESH_VISIBLE ",w.parts.RehearsalLeggings.is_visible_in_tree()," CENTER ",cam.unproject_position(target))
 var file=OS.get_environment('ATELIER_PROBE_DIR').path_join('seam-%03d.png'%tick)
 var er=root.get_texture().get_image().save_png(file);print('REAL_FRAME ',tick,' ',er,' ',cam.global_position,' ',target)
 cam.current=false;previous.current=true;cam.free()
func run():
 w=load("res://studio.tscn").instantiate();root.add_child(w)
 var g=w.career_game
 for i in 3:await process_frame
 if g.audio_session:g.audio_session.title.play_requested.emit()
 for i in 3:await process_frame
 if not g.is_created():
  g.confirm_creation()
  if g.has_method("_select_start_mode"):g._select_start_mode("career")
  g._finish_creation()
 if not is_instance_valid(w.roam):g.open_world()
 if not is_instance_valid(w.roam):printerr("Wardrobe QA: failed to enter world");quit(2);return
 for i in 8:await physics_frame
 r=w.roam;r.set_physics_process(false)
 w.state.rehearsal62=true;w.state.hair=4;w.apply();r.body.position=Vector3(-.72,0,2.22)
 for node in w.find_children('*','CanvasLayer',true,false):node.visible=false
 for tick in 91:
  await physics_frame
  var moving:bool=tick>=20
  var command:Vector3=Vector3.RIGHT.rotated(Vector3.UP,-r.movement_yaw())*.8
  r.hud.stick=Vector2(command.x,command.z) if moving else Vector2.ZERO
  r._physics_process(1./60.)
  if tick in [17,47,63,88]:await shot(tick)
 if g.audio_session and g.audio_session.director:g.audio_session.director.shutdown()
 w.queue_free()
 for i in 45:await process_frame
 quit()
