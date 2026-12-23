extends SceneTree
func _initialize():
 var d=GLTFDocument.new()
 var st=GLTFState.new()
 var e=d.append_from_file("res://data/one.glb",st)
 if e!=OK:quit(1);return
 var m=d.generate_scene(st)
 var skeleton=m.find_child("Skeleton3D",true,false)
 print("BONES ",skeleton.get_bone_count())
 for q in m.find_children("*","MeshInstance3D",true,false):
  print(q.name," ",q.mesh.get_surface_count()," ",q.mesh.get_blend_shape_count()," ",q.mesh.surface_get_array_len(0))
 m.free()
 quit()
