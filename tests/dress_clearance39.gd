extends SceneTree
# Deformed production dress, hand and pelvis probes exported from actual One rig.
var out:String
var app
var failure=false
func blob(n,arr):
 var f=FileAccess.open(out+"/"+n,FileAccess.WRITE)
 if f==null:
  if not failure:printerr("Cannot write dress probes in ",out,": error ",FileAccess.get_open_error())
  failure=true
  return
 f.store_buffer(arr.to_byte_array())
func surface(p,shape):
 var a=p.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate();var key=app.morphs.body_keys
 for i in v.size():
  var offsets=app.morphs.body_offsets(v[i]); var sum=Vector3.ZERO
  for j in key.size():sum+=p.get_blend_shape_value(j)*offsets[j]
  v[i]+=sum
 var id=str(p.name)
 blob("%s-%d.v"%[id,shape],v)
 blob(id+".ref",a[0]);blob(id+".j",a[Mesh.ARRAY_BONES]);blob(id+".w",a[Mesh.ARRAY_WEIGHTS]);blob(id+".i",a[Mesh.ARRAY_INDEX])
func poses(stem,frame):
 var skin=app.parts.body.skin
 var floats=PackedFloat32Array()
 for i in skin.get_bind_count():
  var name=str(skin.get_bind_name(i))
  var bone=app.rig.find_bone(name) if name!="" else skin.get_bind_bone(i)
  var t=app.rig.get_bone_global_pose(bone)*skin.get_bind_pose(i)
  for v in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
   floats.append(v.x);floats.append(v.y);floats.append(v.z)
 blob("%s-%03d.t"%[stem,frame],floats)
func _initialize():call_deferred("go")
func go():
 out=OS.get_environment("FIT_DATA")
 if not out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(out)!=OK:
  printerr("Set FIT_DATA to a writable absolute output folder.");quit(2);return
 app=load("res://studio.tscn").instantiate();root.add_child(app);app.set_process(false)
 var initial=app.state.duplicate(true)
 for preset in [0,50,100]:
  app.state.merge(initial,true)
  for key in ["weight","muscle","shoulder","waist","hip","arms","legs","chest","height","legLength","torso"]:app.state[key]=preset
  app.state.batch_top="tennisdress";app.state.batch_extra="sunvisor";app.apply()
  surface(app.parts.body,preset);surface(app.parts.tennisdress,preset);surface(app.parts.sportbra,preset)
  app.panel.enter_home();var h=app.panel.apartment;h.set_process(false)
  for i in 18:app.animate(1./60.)
  poses("%d-idle"%preset,0);h.go(3)
  for i in 720:
   app.animate(1./60.)
   if i%12==0:poses("%d-walk"%preset,i)
   if not h.walk.active:break
  for i in 40:app.animate(1./60.)
  poses("%d-stop"%preset,0);h.exit_room()
 if failure:quit(2);return
 print("PASS exported 3 morph presets, actual walk transforms and mesh weights.")
 quit()
