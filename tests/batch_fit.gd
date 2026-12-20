extends SceneTree
# Actual studio and apartment, not mock models. Tests state compatibility,
# fitted skin/morph channels, shader overrides and skeletal deformation bounds.
var errors=[]
var count=0
func _initialize():call_deferred("run")
func expect(ok,msg):
 count+=1
 if not ok:errors.append(msg)
func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app);app.set_process(false)
 var gear=app.batch
 for key in gear.IDS:
  expect(app.parts.has(key),"missing "+key)
 if not errors.is_empty():printerr(errors);quit(1);return
 var old=app.state.duplicate(true)
 for key in gear.IDS:
  var p=app.parts[key]
  expect(p.skin==app.parts.body.skin,"shared skin "+key)
  expect(p.get_node(p.skeleton)==app.rig,"wrong target skeleton "+key)
  var a=p.mesh.surface_get_arrays(0)
  var vs=a[Mesh.ARRAY_VERTEX]
  var weights=a[Mesh.ARRAY_WEIGHTS]
  var inds=a[Mesh.ARRAY_INDEX]
  var bones=a[Mesh.ARRAY_BONES]
  expect(vs.size()>400 and vs.size()==a[Mesh.ARRAY_TEX_UV].size(),"invalid mesh "+key)
  expect(inds.size()>2100 and inds.size()%3==0,"missing topology "+key)
  var bad=0
  for i in vs.size():
   var total=0.
   for j in 4:
    total+=weights[i*4+j]
    if bones[i*4+j]<0 or bones[i*4+j]>=p.skin.get_bind_count():bad+=1
   if absf(total-1.)>.001:bad+=1
  expect(bad==0,"bad skin weights "+key+" "+str(bad))
  expect(p.get_blend_shape_count()==(0 if key=="sunvisor" else app.morphs.body_keys.size()),"morph count "+key)
  for prop in ["base_map","mask_map","normal_map"]:
   expect(p.get_surface_override_material(0).get_shader_parameter(prop) is Texture2D,key+" "+prop)
 for shape in [0,50,100]:
  for k in ["weight","muscle","shoulder","waist","hip","arms","legs","chest","height","legLength","torso"]:app.state[k]=shape
  for vest in range(5):
   for denims in range(6):
    for id in ["tennisdress","sportbra"]:
     app.state.merge({"vest":vest,"denims":denims,"batch_top":id,"batch_extra":"sunvisor","rider":false,"hosiery":2},true)
     app.apply()
     expect(app.parts[id].visible and app.parts.sunvisor.visible,"inactive "+id)
     for oldtop in ["Luna","shirt","Noir","Cloud","Haze","Rider"]:
      expect(not app.parts[oldtop].visible,"old top visible "+oldtop)
     if id=="tennisdress":
      for bottom in ["shorts","Muse","Jeans","Contour","Riviera"]:expect(not app.parts[bottom].visible,"bottom and dress "+bottom)
     elif denims>0:
      expect(app.parts[["","Riviera","shorts","Jeans","Muse","Contour"][denims]].visible,"lost original bottom "+str(denims))
     for j in app.morphs.body_keys.size():
      expect(is_equal_approx(app.parts[id].get_blend_shape_value(j),app.parts.body.get_blend_shape_value(j)),"unmatched morph "+id)
 app.state.merge(old,true);app.state.batch_top="sportbra";app.state.batch_extra="sunvisor";app.state.batch_top_primary=7;app.state.batch_top_detail=3
 app.apply()
 expect(app.batch.materials.sportbra.get_shader_parameter("main_color")==Color(app.colors[7]),"main color")
 expect(app.batch.materials.sportbra.get_shader_parameter("trim_color")==Color(app.colors[3]),"detail color")
 app.state.merge(old,true);app.apply()
 expect(not app.parts.sunvisor.visible and not app.parts.sportbra.visible and not app.parts.tennisdress.visible,"remove layers")
 app.state.batch_top="tennisdress";app.state.batch_extra="sunvisor";app.apply()
 app.panel.enter_home();var h=app.panel.apartment;h.set_process(false);h.go(3)
 var frames=0
 for i in 720:
  app.animate(1./60.)
  if h.walk.data_pose:frames+=1
  if not h.walk.active:break
 expect(frames>30 and h.walk.node==3,"no completed real mocap walk")
 if not errors.is_empty():printerr("FAIL court fit: ",errors.slice(0,14));quit(1);return
 print("PASS court fit: ",count," checks, 3 original skinned/UV meshes, 3 body extremes, 30 layer combinations per top/size, independent dye channels, mocap walk frames=",frames)
 quit()
