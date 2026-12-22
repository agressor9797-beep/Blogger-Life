extends SceneTree
# Official Godot 4.5.1 --headless --path project --fixed-fps 60
# --script ../tests/57/hygiene_room.gd in an isolated userdata directory.
const SITES := preload("res://career/room_actions.gd")
const LIFE := preload("res://career/life.gd")
var checks:=0
var failures:Array[String]=[]

class RestoreProbe extends RefCounted:
 var career_game:Dictionary={}
 var body:CharacterBody3D

func _initialize() -> void:call_deferred("_exercise")

func expect(ok:bool,what:String) -> bool:
 checks+=1
 if not ok:failures.append(what);printerr("HYGIENE_ROOM57_FAIL: "+what)
 return ok

func frames(count:int=5) -> void:
 for i in count:await process_frame

func touch(point:Vector2,pressed:bool,index:int=0) -> void:
 var e:=InputEventScreenTouch.new()
 e.index=index;e.position=point;e.pressed=pressed;e.window_id=root.get_window_id()
 Input.parse_input_event(e);Input.flush_buffered_events()

func move_touch(previous:Vector2,up_to:Vector2,index:int) -> void:
 var e:=InputEventScreenDrag.new()
 e.index=index;e.position=up_to;e.relative=up_to-previous;e.screen_relative=e.relative;e.window_id=root.get_window_id()
 Input.parse_input_event(e);Input.flush_buffered_events()

func tap(control:Control,description:String) -> bool:
 if not expect(is_instance_valid(control) and control.is_visible_in_tree(),"Доступна кнопка "+description):return false
 await frames()
 var point:=control.get_global_rect().get_center()
 if not expect(root.get_visible_rect().has_point(point),"Видимое касание: "+description):return false
 touch(point,true);touch(point,false)
 await frames()
 return true

func walk_to(roam,target:Vector3) -> bool:
 var center:Vector2=roam.hud.stick_center()
 var last:=center
 touch(center,true,1)
 for i in 86:
  var offset:Vector3=target-roam.body.position
  offset.y=0.
  var dist:=offset.length()
  if dist<=.16:
   touch(last,false,1)
   await frames(8)
   return true
  var local:=offset.normalized().rotated(Vector3.UP,-float(roam.movement_yaw()))
  var reach:=lerpf(30.,65.,clampf(dist/.52,0.,1.))
  var end:=center+Vector2(local.x,local.z)*reach
  move_touch(last,end,1);last=end
  await frames(3)
 touch(last,false,1)
 return false

func near(roam,key:String) -> bool:return str(roam.career_actions.site(roam))==key

func _exercise() -> void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 Input.use_accumulated_input=false
 Input.emulate_mouse_from_touch=true
 var stage=preload("res://studio.tscn").instantiate()
 root.add_child(stage)
 var g=stage.career_game
 var session=g.audio_session
 if not expect(is_instance_valid(session),"Присутствует игровой титульный экран"):quit(1);return
 await frames(8)
 session.title.play_requested.emit()
 await frames(8)
 g.confirm_creation()
 await frames()
 if g.has_method("_select_start_mode"):g._select_start_mode("sandbox")
 g.start_dialog.confirmed.emit()
 await frames(16)
 var roam=g.roam
 if not expect(is_instance_valid(roam),"Квартира открывается штатным путём"):quit(1);return
 g.life.autosave=false
 # Fixture position is outside the bathroom. All actual approaches below are
 # performed through the real HUD virtual joystick on the game viewport.
 roam.body.position=Vector3(1.64,0,2.38)
 roam.drive=Vector3.ZERO
 await frames(6)
 expect(not near(roam,"toilet") and not near(roam,"shower"),"Ванная не доступна из прихожей через стену")
 if not expect(await walk_to(roam,Vector3(2.48,0,2.24)),"Персонаж проходит через существующую дверь"):quit(1);return
 if not expect(await walk_to(roam,SITES.SITES.toilet[0]),"Персонаж подходит к настоящему туалету"):quit(1);return
 if not expect(g.nearby=="toilet" and roam.hud.action_caption=="Туалет","Появилась контекстная кнопка туалета"):quit(1);return
 if not await tap(roam.hud.action_button,"Туалет"):quit(1);return
 expect(g.is_modal() and g.current_panel=="toilet","Действительная панель туалета")
 if not await tap(g.overlay.find_child("BathroomBack",true,false) as Button,"Назад"):quit(1);return
 expect(not g.life.is_busy() and not g.is_modal(),"Отмена туалета ничего не запускает")
 if not await tap(roam.hud.action_button,"Туалет повторно"):quit(1);return
 if not await tap(g.overlay.find_child("UseToilet",true,false) as Button,"Воспользоваться туалетом"):quit(1);return
 var w:Dictionary=g.life.activity()
 expect(w.get("kind")=="toilet" and int(w.end)-int(w.start)==6,"Запустился туалет на шесть игровых минут")
 expect(roam.career_actions.wanted=="toilet" and roam.career_actions.mode.is_empty() and roam.hud.modal_input,"Персонаж стоит на месте без явной анимации")
 expect(not g.is_modal() and not bool(g.life.s.towel_mode),"После подтверждения панель закрылась; полотенца нет")
 g.life.advance_minutes(int(w.end)-int(g.life.s.minute))
 await frames()
 expect(not g.life.is_busy() and not roam.career_actions.posing(),"Для туалета движение восстановилось после завершения")
 if not expect(await walk_to(roam,SITES.SITES.shower[0]),"Персонаж подходит к душу рядом со стеклом"):quit(1);return
 if not expect(g.nearby=="shower" and roam.hud.action_caption=="Душ","Душ и туалет — разные зоны"):quit(1);return
 g.life.s.hygiene=36.0
 if not await tap(roam.hud.action_button,"Душ"):quit(1);return
 if not await tap(g.overlay.find_child("UseShower",true,false) as Button,"Принять душ"):quit(1);return
 w=g.life.activity()
 expect(w.get("kind")=="shower" and int(w.end)-int(w.start)==12,"Запустился душ на двенадцать игровых минут")
 expect(not bool(g.life.s.towel_mode),"Полотенце не появляется до окончания душа")
 expect(roam.career_actions.wanted=="shower" and roam.career_actions.mode.is_empty(),"Душ не использует обнажение или явную анимацию")

 g.life.save_path="user://hygiene57_room_"+str(OS.get_process_id())
 expect(g.life.save_game(),"Можно сохранить уже начатый душ")
 var restored=LIFE.new();restored.autosave=false;restored.save_path=g.life.save_path
 if expect(restored.load_game() and restored.activity().get("kind")=="shower","Душ восстанавливается из сохранения"):
  var probe:=RestoreProbe.new()
  probe.career_game={"life":restored};probe.body=CharacterBody3D.new()
  SITES.new().restore(probe)
  expect(probe.body.position==SITES.SITES.shower[0],"Восстановление возвращает к свободной плитке у душа, а не к ПК")
  probe.body.free()
 g.life.advance_minutes(int(w.end)-int(g.life.s.minute))
 expect(not g.life.is_busy() and float(g.life.s.hygiene)==100.0 and bool(g.life.s.towel_mode),"Душ моет до 100 и включает именно полотенце")
 await frames()
 expect(roundi(float(g.life.s.hygiene))==100,"Шкала показывает 100 после душа")
 expect(not roam.career_actions.posing() and not roam.hud.modal_input,"Движение восстановилось, можно идти к шкафу")
 g.life.minute_hook=Callable()
 stage.queue_free()
 await frames()
 print("HYGIENE_ROOM57_RESULT ",checks," checks, failures: ",failures)
 quit(0 if failures.is_empty() else 1)
