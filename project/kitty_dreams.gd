extends RefCounted
## Purchased three-piece Kitty Dreams overlay. Only fitted meshes ship to the runtime loader.
## Apply/equip never mutates the selected legacy layers, player balances, One's skeleton or save.
const IDS = ["KittySweatshirt", "KittyPants", "KittySlippers"]
const COVERED = ["Luna","Iris","Satin","Noir","shirt","shorts","sneakers","Haze","Muse","Contour","Stride","Cloud","Jeans","Court","Riviera","Rider","Jade","tennisdress","sportbra","PinkCozyHoodie","RehearsalTop","RehearsalLeggings","RehearsalShoes"]
const SOLES=preload("res://sole_profiles.gd")
var requested:Dictionary={}
var installed:=false
var attempted:=false
var bound:=false

func _path(id:String)->String:
 return "res://data/kitty/"+id+".res"

func prefetch():
 if installed or attempted:return
 # No creation of hidden meshes or permanent morph bindings when opening a store.
 for id:String in IDS:
  if not requested.has(id):
   var path:=_path(id)
   if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path,"ArrayMesh",false)==OK:
    requested[id]=true

func is_active(stage)->bool:
 return installed and bool(stage.state.get("kittydreams",false)) and not stage.towel_visible

func _install(stage)->bool:
 attempted=true
 var meshes:Array[ArrayMesh]=[]
 # Validate the set first: a partial data package must not replace the previous outfit.
 for i in IDS.size():
  var id:String=IDS[i];var path:=_path(id);var mesh:ArrayMesh
  if requested.has(id):
   mesh=ResourceLoader.load_threaded_get(path) as ArrayMesh
   requested.erase(id)
  if mesh==null and ResourceLoader.exists(path):mesh=load(path) as ArrayMesh
  if mesh==null or mesh.get_surface_count()<1:return false
  if i<2:
   if mesh.get_blend_shape_count()!=stage.morphs.body_keys.size():return false
   for k in stage.morphs.body_keys.size():
    if String(mesh.get_blend_shape_name(k))!=String(stage.morphs.body_keys[k]):return false
  meshes.append(mesh)
 if SOLES.kind(5)!=4:return false
 var base:MeshInstance3D=stage.parts.body
 for i in IDS.size():
  var node:=MeshInstance3D.new()
  node.name=IDS[i]
  node.visible=false
  base.get_parent().add_child(node)
  node.transform=base.transform;node.skeleton=base.skeleton;node.skin=base.skin
  node.mesh=meshes[i];node.extra_cull_margin=.55
  stage.parts[IDS[i]]=node
 installed=true
 return true

func prepare(stage):
 var wanted:bool=bool(stage.state.get("kittydreams",false)) and not stage.towel_visible
 if wanted and not attempted and not _install(stage):
  push_error("Не удалось загрузить весь комплект Kitty Dreams; прежняя одежда сохранена")
 var active:=is_active(stage)
 if active==bound:return
 bound=active
 if bound:
  for id in [IDS[0],IDS[1]]:
   var p:MeshInstance3D=stage.parts[id]
   for i in stage.morphs.body_keys.size():stage.morphs.bindings.append([p,i,stage.morphs.body_keys[i]])
 else:
  var shirt:MeshInstance3D=stage.parts[IDS[0]];var pants:MeshInstance3D=stage.parts[IDS[1]]
  stage.morphs.bindings=stage.morphs.bindings.filter(func(entry):return entry[0]!=shirt and entry[0]!=pants)
 # stage.apply() now performs the regular morph pass exactly once for this set.

func dress(stage):
 if not installed:return
 var active:=is_active(stage)
 for id in IDS:stage.parts[id].visible=active
 if not active:return
 for id in COVERED:
  if stage.parts.has(id):stage.parts[id].visible=false
 stage.necklace.visible=false;stage.bracelet.visible=false
 var body:ShaderMaterial=stage.mats.body[0]
 for key in ["base_upper","base_lower","denim","long_jeans","satin_bottom","chunky","under_coat"]:
  body.set_shader_parameter(key,false)
 body.set_shader_parameter("hosiery_mode",0)
 stage.morphs.feet.material.set_shader_parameter("hosiery_mode",0)
 # The approved slippers are backless; the authored uncovered heel and ankle are real.
 # Physics uses profile 5, not the barefoot collision shape.
 stage.morphs.feet.select(true,Color(stage.tones[stage.state.skin]))
