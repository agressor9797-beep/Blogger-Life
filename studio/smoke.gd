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
  assert(app.rig.get_bone_count()==19 and app.parts.size()==5)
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
