extends SceneTree
# Run only under an isolated XDG_DATA_HOME. Never change a player's profile.
func _initialize():
 run.call_deferred()

func run():
 if OS.get_environment("ATELIER_TEST")!="1" or FileAccess.file_exists("user://look.json"):
  quit(2)
  return
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 await process_frame
 assert(app.rig.get_bone_count()==53)
 for tab in 5:app.panel.navigate(tab)
 for sub in 4:app.panel.navigate(sub,true)
 for key in ["top","hair","shoe","bottom"]:
  var choices={"top":app.tops,"hair":app.cuts,"shoe":app.shoes,"bottom":app.bottoms}[key]
  for i in choices.size():
   app.panel.choose(key,i)
   app.animate(.033)
   assert(app.parts[choices[i]].visible)
 app.panel.choose("top",0)
 app.panel.choose("hair",0)
 app.panel.choose("length",81)
 app.panel.choose("tips",4)
 app.panel.choose("weight",57)
 app.panel.choose("name","Алина")
 app.panel.save()
 var expected=app.state.duplicate()
 app.queue_free()
 await process_frame
 var reload=load("res://studio.tscn").instantiate()
 root.add_child(reload)
 await process_frame
 assert(reload.state==expected)
 print("OK: 53 bones, 5 tabs, 18 swatches, persisted look")
 quit()
