extends RefCounted

const NAMES=["Серен","Хвост","Каре","Волны","Пучок"]
const MODELS=["Silk","Pony","Bob","Waves","Knot"]
var node:MeshInstance3D
var current=-1
var material:ShaderMaterial
# This is a fixed five-entry catalog, not an unbounded asset cache.
# Geometry only: no textures, scene nodes or per-avatar shader state.
var cached_meshes:Dictionary[int,Mesh]={}

func install(hair):
 node=hair
 material=node.get_surface_override_material(0)
 material.shader=preload("res://studio_hair.gdshader")
 material.set_shader_parameter("fibers",preload("res://data/studio/fiber_atlas.png"))
 node.extra_cull_margin=.52

func select(style):
 if current==style:return
 var asset:Mesh=cached_meshes.get(style)
 if asset==null:
  var path="res://data/studio/"+MODELS[style]+".glb"
  var scene:PackedScene=load(path)
  if scene==null:return
  var imported=scene.get_state()
  for i in imported.get_node_count():
   if imported.get_node_type(i)!="MeshInstance3D":continue
   for k in imported.get_node_property_count(i):
    if imported.get_node_property_name(i,k)=="mesh":
     asset=imported.get_node_property_value(i,k)
     break
   if asset!=null:break
  if asset==null:
   # Preserve compatibility if a future hairstyle contains an inherited
   # scene instead of the current single direct mesh.
   var instance=scene.instantiate()
   var meshes=instance.find_children("*","MeshInstance3D",true,false)
   if not meshes.is_empty():asset=meshes[0].mesh
   instance.free()
  if asset==null:return
  cached_meshes[style]=asset
 material.set_shader_parameter("fibers",preload("res://data/studio/Filaments.png") if style==0 else preload("res://data/studio/fiber_atlas.png"))
 node.mesh=asset
 node.set_surface_override_material(0,material)
 current=style
