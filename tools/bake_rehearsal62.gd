extends SceneTree
# Original material textures remain external; the resource embeds only fitted meshes/material descriptions.
func _initialize():call_deferred("run")
func run():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 var r=stage.rehearsal62
 var meshes=r.bake(stage)
 if meshes.size()!=r.PARTS.size():stage.free();quit(1);return
 var lib=MeshLibrary.new()
 for i in r.PARTS.size():
  var id=r.PARTS[i]
  lib.create_item(i);lib.set_item_name(i,id);lib.set_item_mesh(i,meshes[id])
 var err=ResourceSaver.save(lib,r.FITTED,ResourceSaver.FLAG_COMPRESS)
 print("REHEARSAL62_BAKE ",error_string(err))
 stage.free()
 quit(0 if err==OK else 1)
