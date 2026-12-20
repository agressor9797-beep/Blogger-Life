extends SceneTree
func _initialize():call_deferred("run")
func run():
 var out=OS.get_environment("B1_OUT")
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene);scene.set_process(false)
 scene.panel.root.hide()
 var camera=scene.camera
 scene.state.batch_extra="sunvisor";scene.state.batch_top="tennisdress"
 for hair in 5:
  scene.state.hair=hair;scene.apply()
  scene.animate(1./60.)
  for view in ["front","side","back"]:
   var center=Vector3(0,1.60,0)
   var camdir={"front":Vector3(0,.075,1),"side":Vector3(.91,.22,.45),"back":Vector3(.55,.1,-1)}[view]
   camera.global_position=center+camdir*3.;camera.look_at(center);camera.size=.54
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(out+"/visor-"+str(hair)+"-"+view+".jpg",.91)
 quit()
