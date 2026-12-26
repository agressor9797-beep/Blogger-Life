extends SceneTree
# Replay against either source root with a fresh XDG_DATA_HOME and the exact same Godot.
const KEYS=["Haze","Muse","Stride","Noir","Rider","Jade","Cloud","Jeans","Court","Riviera","Iris","Luna","Satin","IrisTucked","SatinTucked","tennisdress","sportbra","sunvisor"]
func _initialize():call_deferred("run")
func run():
 var node=load("res://studio.tscn").instantiate()
 var want_hash="--mesh-hashes" in OS.get_cmdline_user_args()
 var t=Time.get_ticks_usec()
 root.add_child(node)
 var ready=Time.get_ticks_usec()-t
 var digests={}
 if want_hash:
  for id in KEYS:
   var mesh:ArrayMesh
   if id.ends_with("Tucked"):mesh=node.parts[id.trim_suffix("Tucked")].get_meta("tucked_mesh")
   elif id in ["Iris","Satin"]:mesh=node.parts[id].get_meta("free_mesh")
   else:mesh=node.parts[id].mesh
   var h=HashingContext.new();h.start(HashingContext.HASH_SHA256)
   for i in mesh.get_blend_shape_count():h.update(str(mesh.get_blend_shape_name(i)).to_utf8_buffer())
   for surface in mesh.get("_surfaces"):
    for key in ["format","primitive","vertex_data","vertex_count","attribute_data","skin_data","index_data","index_count","blend_shapes","lods","aabb","bone_aabbs","uv_scale"]:
     if surface.has(key):h.update(var_to_bytes(surface[key]))
   digests[id]=h.finish().hex_encode()
 print("LEGACY63_TEST ",JSON.stringify({"ready_us":ready,"meshes":digests}))
 node.free();quit()
