extends SceneTree
# Dump exact GPU morph targets and named-bone poses. Run via --rendering-method gl_compatibility.
var app
var out:String
var ids=["body","shirt","Cloud","Noir","Rider","Haze","sportbra","tennisdress","Luna","Satin","SatinTucked"]
var idx={}
var posed=0
func _initialize():call_deferred("go")
func blob(n,a):
 var f=FileAccess.open(out+"/"+n,FileAccess.WRITE);assert(f!=null);f.store_buffer(a.to_byte_array())
func mesh_for(k):
 return app.parts.Satin.get_meta("tucked_mesh") if k=="SatinTucked" else app.parts[k].mesh
func record_shapes(k,shape):
 var node=app.parts.Satin if k=="SatinTucked" else app.parts[k]
 var m=mesh_for(k)
 idx[k]=m.get_surface_count()
 for s in m.get_surface_count():
  var token=k+"-s"+str(s)
  var a=m.surface_get_arrays(s);var orig:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var v=orig.duplicate()
  var bs=m.surface_get_blend_shape_arrays(s)
  assert(bs.size()==m.get_blend_shape_count())
  for i in bs.size():
   var wt=node.get_blend_shape_value(i)
   if absf(wt)<.00001:continue
   var key:PackedVector3Array=bs[i][0]
   for j in v.size():v[j]+=(key[j]-orig[j])*wt
  if shape=="chest0":
   blob(token+".ref",orig);blob(token+".i",a[Mesh.ARRAY_INDEX]);blob(token+".w",a[Mesh.ARRAY_WEIGHTS]);blob(token+".j",a[Mesh.ARRAY_BONES]);blob(token+".uv",a[Mesh.ARRAY_TEX_UV])
  blob(token+"-"+shape+".v",v)
func capture(tag):
 app.rig.force_update_all_bone_transforms()
 for key in ["body","Haze"]:
  var skin=app.parts[key].skin
  var vals=PackedFloat32Array()
  for i in skin.get_bind_count():
   var name=str(skin.get_bind_name(i));var bone=app.rig.find_bone(name) if name!="" else skin.get_bind_bone(i)
   var t=app.rig.get_bone_global_pose(bone)*skin.get_bind_pose(i)
   for v in [t.basis.x,t.basis.y,t.basis.z,t.origin]:vals.append_array([v.x,v.y,v.z])
  blob(tag+"."+key+".t",vals)
 posed+=1
func go():
 out=OS.get_environment("FIT40_DIR");assert(out.is_absolute_path());DirAccess.make_dir_recursive_absolute(out)
 app=load("res://studio.tscn").instantiate();root.add_child(app);app.set_process(false)
 var init=app.state.duplicate(true);var shapes=["chest0","chest50","chest100","all0","all100","mixed"]
 for label in shapes:
  app.state.merge(init,true)
  for key in ["weight","muscle","shoulder","waist","hip","arms","legs","chest","height","legLength","torso"]:
   app.state[key]=0 if label=="all0" else (100 if label=="all100" else 50)
  if label.begins_with("chest"):app.state.chest=int(label.replace("chest",""))
  if label=="mixed":
   app.state.chest=100;app.state.weight=0;app.state.waist=0;app.state.shoulder=0;app.state.arms=100
  app.state.batch_top="sportbra";app.apply()
  for k in ids:record_shapes(k,label)
  app.panel.enter_home();var h=app.panel.apartment;h.set_process(false)
  for i in 12:app.animate(1./60.)
  capture(label+"-idle")
  for t in [[7.7,"tidy"],[19.1,"phone"]]:
   app.time=t[0];app.living.activity=1.;app.animate(1./60.);capture(label+"-"+t[1])
  var seen={}
  for goal in [2,3]:
   h.go(goal)
   for i in 900:
    app.animate(1./60.)
    var w=app.living.walk
    if i==4 and not seen.has("start"):capture(label+"-start");seen.start=true
    if absf(w.turn_gain)>.49 and not seen.has("turn"):capture(label+"-turn");seen.turn=true
    if w.route_gain>.73 and absf(w.turn_gain)<.17 and not seen.has("walk"):
     capture(label+"-walk");seen.walk=true
     for a in 15:app.animate(1./60.)
     capture(label+"-walk_b")
    if not w.active:break
  for i in 15:app.animate(1./60.)
  capture(label+"-stop");h.exit_room()
 var f=FileAccess.open(out+"/index.json",FileAccess.WRITE);f.store_string(JSON.stringify(idx));f.close()
 print("PASS #40 exact posed upper targets: ",shapes," / ",posed," poses, ",idx);quit()
