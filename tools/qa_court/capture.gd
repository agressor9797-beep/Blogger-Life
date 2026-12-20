extends SceneTree
var scene
func _initialize():call_deferred("run")
func wait_picture():
 await RenderingServer.frame_post_draw
func snap(path):
 var im=root.get_texture().get_image()
 if path.ends_with(".png"):return im.save_png(path)
 return im.save_jpg(path,.94)
func run():
 var dir=OS.get_environment("B1_OUT")
 var cfg=JSON.parse_string(OS.get_environment("B1_CONFIG"))
 if not cfg is Dictionary:cfg={}
 var take=str(cfg.get("take","walk"))
 scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 await process_frame
 var panel=scene.panel
 panel.campus()
 for k in cfg.get("state",{}):scene.state[k]=cfg.state[k]
 scene.apply()
 panel.refresh()
 if panel.has_method("navigate"):panel.navigate(4)
 if take=="thumb":
  panel.root.hide()
  var id=str(cfg["item"])
  var item=scene.parts[id]
  scene.angle=0.;scene.spin=0.;scene.animate(1./60.)
  for node in scene.find_children("*","MeshInstance3D",true,false):node.visible=(node==item)
  item.show()
  var y=float(cfg.get("y",1.2))
  var camera=scene.camera
  camera.size=float(cfg.get("size",.9));camera.position=Vector3(.45,y+.24,2.);camera.look_at(Vector3(0,y,0))
  for i in 3:await RenderingServer.frame_post_draw
  assert(snap(dir+"/thumb_"+id+".jpg")==OK)
  quit()
  return
 if take=="ui":
  if "lookbook" in panel and panel.lookbook:
   panel.lookbook.open()
   panel.lookbook.set_style("sport")
   if cfg.get("pick","")!="":panel.lookbook.pick(str(cfg.pick))
  for i in 30:scene.animate(1./60.)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  assert(snap(dir+"/wardrobe-editor.png")==OK)
  quit()
  return
 panel.enter_home()
 var home=panel.apartment
 home.set_process(false);home.hud.hide()
 home.room.get_node("Bath").hide()
 home.zone=0
 if home.movement:home.movement.kill()
 var n=int(cfg.get("frames",204));var rate=int(cfg.get("fps",30))
 var results=[]
 for f in n:
  if f==int(.4*rate):home.go(int(cfg.get("destination",3)))
  if home.movement:home.movement.kill()
  for t in range(roundi(60./rate)):scene.animate(1./60.)
  var p=scene.pivot.position
  home.material.set_shader_parameter("one_position",Vector2(p.x,p.z))
  home.lamp.position=p+Vector3(.68,1.7,1.15)
  var camera=home.cam
  var center=p+Vector3(0,.94,0)
  var view=Vector3(.55,.19,1.).normalized()
  if cfg.get("side",false):view=Vector3(.8,.14,.65).normalized()
  camera.near=6.30 if cfg.get("clip_walls",false) or take=="check" else .05
  if take=="check":
   if f in [38,115]:view=Vector3(-.15,.15,-1.).normalized()
   if f in [78]:view=Vector3(1.,.18,.1).normalized()
  camera.size=float(cfg.get("size",2.05))
  camera.global_position=center+view*7.;camera.look_at(center,Vector3.UP)
  if take=="still" and f!=n-1:continue
  if take=="check" and not(f==0 or f in [14,38,78,115,150,185] or f==n-1):continue
  await RenderingServer.frame_post_draw
  if take=="still":
   assert(snap(dir+"/court-action.png")==OK)
  elif take=="check":
   if f==0 or f in [14,38,78,115,150,185] or f==n-1:assert(snap(dir+"/phase-%04d.png"%f)==OK)
  else:
   assert(snap(dir+"/%04d.jpg"%f)==OK)
   if f in [20,74,117] or f==n-1:assert(snap(dir+"/phase-%04d.png"%f)==OK)
 print("WARDROBE_CAPTURE ",take," f=",n," node=",scene.living.walk.node)
 quit()
