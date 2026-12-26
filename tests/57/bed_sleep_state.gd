extends SceneTree
## Player-facing bedtime/pause/resume and exact sleep accounting. Run with
## Godot 4.5.1 --headless --resolution 1280x720 --fixed-fps 60, clean XDG.
const Life = preload("res://career/life.gd")
const RoomActions = preload("res://career/room_actions.gd")
var checks:=0
var failures:Array[String]=[]

func _initialize() -> void:call_deferred("run")

func expect(ok:bool,label:String) -> bool:
 checks+=1
 if not ok:failures.append(label);printerr("BED_SLEEP_STATE57_FAIL ",label)
 return ok

func frames(count:int=5) -> void:
 for i in count:await process_frame

func touch(point:Vector2,down:bool,id:int=0,canceled:bool=false) -> void:
 var e:=InputEventScreenTouch.new()
 e.index=id;e.position=point;e.pressed=down;e.canceled=canceled;e.window_id=root.get_window_id()
 Input.parse_input_event(e);Input.flush_buffered_events()

func tap(button:Control) -> bool:
 if not is_instance_valid(button) or not button.is_visible_in_tree():return false
 var p:=button.get_global_rect().get_center()
 if not root.get_visible_rect().has_point(p):return false
 touch(p,true);touch(p,false)
 await frames()
 return true

func key(code:Key,down:bool) -> void:
 var e:=InputEventKey.new()
 e.keycode=code;e.physical_keycode=code;e.pressed=down;e.window_id=root.get_window_id()
 Input.parse_input_event(e);Input.flush_buffered_events()

func phase(g,desired:String,limit:int=390) -> bool:
 for i in limit:
  if g.bed_phase==desired:return true
  await process_frame
 return g.bed_phase==desired

func button_start(overlay:Control) -> Button:
 for item in overlay.find_children("*","Button",true,false):
  if item is Button and item.text=="2 ч · Спать":return item
 return null

func count_wakes(life) -> int:
 var n:=0
 for row in life.s.notices:
  if row.get("text")=="One проснулась.":n+=1
 return n

func test_sleep_model() -> void:
 var life=Life.new()
 life.s.profile={"created":true}
 life.autosave=false
 var start: int=life.s.minute
 expect(life.begin_sleep(2),"canonical model still starts unchanged timed sleep")
 life.tick(30.,true)
 expect(life.s.minute==start+120 and life._carry==0.0,"overlarge frame cannot advance idle time after sleep deadline")
 expect(not life.is_busy() and count_wakes(life)==1,"completion under clamped frame occurs once")
 life.tick(1.0)
 expect(life.s.minute==start+121 and count_wakes(life)==1,"regular idle resumes without replay")

func test_current_room(stage,g) -> void:
 var session=g.audio_session
 var roam=g.roam
 roam.body.position=RoomActions.SITES.bed[0]
 roam.drive=Vector3.ZERO
 await frames(10)
 if not expect(g.nearby=="bed" and await tap(roam.hud.action_button),"bed action via real touch hitbox and room context"):return
 var retired:=button_start(g.overlay)
 if not expect(is_instance_valid(retired),"room sheet offers two hours before starting any action"):return
 # A reply queued by the old sheet cannot activate a rapid replacement.
 retired.pressed.emit()
 g.close_sheet()
 g.show_room_menu("bed")
 await frames()
 expect(g.current_panel=="bed" and g.bed_phase.is_empty() and not g.life.is_busy(),"deferred activation belongs only to its still-mounted sheet")
 if not expect(g.current_panel=="bed" and await tap(button_start(g.overlay)),"two-hour sleep through the real room sheet"):return
 var initial:int=g.life.s.minute
 var before:Dictionary=g.life.activity().duplicate(true)
 var carry:float=g.life._carry
 if not expect(g.bed_phase=="enter" and g.last_pose=="bed_enter" and before.get("kind")=="sleep" and int(before.end)-initial==120 and not g.overlay.visible,"UI commits canonical sleep but only starts entry animation"):return
 expect(roam.hud.bed_pause_only and roam.hud.hint.text.contains("Ложится"),"entry lock and HUD state are visible")
 var checkpoint=Life.new()
 checkpoint.save_path=g.life.save_path
 expect(checkpoint.load_game() and checkpoint.activity()==before and checkpoint.s.minute==initial,"killing/reopening during entrance doesn't lose the selected sleep")
 var code:Dictionary=g.life.export_portable_save()
 var imported:=Life.new()
 imported.save_path="user://bed_state_portable_fixture"
 if expect(code.ok and g.life.inspect_portable_save(code.get("text", "")).ok,"early committed checkpoint still exports with the old format"):
  expect(imported.import_portable_save(code.text).ok,"empty destination imports the canonical pending sleep")
  var imported_fresh:=Life.new()
  imported_fresh.save_path=imported.save_path
  expect(imported_fresh.load_game() and imported_fresh.activity()==before and imported_fresh.s.minute==initial and is_equal_approx(imported_fresh._carry,carry),"portable load retains the pending duration and pre-animation clock")
 var menuspot:Vector2=roam.hud.game_menu_button.get_global_rect().get_center()
 touch(menuspot,true,4);touch(menuspot,false,4,true)
 await frames(5)
 expect(not session.is_game_paused(),"canceled menu touch does not pause or pass through")
 var phonespot:Vector2=roam.hud.phone_button.get_global_rect().get_center()
 touch(phonespot,true,5);touch(phonespot,false,5)
 await frames(10)
 expect(not g.phone.visible and g.life.s.minute==initial and is_equal_approx(g.life._carry,carry),"normal HUD is locked and no life time advances while lying down")
 var pos:Vector3=roam.body.position
 key(KEY_W,true)
 await frames(10)
 key(KEY_W,false)
 expect(roam.body.position.distance_to(pos)<.04,"manual movement cannot escape the bed sequence")
 if not expect(await tap(roam.hud.game_menu_button) and session.is_game_paused(),"touch menu remains available during the locked entrance"):return
 await frames(230)
 expect(g.bed_phase=="enter" and g.life.s.minute==initial,"menu pause freezes animation and clock even longer than entrance")
 session.resume()
 roam.on_background()
 await frames(230)
 expect(g.bed_phase=="enter" and g.life.s.minute==initial,"background suspends the same animation/timer")
 roam.on_foreground()
 if not expect(await phase(g,"sleep"),"resuming lets the full entrance reach settled bed"):return
 expect(g.last_pose=="bed" and g.life.s.minute==initial and is_equal_approx(g.life._carry,carry),"accelerated sleep starts only at the settled phase")
 if not expect(await phase(g,"exit",160),"real clock completes canonical sleep and starts standing up"):return
 var final_minute:int=g.life.s.minute
 expect(final_minute==int(before.end) and not g.life.is_busy() and count_wakes(g.life)==1,"end minute exact and reward/notice once")
 expect(g.last_pose=="bed_exit" and roam.hud.bed_pause_only and roam.hud.hint.text.contains("Встаёт"),"waking text and full locked exit")
 key(KEY_ESCAPE,true);key(KEY_ESCAPE,false)
 await frames()
 expect(session.is_game_paused(),"Escape can pause during the get-up sequence")
 await frames(220)
 expect(g.bed_phase=="exit" and g.life.s.minute==final_minute,"exit freezes under menu pause")
 session.resume()
 if not expect(await phase(g,""),"input returns only when full get-up reports ready"):return
 expect(g.life.s.minute==final_minute and count_wakes(g.life)==1 and not roam.hud.bed_pause_only and g.last_pose.is_empty(),"no idle spillover or auto-repeat at exit boundary")
 expect(await tap(roam.hud.phone_button) and g.phone.visible,"manual controls restored after standing")
 if session.is_game_paused():session.resume()
 g.phone.close_phone()

func run() -> void:
 if OS.get_environment("XDG_DATA_HOME").is_empty():printerr("Use an isolated XDG_DATA_HOME.");quit(2);return
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 Input.use_accumulated_input=false
 Input.emulate_mouse_from_touch=true
 test_sleep_model()
 var checkpoint:=Life.new()
 checkpoint.s.profile={"created":true,"appearance":{"name":"Проверка сна"}}
 if not expect(not FileAccess.file_exists(checkpoint.save_path+".a") and not FileAccess.file_exists(checkpoint.save_path+".b"),"clean default gameplay save in test profile"):quit(2);return
 if not expect(checkpoint.save_game(),"seed created character through genuine save API"):quit(2);return
 var scene=preload("res://studio.tscn")
 var stage=scene.instantiate();root.add_child(stage)
 await frames(8)
 var game=stage.career_game
 game.audio_session.title.play_requested.emit()
 await frames(16)
 if not expect(is_instance_valid(game.roam),"apartment available through normal title continue"):quit(1);return
 await test_current_room(stage,game)
 game.life.minute_hook=Callable()
 game.audio_session.director.shutdown()
 stage.queue_free()
 await frames()
 var pending=Life.new()
 pending.autosave=false
 expect(pending.load_game() and not pending.is_busy() and count_wakes(pending)==1,"completed save no longer contains a pending reward")
 if expect(pending.begin_sleep(4),"write a valid mid-sleep resume checkpoint"):
  pending.tick(0.5,true)
  var saved_minute:int=pending.s.minute
  expect(pending.save_game(),"save nonzero sleep progress for relaunch")
  stage=scene.instantiate();root.add_child(stage)
  await frames(8)
  game=stage.career_game
  game.audio_session.title.play_requested.emit()
  await process_frame
  expect(game.bed_phase=="sleep" and game.last_pose=="bed" and int(game.life.s.minute)>=saved_minute,"cold resume goes straight to settled bed without replaying entrance")
  expect(await phase(game,"exit",150),"restored sleep completes through same locked exit")
  expect(count_wakes(game.life)==2,"one additional wake, not a second application of the first one")
  game.life.minute_hook=Callable()
  game.audio_session.director.shutdown()
  stage.queue_free()
  await frames()
 print("BED_SLEEP_STATE57_RESULT ",checks," checks failures=",failures)
 quit(0 if failures.is_empty() else 1)
