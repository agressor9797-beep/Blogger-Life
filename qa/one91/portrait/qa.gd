extends SceneTree
func _initialize():run.call_deferred()
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.expression.rng.seed=64
 w.expression.blink_wait=3.
 w.pivot.visible=true
 for layer in w.find_children("*","CanvasLayer",true,false):layer.hide()
 w.camera.make_current()
 w.state.hue=2
 w.apply()
 var out=OS.get_environment("OUT")
 var mat=w.expression.material
 var coords=mat.get_shader_parameter("eye_uv").get_image()
 var tex=mat.get_shader_parameter("tex").get_image()
 if tex.is_compressed():tex.decompress()
 var projection=Image.create(200,80,false,Image.FORMAT_RGB8)
 for x in 200:
  for y in 80:
   var uv=coords.get_pixel(x,y)
   projection.set_pixel(x,79-y,tex.get_pixel(clampi(int(uv.r*tex.get_width()),0,tex.get_width()-1),clampi(int(uv.g*tex.get_height()),0,tex.get_height()-1)))
 projection.save_png(out+"/uv.png")
 w.time=0
 w.angle=0
 w.spin=0
 for i in 25:w.animate(1./30.)
 print("POSE ",w.pivot.position," ",w.pivot.scale," ",w.state.eye," ",w.state.skin," ",w.state.vest)
 for shot in OS.get_environment("LOOKS").split(","):
  w.state.skin=3 if shot=="deep" else 0
  w.state.eye=3 if shot=="blue" else 0
  w.state.hair=4 if shot=="bun" else 0
  w.state.pinkcozy=shot=="pink"
  w.apply()
  w.animate(0.)
  mat.set_shader_parameter("look",Vector4(2. if shot=="blue" else 0.,0.,1. if shot=="blink" else (.5 if shot=="half" else 0.),0.))
  w.pivot.rotation.y=.62 if shot in ["deep","side"] else 0.
  var wide=shot in ["shirt","pink","bun"]
  w.camera.position=Vector3(.048 if not wide else .045,1.34 if wide else 1.532,6)
  w.camera.size=.645 if wide else .328
  w.camera.rotation=Vector3.ZERO
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  print("FRAME ",shot," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
  im.save_jpg(out+"/"+shot+".jpg",.98)
 w.queue_free()
 await process_frame
 quit()
