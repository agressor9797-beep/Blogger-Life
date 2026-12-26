extends RefCounted
# MakeHuman2 / punkduck, CC BY 3.0. See BATCH1-CREDITS.txt.
# Explicit dependencies are also carried by Android export.
const FABRIC=preload("res://batch_fabric.gdshader")
const MAPS={
 "tennisdress":[preload("res://data/batch1/tennisdress_base.png"),preload("res://data/batch1/tennisdress_normal.png"),preload("res://data/batch1/tennisdress_mask.png")],
 "sportbra":[preload("res://data/batch1/sportbra_base.png"),preload("res://data/batch1/sportbra_normal.png"),preload("res://data/batch1/sportbra_mask.png")],
 "sunvisor":[preload("res://data/batch1/sunvisor_base.png"),preload("res://data/batch1/sunvisor_normal.png"),preload("res://data/batch1/sunvisor_mask.png")]
}
const PAIRS={"tennisdress":["f0e8d9","254e59"],"sportbra":["cc665b","282c39"],"sunvisor":["ede9dd","aa4c60"]}
static func defaults(id:String)->Array:
 var p:Array=PAIRS.get(id,["ffffff","808080"])
 return [Color(p[0]),Color(p[1])]
static func make(id:String)->ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=FABRIC
 var t:Array=MAPS[id]
 m.set_shader_parameter("base_map",t[0])
 m.set_shader_parameter("normal_map",t[1])
 m.set_shader_parameter("mask_map",t[2])
 var c=defaults(id)
 m.set_shader_parameter("main_color",c[0])
 m.set_shader_parameter("trim_color",c[1])
 return m
