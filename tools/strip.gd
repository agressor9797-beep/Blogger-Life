extends SceneTree
func _initialize():
 var one=load("res://data/one.glb").instantiate()
 for node in one.find_children("*","MeshInstance3D",true,false):
  print(node.name)
  for i in node.mesh.get_surface_count():
   var mat=node.mesh.surface_get_material(i)
   if mat is StandardMaterial3D:
    for m in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
     if m:print(m.resource_path)
  if node.name not in ["hair","body","mouth","Fingernails"]:node.free()
 var out=PackedScene.new()
 print(out.pack(one))
 print(ResourceSaver.save(out,OS.get_environment("D")+"/mod/data/one95.scn",ResourceSaver.FLAG_COMPRESS))
 one.free()
 quit()
