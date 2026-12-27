extends SceneTree
func _initialize(): run.call_deferred()
func clean(n):
 if n is MeshInstance3D and n.mesh:
  var old=n.mesh
  var m=ArrayMesh.new()
  for i in old.get_surface_count():
   var a=old.surface_get_arrays(i)
   if a.size()!=Mesh.ARRAY_MAX: continue
   m.add_surface_from_arrays(old.surface_get_primitive_type(i),a)
   m.surface_set_material(m.get_surface_count()-1,old.surface_get_material(i))
  n.mesh=m
 for c in n.get_children(): clean(c)
func run():
 var n=load("res://data/one95.scn").instantiate()
 root.add_child(n)
 await process_frame
 clean(n)
 var d=GLTFDocument.new()
 var s=GLTFState.new()
 print("append=",d.append_from_scene(n,s))
 print("write=",d.write_to_filesystem(s, OS.get_environment("ONE_EXPORT")))
 quit()
