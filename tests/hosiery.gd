extends SceneTree
# Run in an empty test profile. Never overwrite an existing player's saved look.
func _initialize(): call_deferred("run")
func run():
 if OS.get_environment("ATELIER_TEST")!="1" or FileAccess.file_exists("user://one-look.json"):
  quit(2)
  return
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 await process_frame
 var ui=app.panel
 assert(app.state.hosiery==0 and app.state.hosiery_color==0)
 ui.campus()
 ui.navigate(4)
 ui.navigate(4,true)
 for mode in [1,2]:
  var title="Колготки" if mode==1 else "Чулки"
  var tiles=ui.pane.find_children("*","Button",false,false)
  var hit=false
  for tile in tiles:
   if tile.text==title:
    tile.pressed.emit()
    hit=true
    break
  assert(hit)
  assert(app.state.hosiery==mode)
  assert(app.mats.body[0].get_shader_parameter("hosiery_mode")==mode)
  assert(app.morphs.feet.material.get_shader_parameter("hosiery_mode")==mode)
  assert(app.parts.Muse.visible and app.parts.Stride.visible)
 ui.choose("hosiery_color",2)
 ui.step_history(false)
 assert(app.state.hosiery_color==0)
 ui.step_history(true)
 assert(app.state.hosiery_color==2)
 ui.choose("denims",3)
 ui.choose("foot",0)
 assert(app.morphs.feet.bare.visible and app.parts.Jeans.visible and app.state.hosiery==2)
 ui.enter_home()
 ui.apartment.exit_room()
 assert(app.state.hosiery==2 and app.state.hosiery_color==2)
 assert(ui.persist())
 app.queue_free()
 await process_frame
 var reload=load("res://studio.tscn").instantiate()
 root.add_child(reload)
 await process_frame
 assert(reload.state.hosiery==2 and reload.state.hosiery_color==2)
 reload.panel.choose("hosiery",0)
 assert(reload.mats.body[0].get_shader_parameter("hosiery_mode")==0)
 assert(reload.morphs.feet.material.get_shader_parameter("hosiery_mode")==0)
 print("PASS HOSIERY: editor, two styles, thigh/foot uniforms, layering, history, bare feet, apartment and persistence")
 quit()
