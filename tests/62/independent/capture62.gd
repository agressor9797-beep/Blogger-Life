extends SceneTree
var w;var g;var r
var proof:=OS.get_environment('ATELIER_QA62_PROOF')
func _initialize():
 RenderingServer.render_loop_enabled=false
 run.call_deferred()
func ticks(n):for i in n:await physics_frame
func snap(name):
 for i in 3:
  RenderingServer.force_draw(false,0.016);await process_frame
 var img=root.get_texture().get_image();print('FRAME ',name,' ',img.get_size(),' save=',img.save_png(proof.path_join(name+'.png')))
func run():
 w=load("res://studio.tscn").instantiate();root.add_child(w);await ticks(6);g=w.career_game
 if not g.is_created():printerr('Missing integrated QA profile');quit(2);return
 g.audio_session.title.play_requested.emit();await ticks(20);r=g.roam
 if not r or not w.state.rehearsal62 or not w.parts.RehearsalTop.is_visible_in_tree():printerr('Wardrobe not wearing set');quit(2);return
 print('ACTOR ',r.body.position,' ',r.facing)
 w.state.hair=4;w.apply() # Test profile only: in-game Пучок clears the straps on the back.
 w.graphics.select_preset(2,false);w.graphics.set_option('scale',1.0);print('Real high preset, fixed scale=',root.scaling_3d_scale)
 r.body.position=Vector3(0,0,0);r.facing=PI;r.orbit_distance=2.32;r.pitch=.08;r.yaw=0.;await ticks(32);await snap('04-godot-back')
 r.yaw=.20;r.pitch=.09;r.orbit_distance=1.35;await ticks(30);await snap('07-godot-strap-detail');r.orbit_distance=2.32
 r.yaw=2.82;await ticks(50);await snap('05-godot-front')
 r.yaw=2.10;await ticks(40);await snap('06-godot-side')
 g.audio_session.director.shutdown();w.queue_free();w=null;await ticks(20);quit()
