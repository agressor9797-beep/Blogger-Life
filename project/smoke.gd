extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 if OS.get_environment("ATELIER_TEST")!="1" or FileAccess.file_exists("user://one-look.json"):
  quit(2)
  return
 for pass_id in 2:
  var app=load("res://studio.tscn").instantiate()
  root.add_child(app)
  await process_frame
  assert(app.rig.get_bone_count()==54 and app.parts.size()==20)
  for key in ["Haze","Muse","Stride","Rider","Jade","Noir","Riviera","Luna","Iris","Court","Cloud","Jeans"]:
   assert(app.parts.has(key))
  test_pose(app)
  test_face(app)
  if pass_id==0:
   test_customization(app)
   app.panel.choose("noseWidth",72)
   app.panel.choose("legLength",65)
   for tab in 5:app.panel.navigate(tab)
   for sub in 4:app.panel.navigate(sub,true)
   for k in ["color","trouser","trainer","skin","eye","hue"]:app.panel.choose(k,2)
   for k in ["chain","watch"]:app.panel.choose(k,true)
   app.panel.choose("height",63)
   app.panel.choose("hair",1)
   app.panel.choose("tips",7)
   app.panel.choose("ombre",78)
   app.panel.select_linen(true)
   app.panel.select_linen(false)
   assert(app.parts.Satin.visible and not app.parts.Luna.visible and not app.parts.Iris.visible)
   app.panel.choose("denims",5)
   app.panel.camera_action(0)
   app.panel.zoom(.8)
   assert(app.panel.persist())
  else:
   assert(app.state.hair==1 and app.styles.extra.visible and app.state.tips==7 and app.state.ombre==78)
   assert(app.state.denims==5 and app.parts.Contour.visible)
   assert(app.state.satin_top and app.state.satin_bottom and app.parts.Satin.visible)
   assert(app.state.noseWidth==72 and app.state.legLength==65)
   assert(app.state.color==2 and app.state.trainer==2 and app.state.height==63)
   assert(app.necklace.visible and app.bracelet.visible)
  app.queue_free()
  await process_frame
 print("ONE PASS")
 quit()

func test_pose(app):
 var skeleton=app.rig
 var before={}
 for id in skeleton.get_bone_count():
  before[id]=skeleton.get_bone_pose_rotation(id)
 app.animate(1.2)
 for side in [".L",".R"]:
  for name in ["UpperArm","Elbow","LowerArm","Hand","Thigh","Knee","Shin","Foot"]:
   check_motion(skeleton,before,name+side)
  for name in ["Thumb","Index","Middle","Ring","Little"]:
   for segment in 3:
    check_motion(skeleton,before,name+str(segment+1)+side)
 check_motion(skeleton,before,"Spine")

func check_motion(skeleton,before,key):
 var id=skeleton.find_bone(key)
 assert(id>=0,key)
 var rotation=skeleton.get_bone_pose_rotation(id)
 assert(rotation.is_normalized() and not rotation.is_equal_approx(before[id]),key)

func test_face(app):
 var e=app.expression
 assert(e.mesh_node.get_blend_shape_count()==21)
 e.automatic=false
 e.rng.seed=63
 var blinks=0
 for mood in 5:
  e.mood=mood
  for frame in 90:
   var last=e.closure
   app.animate(1./30.)
   if e.closure>.95 and last<=.95:blinks+=1
   for side in [".L",".R"]:
    var foot=app.rig.find_bone("Foot"+side)
    var rest=app.rig.get_bone_global_rest(foot)
    var pose_now=app.rig.get_bone_global_pose(foot)
    assert(rest.origin.distance_to(pose_now.origin)<.00025)
  if mood:assert(e.weights[mood-1]>.995)
  assert(e.mouth.get_blend_shape_value(4)==e.mesh_node.get_blend_shape_value(4))
 assert(blinks>=2)

func test_customization(app):
 var editor=app.panel
 var before=app.state.duplicate()
 var m=app.morphs
 assert(m.defaults.size()==27)
 editor.navigate(1)
 editor.preset("Мягкий")
 var styled=app.state.duplicate()
 assert(styled.face!=before.face)
 editor.preview(true)
 assert(app.state==styled)
 assert(is_zero_approx(m.head.get_blend_shape_value(5)))
 editor.preview(false)
 assert(m.head.get_blend_shape_value(5)>0)
 editor.step_history(false)
 assert(app.state==before)
 editor.step_history(true)
 assert(app.state==styled)
 editor.choose("face",m.defaults.face)
 assert(app.state.face==45 and app.state.jaw==styled.jaw)
 editor.step_history(false)
 editor.preset("random")
 assert(editor.future.is_empty())
 editor.preset("base")
 for k in m.defaults:assert(app.state[k]==m.defaults[k])
 var slider=editor.pane.find_children("*","HSlider",false,false)[0]
 slider.drag_started.emit()
 slider.value=59
 slider.value=70
 slider.drag_ended.emit(true)
 editor.step_history(false)
 assert(app.state.face==45)
 for extreme in [0,100]:
  for key in m.defaults:app.state[key]=extreme
  app.apply()
  for binding in m.bindings:
   var value=binding[0].get_blend_shape_value(binding[1])
   assert(is_equal_approx(value,1. if extreme else -.98))
  for frame in 40:
   app.animate(.05)
   for side in [".L",".R"]:
    var id=app.rig.find_bone("Foot"+side)
    var rest=app.rig.get_bone_global_rest(id)
    var current=app.rig.get_bone_global_pose(id)
    assert(rest.origin.distance_to(current.origin)<.00025)
    assert(current.basis.get_scale().is_equal_approx(Vector3.ONE))
 app.state.merge(before,true)
 app.apply()
