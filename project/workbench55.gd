extends RefCounted
## Swap one existing render batch, keeping #54 mats in other lighting modes.
## No allocated per-frame objects or new scene tree children/extra passes.
const BENCH := preload("res://data/sunset55/desk55.glb")
var target:MeshInstance3D
var old_mesh:Mesh
var new_mesh:Mesh
var old_mat:Material
var new_mat:=ShaderMaterial.new()
var currently_sunset:=false

func bind(dressing:Node3D)->void:
 target=dressing.get_node("North_Desk_Mementos") as MeshInstance3D
 old_mesh=target.mesh
 old_mat=target.material_override
 var tmp=BENCH.instantiate()
 new_mesh=(tmp.get_node("North_Desk_Mementos") as MeshInstance3D).mesh
 tmp.free()
 new_mat.shader=preload("res://workbench55.gdshader")
 new_mat.set_shader_parameter("swatches",preload("res://data/sunset54/set_dressing54_sunset_decor_atlas.png"))

func set_sunset(on:bool)->void:
 if not is_instance_valid(target) or currently_sunset==on: return
 currently_sunset=on
 target.mesh=new_mesh if on else old_mesh
 target.material_override=new_mat if on else old_mat
