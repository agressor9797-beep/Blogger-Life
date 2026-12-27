extends SceneTree
# Tucked lining should never show through the denim in the tested window.
var out=OS.get_environment("OUT")
func _initialize():run.call_deferred()

func pixels(mat,shade):
 mat.set_shader_parameter("dye",shade)
 for i in 2:await RenderingServer.frame_post_draw
 return root.get_texture().get_image().get_region(Rect2i(135,45,590,340))

func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.career_game.audio_session.title._button.pressed.emit()
 w.set_process(false)
 w.graphics.select_preset(2,false)
 w.expression.rng.seed=64
 w.expression.blink_wait=30.
 w.panel.root.hide()
 w.target=.52
 w.angle=0.
 w.spin=0.
 w.state.merge({"vest":1,"denims":1,"hue":2,"satin_bottom":false},true)
 w.apply()
 var mat=w.parts.Iris.material_override
 var before=ProjectSettings.get_setting("application/config/version")=="0.9.54-forward93"
 for size in [-1,0,50,100]:
  if size>=0:
   for key in ["weight","waist","hip","legs","muscle"]:w.state[key]=size
   w.apply()
  for i in 30:w.animate(1./30.)
  w.camera.position=Vector3(0, .935,6.)
  w.camera.size=.39
  w.camera.rotation=Vector3.ZERO
  var a=await pixels(mat,Color.RED)
  var b=await pixels(mat,Color.GREEN)
  var n=0
  for x in a.get_width():
   for y in a.get_height():
    var d=a.get_pixel(x,y)-b.get_pixel(x,y)
    if d.r>.075 and d.g<-.075:n+=1
  print("Riviera frame ",size," visible lining pixels ",n)
  if n>0:
   a.save_png(out+"/fit"+str(size)+".png")
   b.save_png(out+"/green"+str(size)+".png")
 if not before:
  for i in range(6):
   w.state.denims=i
   w.apply()
   if (mat.get_shader_parameter("tuck94")>0.)!=(i==1):
    push_error("Lining adjustment active for wrong garment.")
    quit(1)
    return
 print("FIT DONE")
 quit()
