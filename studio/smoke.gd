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
  assert(app.rig.get_bone_count()==53 and app.parts.size()==5)
  test_pose(app)
  test_face(app)
  if pass_id==0:
   for tab in 5:app.panel.navigate(tab)
   for sub in 4:app.panel.navigate(sub,true)
   for k in ["color","trouser","trainer","skin","eye","hue"]:app.panel.choose(k,2)
   for k in ["chain","watch"]:app.panel.choose(k,true)
   app.panel.choose("height",63)
   app.panel.camera_action(0)
   app.panel.zoom(.8)
   assert(app.panel.persist())
  else:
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
 assert(e.mesh_node.get_blend_shape_count()==4)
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
  if mood:assert(e.weights[mood-1]>.99)
 assert(blinks>=2)
