extends SceneTree
var out=OS.get_environment("OUT")
func _initialize():run.call_deferred()
func shot(label:String):
 for i in 3:await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 print(label," ",img.get_size()," ",img.get_pixel(img.get_width()/2,img.get_height()/2))
 img.save_png(out+"/"+label+".png")
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 var session=w.career_game.audio_session
 session.title._button.pressed.emit()
 w.set_process(false)
 w.graphics.select_preset(3,false)
 w.expression.rng.seed=64
 w.expression.blink_wait=3.
 w.angle=0.
 w.spin=0.
 w.state.hue=2
 w.state.vest=1
 w.state.denims=1
 w.apply()
 w.panel.root.hide()
 w.target=.52
 for i in 30:w.animate(1./30.)
 w.camera.position=Vector3(.048,1.43,6)
 w.camera.size=.665
 w.camera.rotation=Vector3.ZERO
 await shot("one")
 w.panel.root.show()
 w.panel.navigate(0)
 for i in 30:w.animate(1./30.)
 await shot("studio")
 w.career_game.confirm_creation()
 for i in 2:await process_frame
 var dlg=w.career_game.start_dialog
 dlg.find_child("SandboxMode",true,false).pressed.emit()
 dlg.confirmed.emit()
 for i in 6:await physics_frame
 var r=w.roam
 r.set_physics_process(false)
 r.hud.hide()
 r.yaw=r.facing+.32
 r.update_camera(0.,true)
 assert(r.cam.environment.ssao_enabled==w.graphics.forward)
 assert(r.cam.environment.ssil_enabled==w.graphics.forward)
 assert(r.cam.environment.glow_enabled==w.graphics.forward)
 await shot("day")
 r._clock_now=Vector3(0.,0.,1.)
 r.day_tint=1.
 r.sunset_weight54=0.
 r.evening=true
 r.period54=2
 r.apply_daylight(0.)
 await shot("night")
 w.graphics.open()
 await shot("settings")
 print("SCENES DONE ",RenderingServer.get_current_rendering_method())
 quit()
