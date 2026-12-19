extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 scene.panel.campus()
 scene.panel.hide()
 for i in 7:
  scene.state.foot=maxi(0,i-2)
  scene.apply()
  scene.time=i*3.
  scene.angle=[-.38,1.52,.1,-.55,.38,.7,.38][i]
  scene.spin=scene.angle
  for j in 10:scene.animate(1./30.)
  scene.camera.position=Vector3(0,1. if i==2 else .38,1.)
  scene.camera.look_at(Vector3(0,.09,0))
  scene.camera.size=.36
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var img=root.get_texture().get_image()
  img.get_region(Rect2(280,0,720,720)).save_png("/tmp/feet%d.png"%i)
 quit()
