extends SceneTree
# Stock glTF import (4.5.1) -> native 4-slot vertex groups for a body-only verification.
func go():
 var args=OS.get_cmdline_user_args()
 var g=GLTFDocument.new();var d=GLTFState.new()
 var err=g.append_from_file(args[0],d)
 if err!=OK:quit(3);return
 var ob=g.generate_scene(d)
 var node:MeshInstance3D=ob.find_child("body",true,false);assert(node)
 var mesh=node.mesh;var a=mesh.surface_get_arrays(0);assert(a[0].size()>20000)
 var names=[]
 var rig=node.get_node(node.skeleton)
 for i in node.skin.get_bind_count():
  var name_=node.skin.get_bind_name(i)
  if String(name_).is_empty():name_=rig.get_bone_name(node.skin.get_bind_bone(i))
  names.append(str(name_))
 print("BODY_RAW_IMPORT_OK ",a[0].size()," ",names)
 var out=args[1];DirAccess.make_dir_recursive_absolute(out)
 for field in [0,10,11]:
  var fn=["pos","","","","","","","","","","joints","weights"][field]
  var f=FileAccess.open(out.path_join(fn+".bin"),FileAccess.WRITE);f.store_buffer(a[field].to_byte_array());f.close()
 var doc={"bones":names,"vertex_count":a[0].size(),"engine":Engine.get_version_info().string,"sha256":FileAccess.get_sha256(args[0])}
 var fd=FileAccess.open(out.path_join("info.json"),FileAccess.WRITE);fd.store_string(JSON.stringify(doc));fd.close();ob.free();quit()
func _initialize():go.call_deferred()
