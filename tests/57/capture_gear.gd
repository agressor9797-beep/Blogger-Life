extends SceneTree
# Official Godot 4.5.1 --headless --path project --fixed-fps 60
# --script ../tests/57/capture_gear.gd (use isolated XDG paths).
const LIFE := preload("res://career/life.gd")
const CHANNEL := preload("res://career/channel.gd")
const DESK := preload("res://career/desktop.gd")
const PHONE := preload("res://career/phone.gd")
var errors:Array[String]=[]
var checks:=0

func _initialize():call_deferred("_exercise")

func expect(good:bool,text:String) -> bool:
 checks+=1
 if not good:errors.append(text);printerr("EQUIP57_FAIL: ",text)
 return good

func make_draft(life,topic:String,idea:String):
 var c=CHANNEL.new(life)
 life.minute_hook=c.on_time_advanced
 c.create_channel("Проверка студии")
 expect(c.start_video(topic,idea).ok,"Старт черновика: "+topic)
 expect(c.start_stage("prepare").ok,"Подготовка: "+topic)
 finish(life)
 return c

func finish(life) -> void:
 var pending:Dictionary=life.activity()
 if not expect(not pending.is_empty(),"Действие запущено"):return
 life.advance_minutes(int(pending.end)-int(life.s.minute))

func sample(gear:Dictionary,topic:String,minute:int,frame:String="waist") -> Dictionary:
 var life=LIFE.new()
 life.autosave=false
 life.s.minute=minute
 life.s.gear.merge(gear,true)
 var c=make_draft(life,topic,"habit" if topic=="talk" else "morning")
 expect(c.set_record_framing(frame).ok,"План доступен: "+frame)
 expect(c.start_stage("record").ok,"Съёмка: "+topic)
 return life.s.career.work

func pointer(control:Control) -> bool:
 if not expect(is_instance_valid(control),"Есть кнопка для клика"):return false
 for i in 4:await process_frame
 var ancestor:Node=control
 while ancestor:
  if ancestor is ScrollContainer:
   ancestor.ensure_control_visible(control);break
  ancestor=ancestor.get_parent()
 for i in 3:await process_frame
 var where:=control.get_global_rect().get_center()
 if not expect(root.get_visible_rect().has_point(where),"Кнопка помещается в телефон / рабочую область: "+control.name):return false
 var down:=InputEventMouseButton.new()
 down.position=where;down.global_position=where
 down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;down.button_mask=MOUSE_BUTTON_MASK_LEFT
 root.push_input(down,true)
 var up:=down.duplicate() as InputEventMouseButton
 up.pressed=false;up.button_mask=0;root.push_input(up,true)
 for i in 3:await process_frame
 return true

func by_text(zone:Control,title:String) -> Button:
 for b in zone.find_children("*","Button",true,false):
  if b.text==title and b.is_visible_in_tree() and not b.disabled:return b
 return null

func _exercise():
 var stock:=sample({},"talk",780)
 var mic:=sample({"mic":1},"talk",780)
 var vlog_stock:=sample({},"vlog",780)
 var vlog_mic:=sample({"mic":1},"vlog",780)
 var day_lamp:=sample({"light":1},"vlog",780)
 var dark:=sample({},"vlog",1310)
 var lit:=sample({"light":1},"vlog",1310)
 var close:=sample({},"talk",780,"close")
 expect(is_equal_approx(float(mic.quality)-float(stock.quality),5.72),"Петличка даёт обычное улучшение и +3 за разговор")
 expect(is_equal_approx(float(vlog_mic.quality)-float(vlog_stock.quality),2.72),"Влогу остаётся обычное улучшение микрофона")
 expect(float(mic.capture.microphone_bonus)>0 and float(vlog_mic.capture.microphone_bonus)==0,"Бонус голоса зависит от темы")
 expect(float(lit.quality)-float(dark.quality)>float(day_lamp.quality)-float(vlog_stock.quality)+3.5,"Свет особенно полезен в темноте")
 expect(lit.capture.low_light>.9 and day_lamp.capture.lamp_bonus==0 and lit.capture.lamp_bonus>4.0,"Условия освещения берутся из игрового времени")
 expect(is_equal_approx(float(close.quality)-float(stock.quality),3.5),"Крупный план действительно усиливает разговорную тему")

 # Genuine legacy format: raw version-1 snapshot with no tripod gear key.
 var legacy=LIFE.new()
 legacy.save_path="user://capture_gear57_legacy"
 legacy.s.profile.created=true
 legacy.s.cash=1500
 legacy.s.gear.erase("tripod")
 var file:=FileAccess.open(legacy.save_path+".a",FileAccess.WRITE)
 file.store_buffer(legacy._pack_snapshot(1));file.close()
 var life=LIFE.new()
 life.save_path=legacy.save_path
 life.autosave=false
 if not expect(life.load_game() and life.s.gear.get("tripod",-1)==0,"Старое сохранение загружается с пустым штативом"):
  quit(1);return
 var c=make_draft(life,"vlog","morning")
 expect(not c.set_record_framing("full").ok and c.record_setup().framing=="waist","Съёмка в полный рост закрыта без штатива")
 expect(not c.set_record_framing("неизвестно").ok,"Неизвестный план отклонён")
 var invalid:Dictionary=life.s.duplicate(true);invalid.gear.tripod=2
 expect(not life._valid_state(invalid),"Сохранения с несуществующим уровнем штатива отклоняются")
 root.size=Vector2i(1280,720)
 var phone=PHONE.new();root.add_child(phone);phone.setup(life,c)
 phone.open_app("gear")
 for i in 8:await process_frame
 await pointer(by_text(phone,"890 ₽"))
 expect(phone.app=="confirm","Магазин открывает настоящее подтверждение")
 var cash:int=life.s.cash
 await pointer(by_text(phone,"Купить · 890 ₽"))
 expect(phone.app=="gear" and life.s.cash==cash-890 and life.s.gear.tripod==1,"Штатив приобретён в телефоне за 890 ₽")
 expect(not life.buy_gear("tripod") and life.s.cash==cash-890,"Ровно одна покупка, следующий уровень не существует")
 phone.queue_free()
 await process_frame

 var desk=DESK.new();root.add_child(desk);desk.setup(life,c)
 desk.open_page("create")
 for i in 4:await process_frame
 var waist_minutes:=int(c.stage_minutes("record"))
 var full:=desk.find_child("Frame_full",true,false) as Button
 if expect(is_instance_valid(full) and not full.disabled,"Новый план открыт после установки"):
  await pointer(full)
 expect(c.record_setup().framing=="full" and c.stage_minutes("record")>waist_minutes,"Выбранный полный план меняет длительность")
 expect(c.record_setup().framing_bonus==5.0,"Влог действительно выигрывает от полного плана")
 var summary:Label=desk.find_child("CaptureGearReadout",true,false)
 expect(is_instance_valid(summary) and summary.text.contains("кадр +5,0"),"Точный бонус показан в симуляции съёмки")
 desk.close_panel();desk.open_page("create")
 expect(c.record_setup().framing=="full","Выбор не сбрасывается при повторном открытии компьютера")
 await pointer(by_text(desk,"Начать съёмку"))
 if not expect(life.s.career.work.get("capture",{}).get("framing","")=="full","Выбранный план взят в реальную работу"):
  quit(1);return
 expect(not c.set_record_framing("close").ok,"План нельзя изменить после начала записи")
 var frozen:Dictionary=life.s.career.work.duplicate(true)
 expect(life.save_game(),"Запись со штативом сохраняется")
 var resumed=LIFE.new()
 resumed.save_path=life.save_path;resumed.autosave=false
 expect(resumed.load_game(),"Запись со штативом восстанавливается")
 var active=CHANNEL.new(resumed);resumed.minute_hook=active.on_time_advanced
 resumed.s.gear.light=3
 finish(resumed)
 expect(resumed.s.career.draft.stage=="edit" and resumed.s.career.draft.capture==frozen.capture and is_equal_approx(float(resumed.s.career.draft.record_score),float(frozen.quality)),"Завершение сохраняет условия начала, а не новое оборудование")
 desk.queue_free()
 await process_frame
 print("EQUIP57_RESULT ",checks," checks, failures: ",errors)
 quit(0 if errors.is_empty() else 1)
