extends RefCounted
# Map physical GLB material names, not garment slots or user colours.
# 0 stock / 1 mesh knit / 2 microporous sole / 3 suede / 4 polished leather /
# 5 brushed hardware / 6 edge binding & thread / 7 jade / 8 twill / 9 rib.
const UV_METRES=preload("res://data/fabric_pbr/uv_metres.json")
const TILES=[
 preload("res://data/fabric_pbr/loop_knit.png"),preload("res://data/fabric_pbr/closed_cell.png"),
 preload("res://data/fabric_pbr/brushed_nap.png"),preload("res://data/fabric_pbr/cord_rib.png"),
 preload("res://data/fabric_pbr/twill.png")]
static func style(item:String,surface:String)->int:
 # The independent undergarment remake owns its own materials.
 if item in ["Iris","Luna"]:return 0
 if surface in ["Mesh knit","Blue canvas","Melange","Cloud cotton"]:return 1
 if surface=="Foam":return 2
 if surface=="Suede":return 3
 if surface=="Porcelain leather" or surface.begins_with("03 |") or surface.begins_with("04 |"):return 4
 if surface in ["Brushed nickel","Champagne"]:return 5
 if surface in ["Sand thread","Mint binding","Welts","Piping"]:return 6
 if surface=="Jade":return 7
 if surface in ["Stretch denim","Twill","Indigo"] or surface.begins_with("02 |"):return 8
 if surface=="01 | Noir rib":return 9
 return 0
static func bind(mat:ShaderMaterial,item:String,surface:String):
 var p:=style(item,surface)
 mat.set_shader_parameter("cloth_profile",p)
 mat.set_shader_parameter("swatch",TILES[1 if p==2 else 2 if p in [3,5] else 3 if p in [6,9] else 4 if p==8 else 0])
 var dims:Array=UV_METRES.data.get(item,{}).get(surface,[.2,.2])
 # About 2 mm of visible knit; fine 3:1 twill / foam have shorter repeats.
 var period:float=.048 if p in [1,9] else (.028 if p==8 else .037)
 mat.set_shader_parameter("material_scale",Vector2(dims[0],dims[1])/period)
