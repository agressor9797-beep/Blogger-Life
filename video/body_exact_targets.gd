extends SceneTree
# Original morph field computed by the very same GDScript as production morphs.
func block(f:FileAccess):
 return f.get_buffer(f.get_32())
func _initialize():
 var d=OS.get_environment("IVORY_MOTION_DIR")
 var f=FileAccess.open(d.path_join("0.bin"),FileAccess.READ)
 var surfaces=f.get_32();var count=f.get_32();assert(surfaces==1 and count==13)
 var p=block(f).to_vector3_array()
 var r=load("res://morphs.gd").new()
 var target=[]
 for i in count:
  var pp=PackedVector3Array();pp.resize(p.size());target.append(pp)
 for i in p.size():
  var offsets:Array=r.body_offsets(p[i])
  assert(offsets.size()>=count)
  for j in count:
   target[j][i]=p[i]+offsets[j]
 f.close()
 var out=FileAccess.open(d.path_join("body-targets.bin"),FileAccess.WRITE)
 out.store_32(p.size());out.store_32(count)
 for j in count:out.store_buffer(target[j].to_byte_array())
 out.close()
 print("EXACT_BODY_TARGETS ",p.size()," shapes ",count)
 quit()
