extends SceneTree
# Bake input from the actual Godot room rather than an approximation or an image.
func _init() -> void: call_deferred("_dump")

func _dump() -> void:
	var room=load("res://thirdperson_room.gd").new()
	root.add_child(room)
	await process_frame
	var args=OS.get_cmdline_user_args()
	var out=FileAccess.open(args[0], FileAccess.WRITE)
	if not out: quit(1);return
	var ntri:=0
	var meshes:=0
	for child in room.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=child
		if not mi.visible or mi.mesh==null or "CourtyardOutsideWindows" in str(mi.get_path()) or "City54" in str(mi.get_path()): continue
		var b:AABB=mi.global_transform*mi.get_aabb()
		if b.end.z< -2.40 or b.position.z>4.1:continue
		meshes+=1
		for surf in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh and mi.mesh.surface_get_primitive_type(surf)!=Mesh.PRIMITIVE_TRIANGLES:continue
			var a=mi.mesh.surface_get_arrays(surf)
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var uv:PackedVector2Array=PackedVector2Array() if a[Mesh.ARRAY_TEX_UV]==null else a[Mesh.ARRAY_TEX_UV]
			var idx:PackedInt32Array=PackedInt32Array() if a[Mesh.ARRAY_INDEX]==null else a[Mesh.ARRAY_INDEX]
			var pts:=PackedVector3Array()
			for i in range(0, v.size() if idx.is_empty() else idx.size(),3):
				var i0=i if idx.is_empty() else idx[i]
				var i1=i+1 if idx.is_empty() else idx[i+1]
				var i2=i+2 if idx.is_empty() else idx[i+2]
				var p=mi.global_transform*v[i0];var q=mi.global_transform*v[i1];var r=mi.global_transform*v[i2]
				# Source pane/backdrop is discarded by apartment46_finish.gdshader.
				if not uv.is_empty() and roundi(uv[i0].x)==4 and maxf(p.z,maxf(q.z,r.z))< -2.289:continue
				pts.append(p);pts.append(q);pts.append(r)
			out.store_buffer(pts.to_byte_array())
			ntri+=pts.size()/3
	out.close()
	print("SUN_BAKE_MESHES ",meshes," TRIS ",ntri)
	room.free()
	quit()
