extends SceneTree
func _initialize():
 var o=load("res://data/one95.scn").instantiate()
 var body=o.find_child("body",true,false)
 print("body transform ",body.transform," skel ",body.skeleton," skin ",body.skin.get_bind_count())
 for i in body.skin.get_bind_count():
  print(i," ",body.skin.get_bind_name(i)," ",body.skin.get_bind_bone(i))
 print("body arr format: ",body.mesh.surface_get_format(0)," arrays ",body.mesh.surface_get_arrays(0)[0].size())
 var ar=body.mesh.surface_get_arrays(0)
 print("body vert ",ar[Mesh.ARRAY_VERTEX][0]," weights ",ar[Mesh.ARRAY_WEIGHTS].slice(0,4)," ids ",ar[Mesh.ARRAY_BONES].slice(0,4))
 o.free()
 quit()
