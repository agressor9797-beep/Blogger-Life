extends SceneTree
# Bake the exact runtime-generated rest/bind/morph arrays; no simplification/retargeting.
# Usage: --headless --path project -s ../tools/bake_legacy63.gd -- --bake-legacy63 --legacy55
# The source rig/garment tools remain intact. Always rebake after a body morph/kit change.
const KEYS=["Haze","Muse","Stride","Noir","Rider","Jade","Cloud","Jeans","Court","Riviera","Iris","Luna","Satin","IrisTucked","SatinTucked","tennisdress","sportbra","sunvisor"]
func _initialize():call_deferred("run")
func run():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 var bad=[]
 for id in KEYS:
  var source:ArrayMesh
  if id.ends_with("Tucked"):source=stage.parts[id.trim_suffix("Tucked")].get_meta("tucked_mesh")
  elif id in ["Iris","Satin"]:source=stage.parts[id].get_meta("free_mesh")
  else:source=stage.parts[id].mesh
  var path="res://data/fitted63/"+id+".res"
  for i in source.get_surface_count():source.surface_set_material(i,null)
  var err=ResourceSaver.save(source,path,ResourceSaver.FLAG_COMPRESS)
  if err!=OK:bad.append([id,error_string(err)]);continue
  var loaded=ResourceLoader.load(path,"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
  if !loaded or loaded.get_surface_count()!=source.get_surface_count() or loaded.get_blend_shape_count()!=source.get_blend_shape_count():bad.append([id,"counts"]);continue
  # Compare opaque Godot packed vertex, index, bones/weights, UV, normal and blend data (same engine).
  for j in source.get_surface_count():
   var a=source.get("_surfaces")[j];var b=loaded.get("_surfaces")[j]
   for key in a:
    if key!="material" and a[key]!=b.get(key):bad.append([id,key])
  for j in source.get_blend_shape_count():
   if loaded.get_blend_shape_name(j)!=source.get_blend_shape_name(j):bad.append([id,"morph_name"])
 print("BAKE63 verified raw surfaces and morphs for ",KEYS.size()," garments/variants; failures=",bad)
 stage.free();quit(int(not bad.is_empty()))
