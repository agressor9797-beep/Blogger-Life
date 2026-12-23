extends Node
## Coordinates the only gameplay pause owner, title transitions, and sound cues.
## The per-user career snapshots are untouched by this node.
const Director=preload("res://audio/director.gd")
const Title=preload("res://audio/title.gd")
const Menu=preload("res://audio/menu.gd")
const Feet=preload("res://audio/foot_contact.gd")
var game
var director
var title
var menu
var feet
var context:="title"
var return_from:=""
var owns_pause=false
var desk_time:=0.0
var pending70:=""
var delay70:=0.
var eat_time:=0.0
var yawn_time:=10.0
var is_backgrounded:=false
var cue_debounce:={}
var active_room

func setup(owner):
 game=owner
 process_mode=Node.PROCESS_MODE_ALWAYS
 director=Director.new();add_child(director);director.setup(game.stage)
 var layer=CanvasLayer.new();layer.layer=40;add_child(layer)
 title=Title.new();layer.add_child(title)
 title.play_requested.connect(_play)
 title.settings_requested.connect(open_menu.bind("settings"))
 menu=Menu.new();layer.add_child(menu);menu.setup(director,game.life)
 menu.resume_requested.connect(resume)
 menu.save_requested.connect(_save)
 menu.title_requested.connect(_title_leave)
 menu.graphics_requested.connect(_graphics)
 menu.controls_requested.connect(_controls)
 menu.portable_reload_requested.connect(_reload_portable)
 game.stage.graphics.closed.connect(_side_closed)
 game.life.sound_event.connect(cue)
 get_tree().node_added.connect(_on_node)
 for button in game.stage.find_children("*","Button",true,false):_on_node(button)
 show_title()

func _on_node(node:Node):
 if node is BaseButton and not node is Range:
  node.pressed.connect(_button_cue.bind(weakref(node)))
func _button_cue(w:WeakRef):
 var button=w.get_ref()
 if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled:
  cue("mouse" if is_instance_valid(game.pc) and game.pc.visible else "ui")

func _pause(on:bool):
 if owns_pause==on:return
 owns_pause=on
 get_tree().paused=on
 director.set_paused(on or is_backgrounded)
 if is_instance_valid(game.roam):game.roam.hud.clear_input()
 if is_instance_valid(game.stage.panel):
  game.stage.panel.drag=false;game.stage.panel.touches.clear()

func is_game_paused()->bool:return owns_pause

func show_title():
 context="title"
 menu.dismiss()
 game.stage.panel.root.hide()
 title.present(game.is_created(),str(game.stage.state.name))
 title.set_process_input(true)
 director.set_scene("title")
 _pause(true)

func _title_leave():
 if game.is_created() and not game.life.save_game():
  _result("Не удалось сохранить. Игра остаётся открытой.")
  return
 show_title()

func _play():
 if context!="title" or menu.visible or not return_from.is_empty():return
 title.hide()
 if game.is_created():
  context="world"
  # The underlying editor is hidden on the title screen, but #56 uses its
  # visibility guard to enter the apartment for the first time.
  if not is_instance_valid(game.roam):game.stage.panel.root.show()
  _pause(false)
  if not is_instance_valid(game.roam):game.open_world()
  elif active_room==game.roam:_update_clock()
 else:
  context="editor"
  game.stage.panel.root.show()
  _pause(false)
  director.set_scene("editor")

func bind_room(roam):
 pending70=""
 active_room=roam
 context="world"
 director.bind_room(roam)
 feet=Feet.new()
 feet.bind(roam,director)
 roam.hud.open_game_menu.connect(open_menu)
 roam.hud.controls_closed.connect(_side_closed)
 _update_clock()

func on_step(actual:Vector3,dt:float,suppressed:bool):
 if feet!=null:feet.step(actual,dt,suppressed)

func clock_changed(minute:int):
 if context!="world":return
 director.set_clock(minute)
 if director.context not in ["day","night"]:director.set_scene(director.world_scene())

func _update_clock():clock_changed(int(game.life.s.minute))

func open_menu(page:String="home"):
 if not return_from.is_empty() or menu.visible:return
 if context=="world" and game.is_modal():return
 if is_instance_valid(game.start_dialog):return
 # Keep the title art behind settings but stop its raw-touch router.
 # Otherwise it consumes the emulated clicks used by the transfer editor.
 if context=="title":title.set_process_input(false)
 _pause(true)
 menu.present(context,page)

func resume():
 menu.dismiss()
 if context=="title":
  title.show()
  title.set_process_input(true)
  return
 _pause(false)
 if is_instance_valid(game.roam):game._sync_input()

func _result(label:String):
 if menu.has_method("set_status"):menu.set_status(label)
 elif menu.has_method("feedback"):menu.feedback(label)

func _save():
 if not game.is_created():return
 _result("Игра сохранена." if game.life.save_game() else "Не удалось сохранить. Проверь свободное место.")

func _reload_portable():
 # The backend has committed and locked the old Life. Never resume the
 # already-instantiated apartment after a transfer.
 _pause(true)
 call_deferred("_reload_portable_scene")

func _reload_portable_scene():
 if not is_inside_tree():return
 var result:=get_tree().reload_current_scene()
 if result!=OK and is_instance_valid(menu):menu.portable_restart_failed()

func _graphics():
 if title.visible:title.hide()
 menu.dismiss()
 return_from="graphics"
 game.stage.graphics.open()

func _controls():
 if not is_instance_valid(game.roam):return
 menu.dismiss()
 return_from="controls"
 game.roam.hud.process_mode=Node.PROCESS_MODE_ALWAYS
 game.roam.hud.modal_input=false
 game.roam.hud.open_controls()

func _side_closed():
 if return_from.is_empty():return
 if return_from=="controls" and is_instance_valid(game.roam):game.roam.hud.process_mode=Node.PROCESS_MODE_INHERIT
 return_from=""
 if context=="title":title.show()
 menu.present(context,"settings")

func back()->bool:
 if return_from=="graphics":
  game.stage.graphics.close()
  return true
 if return_from=="controls" and is_instance_valid(game.roam):
  game.roam.hud.close_controls()
  return true
 if menu.visible:
  menu.back()
  return true
 if context=="title":return false
 if is_instance_valid(game.start_dialog):
  game.start_dialog.hide();game._retire_dialog()
  return true
 if context=="editor":
  open_menu()
  return true
 if not game.is_modal():
  open_menu()
  return true
 return false

func _input(e):
 if not e.is_action_pressed("ui_cancel") or (e is InputEventKey and e.echo):return
 if owns_pause or context=="editor":
  if back():get_viewport().set_input_as_handled()

func _notification(what):
 if game==null or not is_instance_valid(director):return
 match what:
  NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
   is_backgrounded=true
   director.set_backgrounded(true)
   director.set_paused(true)
  NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
   is_backgrounded=false
   director.set_backgrounded(false)
   director.set_paused(owns_pause)
  NOTIFICATION_WM_GO_BACK_REQUEST:
   if owns_pause or context!="world":back()

func cue(id:String):
 if not is_instance_valid(director) or is_backgrounded:return
 var now:=Time.get_ticks_msec()
 if id=="notify" and now-int(cue_debounce.get("priority",-9999))<400:return
 if id in ["money","delivery","purchase","record_end","edit_done","publish","level_up"]:
  cue_debounce.priority=now
 director.event(id)

func cue_world(id:String):
 if not is_instance_valid(game.roam) or is_backgrounded:return
 director.event_at(id,game.stage.pivot.global_position+Vector3.UP*.8)

func pose_changed(old:String,next:String):
 pending70=""
 if old=="desk":cue_world("chair_up")
 if old=="rest":cue("sheets")
 if old=="toilet" and next.is_empty():cue("flush")
 match next:
  "desk":pending70="chair_sit";desk_time=.33
  "rest":pending70="duvet";delay70=.38
  "bed_enter":pending70="duvet"
  "bed_exit":pending70="sheets"
  "shower":cue("spray")
  "closet":pending70="hanger";delay70=.22
 if next=="fridge":eat_time=.36

func _process(delta):
 if game==null or context!="world" or owns_pause or is_backgrounded or not is_instance_valid(game.roam) or game.roam.suspended:return
 var pose:String=game.last_pose
 var acts=game.roam.career_actions
 # Consume only the current pose's cue, so interruption cancels pending sounds.
 if not pending70.is_empty() and acts!=null:
  var ready:=false
  match pose:
   "bed_enter":
    if acts.bed_motion.phase==pose:
     ready=acts.bed_motion.progress>=(.39 if pending70=="duvet" else .70)
   "bed_exit":ready=acts.bed_motion.phase==pose and acts.bed_motion.progress<=.86
   "desk":ready=acts.desk_motion.active() and acts.desk_motion.progress>=.76
   "rest","closet":
    delay70-=delta
    ready=delay70<=0.
  if ready:
   cue(pending70)
   pending70="linen" if pose=="bed_enter" and pending70=="duvet" else ""
 if pose=="desk" and acts!=null and acts.desk_motion.ready():
  desk_time-=delta
  if desk_time<=0.0:
   if game.life.is_busy() and randf()<.72:
    cue("typing")
    desk_time=randf_range(1.02,1.74)
   else:
    cue("key" if randf()<.65 else "mouse")
    desk_time=randf_range(.53,1.39)
 else:desk_time=.33
 if pose=="fridge":
  eat_time-=delta
  if eat_time<=0.0:
   cue_world("eat")
   eat_time=randf_range(.66,.93)
 else:eat_time=.36
 if float(game.life.s.energy)<=18.0 and pose.is_empty() and not game.is_modal():
  yawn_time-=delta
  if yawn_time<=0.0:
   cue_world("yawn");yawn_time=randf_range(45.0,65.0)

func _exit_tree():
 if owns_pause and is_instance_valid(get_tree()):get_tree().paused=false
