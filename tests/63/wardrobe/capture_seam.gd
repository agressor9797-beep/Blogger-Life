extends SceneTree
var w;var r
func _initialize():run.call_deferred()
func v(q):return [q.x,q.y,q.z]
func t(q):return [v(q.basis.x),v(q.basis.y),v(q.basis.z),v(q.origin)]
func run():
 w=load("res://studio.tscn").instantiate();root.add_child(w)
 var g=w.career_game
 for i in 3:await process_frame
 if g.audio_session:g.audio_session.title.play_requested.emit()
 for i in 3:await process_frame
 if not g.is_created():
  g.confirm_creation()
  if g.has_method("_select_start_mode"):g._select_start_mode("career")
  g._finish_creation()
 if not is_instance_valid(w.roam):g.open_world()
 if not is_instance_valid(w.roam):printerr("Wardrobe QA: failed to enter world");quit(2);return
 for i in 8:await physics_frame
 r=w.roam;r.set_physics_process(false)
 var mode:=OS.get_environment('ATELIER_BODY')
 if mode=='mixed':
  for k in ['waist','weight','seatLift']:w.state[k]=0
  for k in ['seatCurve','hip','muscle','legs']:w.state[k]=100
 if mode=='reverse':
  for k in ['waist','weight','seatLift']:w.state[k]=100
  for k in ['seatCurve','hip','muscle','legs']:w.state[k]=0
 w.state.rehearsal62=true;w.apply();r.body.position=Vector3(-.72,0,2.22)
 var f=FileAccess.open(OS.get_environment("ATELIER_PROBE_DIR").path_join("probe-"+mode+".jsonl"),FileAccess.WRITE)
 for node in [w.parts.body,w.parts.RehearsalLeggings]:
  var m:Mesh=node.mesh;var a=m.surface_get_arrays(0);var V:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var I=a[Mesh.ARRAY_INDEX];var W=a[Mesh.ARRAY_WEIGHTS];var J=a[Mesh.ARRAY_BONES];var neigh={};var remap={};var pi=[];var faces=[];var poses=w.morphs.body_keys
  for i in V.size():
   var p=V[i]
   if abs(p.x)<.095 and p.z<-.015 and p.y>.78 and p.y<1.005:neigh[i]=true
  for i in range(0,I.size(),3):
   if not (neigh.has(I[i]) or neigh.has(I[i+1]) or neigh.has(I[i+2])):continue
   var face=[]
   for j in 3:
    var k=I[i+j]
    if not remap.has(k):remap[k]=pi.size();pi.append(k)
    face.append(remap[k])
   faces.append(face)
  var verts=[];var weights=[];var region=[]
  for k in pi:
   var p0=V[k];var p=p0
   var ofs=w.morphs.body_offsets(p0)
   for i in poses.size():p+=ofs[i]*node.get_blend_shape_value(i)
   verts.append(v(p));var ww=[]
   for bi in 4:
    var idx=J[k*4+bi];var val=W[k*4+bi]
    if val>0:ww.append([idx,val])
   weights.append(ww)
   region.append(abs(p0.x)<.020 and p0.y>.858 and p0.y<.911 and p0.z<-.068 and p0.z>-.184)
  var names=[];var ip=[]
  for i in node.skin.get_bind_count():
   var n=node.skin.get_bind_name(i);var bi=w.rig.find_bone(n) if n!=&"" else node.skin.get_bind_bone(i)
   names.append(bi);ip.append(t(node.skin.get_bind_pose(i)))
  f.store_line(JSON.stringify({'name':str(node.name),'v':verts,'f':faces,'w':weights,'region':region,'bones':names,'ip':ip}))
 for tick in 154:
  await physics_frame
  var moving:bool=tick>=20 and tick<128
  var command:Vector3=Vector3.RIGHT.rotated(Vector3.UP,-r.movement_yaw())*.8
  r.hud.stick=Vector2(command.x,command.z) if moving else Vector2.ZERO
  r._physics_process(1./60.)
  var bones=[]
  for b in w.rig.get_bone_count():bones.append(t(w.rig.get_bone_global_pose(b)))
  f.store_line(JSON.stringify({'tick':tick,'state':r.walk.state_key,'bones':bones}))
 f.close();print('CLOTHING_POSE_EXPORTED')
 if g.audio_session and g.audio_session.director:g.audio_session.director.shutdown()
 w.queue_free()
 for i in 45:await process_frame
 quit()
