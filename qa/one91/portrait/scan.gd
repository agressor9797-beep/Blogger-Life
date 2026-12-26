extends SceneTree
func _initialize():run.call_deferred()
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.state.pinkcozy=true
 w.apply()
 for key in ["body","shirt","Noir","Cloud","Haze","Rider","PinkCozyHoodie","Luna","shorts"]:
  var node=w.parts.get(key)
  if node==null:print("Missing ",key);continue
  var mesh=node.mesh
  print(key," ",mesh.get_surface_count()," ",mesh.get_aabb())
  for i in mesh.get_surface_count():
   var a=mesh.surface_get_arrays(i)
   var f=FileAccess.open(OS.get_environment("OUT")+"/"+key+str(i)+".dat",FileAccess.WRITE)
   f.store_32(a[0].size())
   f.store_buffer(a[0].to_byte_array())
   f.store_buffer(a[1].to_byte_array())
   f.store_buffer(a[12].to_byte_array())
   f.close()
 w.queue_free()
 await process_frame
 quit()
