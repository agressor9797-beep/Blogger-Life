extends SceneTree
# Official Godot 4.5.1:
# --headless --path project --fixed-fps 60 --script ../tests/57/vlog_capture.gd
const LIFE:=preload("res://career/life.gd")
const CHANNEL:=preload("res://career/channel.gd")
var checks:=0
var failures:Array[String]=[]

func _initialize() -> void:call_deferred("_exercise")

func expect(ok:bool,what:String) -> bool:
 checks+=1
 if not ok:
  failures.append(what)
  printerr("VLOG57_FAIL: "+what)
 return ok

func frames(n:int=5) -> void:
 for i in n:await process_frame

func touch(point:Vector2,pressed:bool) -> void:
 var e:=InputEventScreenTouch.new()
 e.index=0;e.position=point;e.pressed=pressed;e.window_id=root.get_window_id()
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func named_button(node:Node,label:String) -> Button:
 for candidate in node.find_children("*","Button",true,false):
  if candidate.text==label and candidate.is_visible_in_tree() and not candidate.disabled:
   return candidate
 return null

func tap(target:Control,description:String) -> bool:
 if not expect(is_instance_valid(target),"Есть кнопка: "+description):return false
 await frames()
 var parent:Node=target
 while parent:
  if parent is ScrollContainer:
   parent.ensure_control_visible(target);break
  parent=parent.get_parent()
 await frames()
 var at:=target.get_global_rect().get_center()
 if not expect(root.get_visible_rect().has_point(at),"Видимая зона нажатия: "+description):return false
 touch(at,true);touch(at,false)
 await frames(7)
 return true

func complete_work(life) -> void:
 var w:Dictionary=life.activity()
 if not expect(not w.is_empty(),"Работа началась"):return
 life.advance_minutes(int(w.end)-int(life.s.minute))

func _exercise() -> void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 Input.use_accumulated_input=false
 Input.emulate_mouse_from_touch=true
 var stage=preload("res://studio.tscn").instantiate()
 root.add_child(stage)
 var g=stage.career_game
 var session=g.audio_session
 if not expect(is_instance_valid(session),"Игра загрузила титульный экран"):quit(1);return
 await frames(8)
 session.title.play_requested.emit()
 await frames(7)
 g.confirm_creation()
 await frames()
 if g.has_method("_select_start_mode"):g._select_start_mode("sandbox")
 g.start_dialog.confirmed.emit()
 await frames(15)
 if not expect(is_instance_valid(g.roam),"Персонаж вошёл в квартиру"):quit(1);return
 g.life.autosave=false
 # Fixture places the actor in front of the usual desk; the HUD touch still
 # opens the official PC modal through the ordinary interaction signal.
 g.roam.body.position=Vector3(.17,0,-.96)
 await frames()
 g.update_nearby("desk")
 await tap(g.roam.hud.action_button,"Компьютер")
 if not expect(g.pc.visible,"Настоящий компьютер открылся с HUD"):quit(1);return
 var pc=g.pc
 if not await tap(named_button(pc,"Создать канал"),"Создать канал"):quit(1);return
 var field:LineEdit
 for candidate in pc.find_children("*","LineEdit",true,false):
  field=candidate as LineEdit;break
 if not expect(is_instance_valid(field),"Поле имени канала доступно"):quit(1);return
 field.text="Тестовый влог";field.text_changed.emit(field.text)
 if not await tap(named_button(pc,"Открыть канал"),"Открыть канал"):quit(1);return

 var vlog:Button
 for label in pc.find_children("*","Label",true,false):
  if label.text=="Повседневные влоги":
   vlog=named_button(label.get_parent().get_parent(),"Посмотреть идеи")
   if is_instance_valid(vlog):break
 if not await tap(vlog,"Тематика влога"):quit(1);return
 if not await tap(named_button(pc,"Взять в работу"),"Взять идею в работу"):quit(1);return
 expect(not is_instance_valid(pc.find_child("VlogViewfinder",true,false)),"Видоискатель не мешает подготовке")
 if not await tap(named_button(pc,"Начать подготовку"),"Начать подготовку"):quit(1);return
 complete_work(g.life);pc._process(.5)
 await frames()
 var desk_button:=pc.find_child("VlogFocusDesk",true,false) as Button
 var minutes:=int(g.channel.stage_minutes("record"))
 var before:int=int(g.life.s.minute)
 if not await tap(desk_button,"Показать рабочий стол"):quit(1);return
 expect(g.life.s.career.draft.vlog_focus=="desk","Стол выбран через меню")
 expect(pc.find_child("VlogFocusPreview",true,false).focus_id=="desk","Видоискатель показывает стол")
 expect(g.life.s.minute<=before+1 and not g.life.is_busy(),"Выбор не запускает таймер или новое действие")
 if not await tap(pc.find_child("VlogFocusPresenter",true,false) as Button,"Остаться в кадре"):quit(1);return
 expect(g.life.s.career.draft.vlog_focus=="presenter","Выбор героини меняет сохранённый ID")
 expect(pc.find_child("VlogFocusPreview",true,false).focus_id=="presenter","Иллюстрация видоискателя меняется")
 if not await tap(pc.find_child("VlogFocusReset",true,false) as Button,"Без акцента"):quit(1);return
 expect(not g.life.s.career.draft.has("vlog_focus"),"Можно вернуться к старому варианту")
 if not await tap(pc.find_child("VlogFocusDesk",true,false) as Button,"Повторно выбрать стол"):quit(1);return
 expect(int(g.channel.stage_minutes("record"))==minutes,"И обычное время съёмки не меняется")
 if not await tap(named_button(pc,"Начать съёмку"),"Начать съёмку"):quit(1);return
 expect(g.life.s.career.work.get("vlog_focus","")=="desk","Обычная съёмка зафиксировала выбор")
 expect(not g.channel.set_vlog_focus("presenter").ok,"Начатая запись не позволяет заменить выбор")
 expect(not is_instance_valid(pc.find_child("VlogFocusDesk",true,false)),"Во время съёмки нет второго обязательного выбора")
 expect(pc.find_child("VlogFocusPreview",true,false).focus_id=="desk","Выбранный кадр виден во время съёмки")
 g.life.save_path="user://vlog57_record_"+str(OS.get_process_id())
 expect(g.life.save_game(),"Запись с выбранным планом сохраняется")
 var resumed=LIFE.new();resumed.autosave=false;resumed.save_path=g.life.save_path
 if expect(resumed.load_game(),"Начатый влог восстанавливается после записи файла"):
  var c=CHANNEL.new(resumed);resumed.minute_hook=c.on_time_advanced
  expect(resumed.s.career.work.get("vlog_focus","")=="desk","После загрузки выбор остаётся активным")
  # Freeze reflects the recorded choice, not a mutated transient draft field.
  resumed.s.career.draft.vlog_focus="presenter"
  complete_work(resumed)
  expect(resumed.s.career.draft.get("vlog_focus","")=="desk","Монтаж получает именно отснятый кадр")
 complete_work(g.life)
 pc._process(.5)
 expect(g.life.s.career.draft.get("stage","")=="edit","После обычной съёмки открывается прежний монтаж")

 # Optional and non-vlog paths still use the same mechanics and no fake focus.
 var legacy=LIFE.new(); legacy.autosave=false
 var lc=CHANNEL.new(legacy);legacy.minute_hook=lc.on_time_advanced
 lc.create_channel("Обычный ролик")
 expect(lc.start_video("vlog","morning").ok and lc.start_stage("prepare").ok,"Влог можно начать без акцента")
 complete_work(legacy)
 expect(not lc.set_vlog_focus("unknown").ok,"Неизвестный акцент отклонён")
 expect(lc.start_stage("record").ok and not legacy.s.career.work.has("vlog_focus"),"Съёмка без выбора остаётся доступной")
 complete_work(legacy)
 expect(not legacy.s.career.draft.has("vlog_focus"),"Обычная запись не получает выдуманный акцент")
 var other=LIFE.new();other.autosave=false
 var oc=CHANNEL.new(other);other.minute_hook=oc.on_time_advanced
 oc.create_channel("Беседуем")
 oc.start_video("talk","habit");oc.start_stage("prepare");complete_work(other)
 expect(not oc.set_vlog_focus("desk").ok and oc.start_stage("record").ok,"Для других жанров запись не менялась")
 # Tests intentionally keep isolated life/channel pairs; break their callable
 # cycles before concluding so teardown output reflects real runtime issues.
 legacy.minute_hook=Callable()
 other.minute_hook=Callable()
 resumed.minute_hook=Callable()
 g.life.minute_hook=Callable()
 stage.queue_free()
 await frames()
 print("VLOG_CAPTURE57_RESULT ",checks," checks, failures: ",failures)
 quit(0 if failures.is_empty() else 1)
