extends SceneTree
# Real asset thumbnails. Render the same pieces from jewelry.gd without One.
func _initialize():call_deferred("run")
func run():
 var out=OS.get_environment("LOOKBOOK_ICONS")
 if out=="":quit(2);return
 var stage=Node3D.new()
 root.add_child(stage)
 var sk=Skeleton3D.new()
 stage.add_child(sk)
 for key in ["Chest","Hand.R"]:
  sk.add_bone(key)
  sk.set_bone_rest(sk.find_bone(key),Transform3D.IDENTITY)
 var cam=Camera3D.new()
 stage.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("263744");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color.WHITE;env.ambient_light_energy=.7
 cam.environment=env
 for v in [Vector3(3,4,3),Vector3(-3,1,2),Vector3(-2,3,-4)]:
  var l=DirectionalLight3D.new();stage.add_child(l);l.position=v;l.look_at(Vector3.ZERO);l.light_energy=1.1
 for key in ["chain","cuff"]:
  var item=load("res://jewelry.gd").new()
  item.call(key,sk)
  await process_frame
  var bounds=AABB()
  var first=true
  for mesh in item.find_children("*","MeshInstance3D",false,false):
   var b=mesh.global_transform*mesh.mesh.get_aabb()
   bounds=b if first else bounds.merge(b)
   first=false
  var origin=bounds.get_center()
  cam.size=maxf(bounds.size.y,maxf(bounds.size.x,bounds.size.z))*1.65
  cam.position=origin+(Vector3(.18,.30,1) if key=="chain" else Vector3(-.74,.5,.85))
  cam.look_at(origin)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var img=root.get_texture().get_image()
  img.resize(192,192,Image.INTERPOLATE_LANCZOS)
  assert(img.save_png(out+"/"+key+".png")==OK)
  item.free()
 print("PASS two actual accessory thumbnails")
 quit()
