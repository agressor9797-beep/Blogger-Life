extends SceneTree
# Independent offline imported-rig QA: raw capture is applied to actual
# One Skeleton3D before gameplay contact correction. No movement synthesis.
const CLIPS=["idle","walk01","walk02","walk03","walk04","walk05","walk_start","walk_stop","run01","run02","run_start","run_stop","run_to_walk","turn_left45","turn_right45","turn_left90","turn_right90","turn_left180","turn_right180"]
const side=[".L",".R"]
func _initialize():
	call_deferred("probe")
func vec(v):
	return Vector3(v[0],v[1],v[2])
func probe():
	var node=load("res://data/one.glb").instantiate()
	root.add_child(node)
	await process_frame
	var rigs=node.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1:
		printerr("FAIL missing One rig: ",rigs.size())
		quit(2)
		return
	var rig:Skeleton3D=rigs[0]
	var hip:int=rig.find_bone("Hips")
	var original_hip:=rig.get_bone_rest(hip).origin
	var base:=OS.get_environment("ATELIER_MOCAP48_PATH")
	var failed=0
	var result={}
	for name in CLIPS:
		var filepath=base.path_join(name+".json") if not base.is_empty() else "res://data/mocap48/"+name+".json"
		var j=JSON.parse_string(FileAccess.get_file_as_string(filepath))
		if j==null:
			failed+=1
			printerr("FAIL missing ",name)
			continue
		var ids=[]
		for n in j.bones:
			var id:int=rig.find_bone(n)
			if id<0:
				failed+=1
				printerr("FAIL rig joint absent ",n)
			ids.append(id)
		var clipmax=0.
		var max_seam_angle=0.
		var mins=[180.,180.]
		var maxs=[0.,0.]
		var wrist_vol=[AABB(),AABB()]
		var pelvis_y=[INF,-INF]
		var samples:int=j.rot.size()
		for fr in samples:
			var row:Array=j.rot[fr]
			for i in ids.size():
				var q:=Quaternion(row[i][0],row[i][1],row[i][2],row[i][3])
				if ids[i]<0 or absf(q.length()-1.)>.0001 or not q.is_finite():
					failed+=1
					continue
				rig.set_bone_pose_rotation(ids[i],q.normalized())
				if fr>0:
					var v0=j.rot[fr-1][i]
					var q0=Quaternion(v0[0],v0[1],v0[2],v0[3]).normalized()
					clipmax=maxf(clipmax,rad_to_deg(q0.angle_to(q.normalized())))
					if fr==samples-1 and j.loop:
						v0=j.rot[0][i]
						q0=Quaternion(v0[0],v0[1],v0[2],v0[3]).normalized()
						max_seam_angle=maxf(max_seam_angle,rad_to_deg(q0.angle_to(q.normalized())))
			rig.set_bone_pose_position(hip,original_hip+vec(j.hip[fr]))
			rig.force_update_all_bone_transforms()
			var w0=rig.get_bone_global_pose(hip).origin
			pelvis_y=[minf(pelvis_y[0],w0.y),maxf(pelvis_y[1],w0.y)]
			for s in 2:
				var t=rig.get_bone_global_pose(rig.find_bone("Thigh"+side[s])).origin
				var k=rig.get_bone_global_pose(rig.find_bone("Shin"+side[s])).origin
				var f=rig.get_bone_global_pose(rig.find_bone("Foot"+side[s])).origin
				var p=rig.get_bone_global_pose(rig.find_bone("Hand"+side[s])).origin
				if not t.is_finite() or not k.is_finite() or not f.is_finite() or not p.is_finite():
					failed+=1
					printerr("FAIL non-finite skeletal solution ",name)
				var d=rad_to_deg((k-t).angle_to(f-k))
				mins[s]=minf(mins[s],d);maxs[s]=maxf(maxs[s],d)
				wrist_vol[s]=AABB(p-w0,Vector3.ZERO) if fr==0 else wrist_vol[s].expand(p-w0)
		if name.begins_with("walk0") and (max_seam_angle>33. or minf(maxs[0],maxs[1])<34. or maxf(maxs[0],maxs[1])>95.):
			failed+=1
			printerr("FAIL implausible raw walk kinematics ",name)
		result[name]={"processed_frames":samples,"bone_count":ids.size(),"max_quat_change_deg":clipmax,"loop_seam_quat_change_deg":max_seam_angle,"knee_min_deg":mins,"knee_max_deg":maxs,"pelvis_span_mm":(pelvis_y[1]-pelvis_y[0])*1000,"wrist_fore_aft_mm":[wrist_vol[0].size.z*1000,wrist_vol[1].size.z*1000]}
	print("PROBE_BANK48 ",JSON.stringify(result))
	print("RESULT ",("PASS" if failed==0 else "FAIL")," failed=",failed)
	quit(0 if failed==0 else 1)
