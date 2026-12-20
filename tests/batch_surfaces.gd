extends SceneTree
# Optional quantitative fitting harness: project production surfaces using their
# actual Godot morph weights and skeleton transforms, no simulated walk rig.
# Follow by tools/check_court_front.py <output dir>. No shipped game data edits.
var output:String
var app
var names=["body","tennisdress","sportbra","sunvisor"]
var meshes={}
func _initialize():call_deferred("run")
func prepare():
 for name in names:
  var p=app.parts[name]
  var arr=p.mesh.surface_get_arrays(0)
  var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX].duplicate()
  var keys=app.morphs.body_keys
  if name!="sunvisor":
   for j in v.size():
    var off=app.morphs.body_offsets(v[j]);var d=Vector3.ZERO
    for k in keys.size():d+=p.get_blend_shape_value(k)*off[k]
    v[j]+=d
  meshes[name]=[v,arr[Mesh.ARRAY_BONES],arr[Mesh.ARRAY_WEIGHTS]]
  var f=FileAccess.open(output+"/"+name+".indices",FileAccess.WRITE)
  f.store_buffer(arr[Mesh.ARRAY_INDEX].to_byte_array())
func frame(caseid):
 var r=app.rig;var s=app.parts.body.skin
 var chest=r.find_bone("Chest")
 var unchest=(r.get_bone_global_pose(chest)*r.get_bone_global_rest(chest).affine_inverse()).affine_inverse()
 var trans=[]
 for i in s.get_bind_count():
  var name=str(s.get_bind_name(i))
  var id=r.find_bone(name) if name!="" else s.get_bind_bone(i)
  trans.append(unchest*r.get_bone_global_pose(id)*s.get_bind_pose(i))
 for name in names:
  var a=meshes[name]
  var out=PackedVector3Array();out.resize(a[0].size())
  for i in out.size():
   var p=Vector3.ZERO
   for k in 4:
    var w:float=a[2][i*4+k]
    if w>0.00001:p+=w*(trans[a[1][i*4+k]]*a[0][i])
   out[i]=p
  var f=FileAccess.open("%s/%s-%s.vertices"%[output,caseid,name],FileAccess.WRITE)
  f.store_buffer(out.to_byte_array())
func run():
 output=OS.get_environment("COURT_QA_DIR")
 if output.is_empty():printerr("COURT_QA_DIR must point to an accessible directory.");quit(2);return
 app=load("res://studio.tscn").instantiate();root.add_child(app);app.set_process(false)
 var base_state=app.state.duplicate(true)
 for preset in [0,50,100]:
  app.state.merge(base_state,true)
  if preset!=50:
   for key in ["weight","muscle","shoulder","waist","hip","arms","legs","chest","height","legLength","torso"]:app.state[key]=preset
  app.state.batch_top="tennisdress";app.state.batch_extra="sunvisor";app.apply()
  prepare()
  app.panel.enter_home();var h=app.panel.apartment;h.set_process(false)
  for i in 18:app.animate(1./60.)
  frame("%d-idle"%preset);h.go(3)
  for i in 720:
   app.animate(1./60.)
   if i in [20,66,144,220]:frame("%d-walk%03d"%[preset,i])
   if not h.walk.active:break
  frame("%d-stop"%preset);h.exit_room()
 print("SAVED 18 Godot surface samples (idle, turn, walk, stop × 3 bodies) in chest rest space.")
 quit()
