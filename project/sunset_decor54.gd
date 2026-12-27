extends RefCounted
## Purely static #54 first-view dressing. Retains the pinboard, camera, interaction
## proxies and original fitted joinery; adds models only where there is free surface.
const DRESSING := preload("res://data/sunset54/set_dressing54.glb")

static func install(room: Node3D) -> Node3D:
	var previous := room.get_node_or_null("Sunset54SetDressing") as Node3D
	if previous:
		return previous
	var dress := DRESSING.instantiate() as Node3D
	dress.name = "Sunset54SetDressing"
	room.add_child(dress)
	for part in dress.find_children("*", "MeshInstance3D", true, false):
		var mesh_part := part as MeshInstance3D
		mesh_part.add_to_group("sunset54_decor")
		mesh_part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dress
