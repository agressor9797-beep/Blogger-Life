extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 scene.panel.campus()
 scene.panel.enter_home()
 var home=scene.panel.apartment
 home.set_process(false)
 home.hud.hide()
 home.room.get_node("Bath").hide()
 home.go(3)
 for frame in 132:
  for step in 2:scene.animate(1./48.)
  var p=scene.pivot.position
  home.material.set_shader_parameter("one_position",Vector2(p.x,p.z))
  home.cam.size=2.36
  var center=Vector3(lerpf(.28,1.22,smoothstep(18.,87.,frame)),.89,-.19)
  home.cam.position=center+Vector3(.9,2.8,10.)
  home.cam.look_at(center)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("/tmp/gait32-%03d.jpg"%frame,.95)
 quit()
