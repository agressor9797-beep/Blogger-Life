extends SceneTree
func _initialize():run.call_deferred()
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.career_game.audio_session.title._button.pressed.emit()
 w.set_process(false)
 w.apply()
 for key in ["body","Noir","Riviera","shorts","shirt","Jeans","Cloud","Haze","Contour"]:
  var m=w.parts[key]
  print(key," ",m.mesh.get_surface_count()," ",m.get_aabb())
  var a=m.mesh.surface_get_arrays(0)
  if key!="body":continue
  var f=FileAccess.open(OS.get_environment("D")+"/body.bin",FileAccess.WRITE)
  for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
   var b=a[slot].to_byte_array()
   f.store_32(b.size())
   f.store_buffer(b)
  for i in m.skin.get_bind_count():
   var bone=m.skin.get_bind_name(i)
   if bone==&"":bone=w.rig.get_bone_name(m.skin.get_bind_bone(i))
   f.store_line(bone)
  f.close()
 quit()
