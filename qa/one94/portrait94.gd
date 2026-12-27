extends SceneTree
var out=OS.get_environment("OUT")
var w
var mode=OS.get_environment("SUITE")
func _initialize():run.call_deferred()
func shot(label:String,y:float=0.,size:float=0.,x:float=0.):
 if size>0.:
  w.camera.position=Vector3(x,y,6)
  w.camera.size=size
  w.camera.rotation=Vector3.ZERO
 for i in 3:await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 var code=img.save_png(out+"/"+label+".png")
 print(label," ",img.get_size()," ",code," draws ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
func dress(hair:int,hue:int,skin:int,eye:int,vest:int,pants:int,angle:float,jacket=false):
 w.spin=angle
 w.angle=angle
 w.state.merge({"hair":hair,"hue":hue,"skin":skin,"eye":eye,"vest":vest,"denims":pants,"rider":jacket},true)
 w.apply()
 for i in 30:w.animate(1./30.)
 w.expression.material.set_shader_parameter("look",Vector4.ZERO)
func run():
 w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.career_game.audio_session.title._button.pressed.emit()
 w.set_process(false)
 w.graphics.select_preset(3,false)
 w.expression.rng.seed=64
 w.expression.blink_wait=30.
 w.expression.look_wait=30.
 w.expression.next_mood=30.
 w.panel.root.hide()
 w.target=.52
 print("RENDER ",RenderingServer.get_current_rendering_method()," ",RenderingServer.get_rendering_device()!=null)
 dress(0,2,0,0,1,1,0.)
 await shot("one",1.43,.665,.048)
 await shot("face",1.55,.338)
 await shot("eye",1.554,.121,.026)
 if mode=="detail":
  RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED)
  await shot("nodiffusion",1.55,.338)
  w.graphics.select_preset(2,false)
  await shot("high",1.55,.338)
  for i in [0,1,3]:
   w.graphics.select_preset(i,false)
   await shot("profile"+str(i),1.43,.665,.048)
  for v in [Vector4(-4.,-1.,0.,0.),Vector4(4.,1.,.50,0.),Vector4(0.,0.,.77,0.)]:
   w.expression.material.set_shader_parameter("look",v)
   await shot("look"+str(roundi(v.z*100.)),1.55,.235)
 if mode!="quick":
  w.expression.material.set_shader_parameter("look",Vector4(1.,-.6,.99,0.))
  await shot("blink",1.55,.26)
  w.expression.material.set_shader_parameter("look",Vector4.ZERO)
  await shot("weave",1.103,.45)
  dress(3,0,1,2,4,1,-.60)
  await shot("waves",1.49,.50,-.032)
  dress(2,5,4,3,1,1,.45,true)
  await shot("leather",1.337,.908,.005)
  dress(1,3,5,1,3,2,.08)
  await shot("ponytail",1.414,.676)
  dress(4,1,2,2,2,2,-.18)
  await shot("knot",1.384,.755)
  dress(0,2,0,0,1,1,0.)
  w.panel.root.show()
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
  await shot("day")
  r._clock_now=Vector3(0.,0.,1.)
  r.day_tint=1.
  r.sunset_weight54=0.
  r.evening=true
  r.period54=2
  r.apply_daylight(0.)
  await shot("night")
 print("SCENES DONE ",RenderingServer.get_current_rendering_method())
 quit()
