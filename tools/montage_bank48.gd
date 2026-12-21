extends SceneTree
# Diagnostic capture of five authentic cycles on the One's studio wardrobe.
# Raw retarget, before runtime contact correction. Same fixed side camera.
func _initialize():call_deferred("go")
func go():
	root.size=Vector2i(640,450)
	var stage=load("res://studio.tscn").instantiate()
	root.add_child(stage)
	for q in 3:await process_frame
	stage.set_process(false)
	stage.panel.root.hide()
	stage.state.foot=4
	stage.apply()
	stage.camera.make_current()
	stage.camera.size=2.05
	stage.camera.position=Vector3(5.,1.32,.68)
	stage.camera.look_at(Vector3(0,.92,0),Vector3.UP)
	stage.pivot.rotation=Vector3.ZERO
	for n in range(1,6):
		var id="walk0"+str(n)
		var clip=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("ATELIER_MOCAP48_PATH").path_join(id+".json")))
		var hips_id=stage.rig.find_bone("Hips")
		for pose in [0,1,2,3]:
			var frame=roundi(float(clip.half)*(float(pose)*.25))
			var row:Array=clip.rot[frame]
			for i in clip.bones.size():
				var j=stage.rig.find_bone(clip.bones[i])
				stage.rig.set_bone_pose_rotation(j,Quaternion(row[i][0],row[i][1],row[i][2],row[i][3]).normalized())
			var h=clip.hip[frame]
			stage.rig.set_bone_pose_position(hips_id,stage.rig.get_bone_rest(hips_id).origin+Vector3(h[0],h[1],h[2]))
			stage.rig.force_update_all_bone_transforms()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var out=root.get_texture().get_image().save_png(OS.get_environment("ATELIER_MOCAP48_FRAMES").path_join(id+"_"+str(pose)+".png"))
			if out!=OK:printerr("FAIL writing ",id," ",pose);quit(2);return
	print("MONTAGE_PASS 20 frames")
	quit(0)
