extends Node3D
## Original Blender-authored low-poly skyline + curved cloudbank, both behind the real two window portals.
## Disable the original #53 CourtyardOutsideWindows at the same .5 threshold in the room director.
const MODEL := preload("res://data/sunset_city54/embankment54.glb")
const CITY_SHADER := preload("res://data/sunset_city54/embankment.gdshader")
const SKY_SHADER := preload("res://data/sunset_city54/clouds.gdshader")
const CITY_ATLAS := preload("res://data/sunset_city54/facades.jpg")
const SKY_PAINT := preload("res://data/sunset_city54/cloudbanks.jpg")
const SWAP := .50
var _city := ShaderMaterial.new()
var _sky := ShaderMaterial.new()
var _cycle56:=false
var _weight := 1.
func cycle56(dawn:float,night:float)->void:
	_cycle56=true
	_city.set_shader_parameter("cycle56",true)
	_city.set_shader_parameter("night56",night)
	_sky.set_shader_parameter("cycle56",true)
	_sky.set_shader_parameter("night56",night)
	_sky.set_shader_parameter("dawn56",dawn)
var _in_portal := true

func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	_city.shader=CITY_SHADER
	_city.set_shader_parameter("facades",CITY_ATLAS)
	_sky.shader=SKY_SHADER
	_sky.set_shader_parameter("clouds",SKY_PAINT)
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		part.material_override=_sky if String(part.name).begins_with("Cloudbank") else _city
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	set_sunset_weight(_weight)

func set_sunset_weight(value: float) -> void:
	_weight=clampf(value,0.,1.)
	if _city.shader!=null:
		_city.set_shader_parameter("sunset_weight",_weight)
		_sky.set_shader_parameter("sunset_weight",_weight)
	visible = _in_portal and (_cycle56 or _weight>=SWAP)

func set_portal_visible(enabled: bool) -> void:
	_in_portal=enabled
	visible=enabled and (_cycle56 or _weight>=SWAP)
