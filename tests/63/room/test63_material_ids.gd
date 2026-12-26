extends SceneTree
# Confirm the imported mesh (not just raw GLB) still contains all three IDs.
func _initialize():
	var room:PackedScene=load("res://data/atelier_room/alcove38.glb")
	var root62=room.instantiate()
	var counts={}
	for group in ["WriterDesk","WindowDressing","AlcoveBed","FittedJoinery","ArmoireTrim"]:
		var mesh=root62.get_node(group).mesh
		var found={}
		for i in mesh.get_surface_count():
			for uv in mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV]:
				var id=roundi(uv.x)
				found[id]=1+int(found.get(id,0))
		counts[group]=found
	var assert_ready:bool=counts.WriterDesk.has(71) and counts.WriterDesk.has(73) and counts.WriterDesk.has(7) and counts.WindowDressing.has(72) and counts.WindowDressing.has(73)
	for group in ["AlcoveBed","FittedJoinery","ArmoireTrim"]:
		for tag in [71,72,73]:
			assert_ready=assert_ready and not counts[group].has(tag)
	var t:Texture2D=load("res://data/atelier_room/hall_prints63.svg")
	var pixels=t.get_image()
	assert_ready=assert_ready and t.get_size()==Vector2(512,336) and pixels!=null and pixels.has_mipmaps()
	print("IMPORTED_COUNTS ",counts," atlas ",t.get_size()," mipmaps ",pixels.has_mipmaps() if pixels else false," ok ",assert_ready)
	root62.free();quit(0 if assert_ready else 1)
