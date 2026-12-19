extends RefCounted

const NAMES=["Прямые","Хвост","Каре","Волны","Пучок"]
const MODELS=["Silk","Pony","Bob","Waves","Knot"]
var node:MeshInstance3D
var current=-1
var material:ShaderMaterial

func install(hair):
 node=hair
 material=node.get_surface_override_material(0)
 material.shader=preload("res://studio_hair.gdshader")
 material.set_shader_parameter("fibers",preload("res://data/studio/fiber_atlas.png"))
 node.extra_cull_margin=.52

func select(style):
 if current==style:return
 var path="res://data/studio/"+MODELS[style]+".glb"
 var instance=load(path).instantiate()
 var lock_mesh=instance.find_children("*","MeshInstance3D",true,false)[0]
 node.mesh=lock_mesh.mesh
 node.set_surface_override_material(0,material)
 instance.free()
 current=style
