extends SceneTree
## Actual studio/apartment with synthetic native finger events, release Godot 4.5.1.
## Use tests/57/run_hygiene_gui.sh with a private X11 server and isolated XDG.
## ATELIER_HYGIENE_NAV_ONLY=1 validates path geometry against the original build.
## No test code or previously exported player data is sent anywhere.
var stage
var game
var session
var hud
var life
var channel
var total:=0
var failures:Array[String]=[]

func _initialize():
 run.call_deferred()

func check(ok:bool,title:String,value:Variant="")->bool:
 total+=1
 if not ok:failures.append(title)
 print("HYGIENE_QA_",("PASS" if ok else "FAIL")," ",title," / ",value)
 return ok

func frames(n:=5):
 for i in n:await process_frame

func finish():
 print("HYGIENE_QA_RESULT ",total," checks, ",failures.size()," failures ",failures)
 if is_instance_valid(game) and is_instance_valid(session):session.director.shutdown()
 if is_instance_valid(stage):stage.queue_free()
 game=null;session=null;stage=null;hud=null;life=null;channel=null
 await frames(15)
 quit(0 if failures.is_empty() else 1)

func attach(stage_node):
 stage=stage_node
 game=stage.get("career_game")
 if is_instance_valid(game):
  session=game.audio_session
  life=game.life
  channel=game.channel
  life.real_seconds_per_game_hour=7200.0

func pick(base:Node,labels:Array,allow_inactive:=false)->Button:
 if not is_instance_valid(base):return null
 for n in base.find_children("*","Button",true,false):
  var b:=n as Button
  if not b.is_visible_in_tree() or (b.disabled and not allow_inactive):continue
  if b.text.strip_edges() in labels or str(b.name) in labels or b.tooltip_text in labels:return b
  for x in labels:
   if b.text.begins_with(str(x)+" ·") or b.text.begins_with(str(x)+" ("):return b
 return null

func label_find(base:Node,value:String)->Label:
 if not is_instance_valid(base):return null
 for n in base.find_children("*","Label",true,false):
  if n.is_visible_in_tree() and value.to_lower() in n.text.to_lower():return n
 return null

func bring(c:Control):
 var ancestor:=c.get_parent()
 while ancestor!=null and ancestor!=root:
  if ancestor is ScrollContainer:
   ancestor.ensure_control_visible(c)
   break
  ancestor=ancestor.get_parent()
 await frames(4)

func touch_at(p:Vector2):
 for value in [true,false]:
  var e:=InputEventScreenTouch.new()
  e.index=0;e.position=p;e.pressed=value
  Input.parse_input_event(e)
  Input.flush_buffered_events()
  await frames(3)
 await frames(11)

func touch_node(b:Control,description:String)->bool:
 if not check(is_instance_valid(b),"контрол доступен: "+description):return false
 await bring(b)
 if not check(is_instance_valid(b) and root.get_visible_rect().has_point(b.get_global_rect().get_center()),"контрол на экране: "+description):return false
 await touch_at(b.get_global_rect().get_center())
 return true

func press(base:Node,labels:Array)->bool:
 return await touch_node(pick(base,labels),str(labels))

func nearby(base:Node,phrase:String,buttons:Array)->bool:
 var l:=label_find(base,phrase)
 if not check(l!=null,"подпись найдена "+phrase):return false
 var node:Node=l.get_parent()
 while node!=null and node!=base:
  var btn:=pick(node,buttons)
  if btn!=null:return await touch_node(btn,phrase)
  node=node.get_parent()
 return check(false,"кнопка возле "+phrase,buttons)

func field(base:Node,kind:String)->Control:
 for n in base.find_children("*",kind,true,false):
  if n is Control and n.is_visible_in_tree():return n
 return null

func put_text(c:Control,text:String)->bool:
 if not await touch_node(c,"поле ввода"):return false
 DisplayServer.clipboard_set(text)
 for value in [true,false]:
  var key:=InputEventKey.new()
  key.keycode=KEY_V;key.pressed=value;key.ctrl_pressed=true
  Input.parse_input_event(key);Input.flush_buffered_events()
  await frames(2)
 await frames(6)
 if str(c.get("text"))!=text:
  print("HYGIENE_QA_DIAG input did not paste via keyboard, forwarding through native text signal")
  c.set("text",text)
  if c is LineEdit:c.text_changed.emit(text)
  elif c is TextEdit:c.text_changed.emit()
 return check(str(c.get("text"))==text,"поле приняло тестовый текст")

func capture(path:String, alternate_dest:=""):
 var dest:=alternate_dest if not alternate_dest.is_empty() else OS.get_environment("ATELIER_HYGIENE_CAPTURE")
 if dest.is_empty():return
 var only:=OS.get_environment("ATELIER_HYGIENE_CAPTURE_ONLY")
 if alternate_dest.is_empty() and not only.is_empty() and path!=only:return
 await frames(4)
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 if not check(not image.is_empty() and image.get_size()==Vector2i(1280,720),"рендер "+path,image.get_size()):return
 check(image.save_png(dest.path_join(path+".png"))==OK,"сохранён кадр "+path)

func settle_world():
 for step in 120:
  if not hud.modal_input:return
  await process_frame

func launch_profile()->bool:
 if not await press(session.title,["Начать игру"]):return false
 if not check(session.context=="editor" and not game.is_created(),"новый игрок попал в редактор"):return false
 if not await press(stage.panel.root,["Начать игру"]):return false
 if not check(is_instance_valid(game.start_dialog) and game.start_dialog.visible,"создание подтверждается"):return false
 # Godot's nested native Window lives in its own viewport.
 game.start_dialog.get_ok_button().pressed.emit()
 await frames(16)
 if not check(game.is_created() and is_instance_valid(game.roam),"открылась сцена квартиры"):return false
 hud=game.roam.hud
 return true

func open_pc()->bool:
 await settle_world()
 if not await navigate([Vector3(.32,0,-.52),Vector3(.18,0,-.93)]):return false
 if not check(game.nearby=="desk","компьютер доступен в квартире"):return false
 if not await press(hud,["DeskAction","Компьютер"]):return false
 return check(game.pc.visible and hud.modal_input,"реальный ПК открыт, игровой ввод изолирован")


const BATH_HALL := Vector3(1.48,0,2.22)
const BATH_CENTER := Vector3(2.58,0,2.22)
const TOILET := Vector3(3.013,0,2.88)
const SHOWER := Vector3(3.46,0,1.81)
const BED_HALL := Vector3(-.84,0,.55)
const BED_ENTRY := Vector3(-2.01,0,.62)
const CLOSET_MIDDLE := Vector3(-2.56,0,.90)
const CLOSET := Vector3(-3.48,0,1.04)
const RELOAD_TITLES := ["Продолжить"]

func emit_touch(index:int, point:Vector2, pressed:bool):
 var e:=InputEventScreenTouch.new()
 e.index=index;e.position=point;e.pressed=pressed
 Input.parse_input_event(e);Input.flush_buffered_events()

func drag_finger(index:int, from:Vector2, to:Vector2):
 var e:=InputEventScreenDrag.new()
 e.index=index;e.position=to;e.relative=to-from
 e.screen_relative=to-from
 Input.parse_input_event(e);Input.flush_buffered_events()

func point_delta(target:Vector3)->Vector3:
 var current:Vector3=game.roam.body.position
 return Vector3(target.x-current.x,0,target.z-current.z)

func walk_to(target:Vector3, tolerance:=.18)->bool:
 await settle_world()
 var start:Vector3=game.roam.body.position
 if not check(not hud.modal_input,"палец двигается только в игровом мире",target):return false
 var center:Vector2=hud.stick_center()
 var last:=center
 emit_touch(0,center,true)
 await frames(2)
 if hud.move_id != 0:
  emit_touch(0,center,false)
  return check(false,"джойстик принял палец",center)
 var reached:=false
 for turn in 60:
  var offset:=point_delta(target)
  if offset.length()<=tolerance:
   reached=true;break
  var local:=offset.rotated(Vector3.UP,-float(game.roam.movement_yaw()))
  var gain:=clampf(offset.length()*1.28,.32,1.0)
  var next:=center+Vector2(local.x,local.z).normalized()*float(hud.touch_radius)*gain
  drag_finger(0,last,next)
  last=next
  await frames(5)
 emit_touch(0,last,false)
 await frames(22)
 var finish_pos:Vector3=game.roam.body.position
 return check(reached and point_delta(target).length()<=tolerance+.17 and hud.move_id==-1 and hud.stick.is_zero_approx(),
   "дошли пальцем и отпустили джойстик",str(start)+" -> "+str(finish_pos)+" (цель "+str(target)+")")

func navigate(goals:Array)->bool:
 for target in goals:
  if not await walk_to(target):return false
 return true

func fixture(name:String,caption:String)->bool:
 if not check(game.nearby==name and hud.action_button.visible and hud.action_caption==caption,
   "реальный контекст "+caption,game.nearby):return false
 if not await touch_node(hud.action_button,caption):return false
 return check(game.current_panel==name and game.overlay.visible and hud.modal_input,
     "открылось окно "+caption,game.current_panel)

func walking_possible()->bool:
 return is_instance_valid(game.roam) and not hud.modal_input and not life.is_busy()

func check_gauge(expected:float, detail:String)->bool:
 var skin:RefCounted=hud.hud_skin57
 if not check(skin != null and skin.has_method("hygiene_rect"),"есть отдельный индикатор гигиены HUD"):return false
 var rect:Rect2=skin.hygiene_rect(hud.gutter())
 check(root.get_visible_rect().encloses(rect) and rect.size.x>40.0 and rect.size.y>=20.,
  "индикатор гигиены внутри safe area",rect)
 check(not rect.intersects(hud.game_menu_button.get_global_rect())
    and not rect.intersects(hud.phone_button.get_global_rect()),
   "гигиена не перекрывает элементы управления",rect)
 return check(int(skin.get("hygiene"))==roundi(expected),detail,skin.get("hygiene"))

func begin_action(kind:String, button_id:String, caption:String, length:int)->bool:
 if not await press(game.overlay,[button_id,caption]):return false
 var current:Dictionary=life.activity()
 return check(current.get("kind")==kind and int(current.get("end",-1))-int(life.s.minute)==length
    and not game.overlay.visible and not hud.action_button.visible,
    "действие имеет таймер, а не мгновенный эффект",current)

func finish_naturally(kind:String)->bool:
 var before:int=int(life.s.minute)
 life.real_seconds_per_game_hour=60.
 for step in 480:
  if not life.is_busy():break
  await process_frame
 life.real_seconds_per_game_hour=7200.
 await frames(17)
 return check(life.activity().is_empty() and int(life.s.minute)>before,
  "физическое течение игрового времени завершило "+kind,int(life.s.minute)-before)

func towel_visible()->bool:
 var explicit:Node=stage.find_child("BathTowel",true,false)
 if explicit==null:explicit=stage.find_child("*Towel*",true,false)
 return explicit is Node3D and explicit.is_visible_in_tree()

func towels(expected:bool, description:String)->bool:
 return check(towel_visible()==expected,description,
  "видимое полотенце: "+str(towel_visible()))

func old_portable(path:String)->bool:
 if path.is_empty():return true
 if not check(path.begins_with("/tmp/atelier-live-qa/") and FileAccess.file_exists(path),
   "изолированный тестовый экспорт старой сборки доступен"):return false
 var value:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not check(value is Dictionary and str(value.get("code","")).length()>200,
    "тестовый экспорт сделан до введения гигиены"):return false
 var code:String=value.get("code","")
 if not await press(hud,["GameMenu","Меню"]):return false
 if not await press(session.menu,["Настройки"]):return false
 if not await press(session.menu,["PortableTransferOption","Перенос сохранения"]):return false
 if not await press(session.menu,["PortableImport","Импортировать сохранение"]):return false
 DisplayServer.clipboard_set(code)
 if not await press(session.menu,["PortablePaste","Вставить из буфера"]):return false
 if not await press(session.menu,["PortableCheck","Проверить код"]):return false
 if not check(is_instance_valid(pick(session.menu,["PortableReplace"])),
    "старый код успешно прошёл проверку"):return false
 if not await press(session.menu,["PortableReplace","Заменить прогресс"]):return false
 await frames(95)
 if not check(is_instance_valid(current_scene) and current_scene!=stage,
   "назад на титульный экран после импорта"):return false
 attach(current_scene)
 if not check(game.is_created() and int(life.s.cash)==int(value.expected.cash)
   and channel.summary().publications.size()==int(value.expected.pubs),
   "перенос восстановил кошелёк и публикации до гигиены"):return false
 check(float(life.s.get("hygiene",-1.))>=0.,"старый код дополнен разумной гигиеной",life.s.get("hygiene"))
 if not await press(session.title,RELOAD_TITLES):return false
 hud=game.roam.hud
 return towels(false,"после старого кода мы одеты, а не в полотенце")

func run():
 var isolated:=ProjectSettings.globalize_path("user://")
 if OS.get_environment("ATELIER_HYGIENE_QA")!="1" or not (
    isolated.contains("/hygiene57/qa-local/") or isolated.begins_with("/tmp/atelier-hygiene-qa/")):
  print("Refusing to run without isolated XDG.")
  quit(2)
  return
 var width:=int(OS.get_environment("ATELIER_HYGIENE_WIDTH"))
 if width not in [1280,1600]:width=1280
 root.size=Vector2i(width,720)
 Input.use_accumulated_input=false
 Input.set_emulate_mouse_from_touch(true)
 Input.set_emulate_touch_from_mouse(true)
 var world:Node=load("res://studio.tscn").instantiate()
 root.add_child(world)
 current_scene=world
 await frames(9)
 if not check(root.get_visible_rect().size==Vector2(width,720),"реальный viewport",root.get_visible_rect().size):finish();return
 attach(world)
 if not check(is_instance_valid(game) and is_instance_valid(session),"игровой контроллер загрузился"):finish();return
 if not await launch_profile():finish();return
 if OS.get_environment("ATELIER_HYGIENE_NAV_ONLY")=="1":
  await nav_smoke()
 else:
  await hygiene()
 finish()

func nav_smoke():
 if not await navigate([Vector3(.93,0,1.66),BATH_HALL,BATH_CENTER,TOILET,SHOWER]):return
 if not await navigate([BATH_CENTER,BATH_HALL,Vector3(.42,0,1.22),BED_HALL,BED_ENTRY,CLOSET_MIDDLE,CLOSET]):return
 check(game.nearby=="closet","маршрут действительно дошёл до реального шкафа",game.nearby)

func hygiene():
 check(float(life.s.get("hygiene",-1.))>=0.,"существует стартовая гигиена",life.s.get("hygiene"))
 var h0:float=float(life.s.get("hygiene",0.))
 life.advance_minutes(7*60)
 await frames(12)
 var dirty:float=float(life.s.get("hygiene",0.))
 if not check(dirty<h0,"гигиена естественно снижается с течением часов",str(h0)+"→"+str(dirty)):return
 if not check_gauge(dirty,"число HUD совпадает с текущей гигиеной"):return
 check(not hud.action_button.visible or hud.action_caption not in ["Туалет","Душ"],
       "санузел нельзя использовать из другой комнаты")
 if not await navigate([Vector3(.93,0,1.66),BATH_HALL,BATH_CENTER,TOILET]):return
 if not await fixture("toilet","Туалет"):return
 if not await press(game.overlay,["BathroomBack","Назад"]):return
 if not check(walking_possible() and is_equal_approx(float(life.s.hygiene),dirty),
    "Назад закрывает окно, ничего не запуская"):return
 if not await fixture("toilet","Туалет"):return
 if not await begin_action("toilet","UseToilet","Воспользоваться туалетом",6):return
 await frames(35)
 if not check(life.activity().get("kind")=="toilet" and is_equal_approx(float(life.s.hygiene),dirty),
   "до завершения туалет не начисляет гигиену"):return
 if not await finish_naturally("toilet"):return
 var after_toilet:float=float(life.s.hygiene)
 check(after_toilet<=dirty and after_toilet>=dirty-1.0,"туалет не заменяет душ: гигиена меняется только течением времени",after_toilet)
 if not towels(false,"после туалета персонаж не переоделся"):return
 if not await navigate([SHOWER]):return
 if not await fixture("shower","Душ"):return
 if not OS.get_environment("ATELIER_HYGIENE_CAPTURE").is_empty():
  # Allow the prior toilet completion toast to expire before the display frame.
  await frames(315)
 await capture("01-shower-prompt")
 if not await begin_action("shower","UseShower","Принять душ",12):return
 await frames(48)
 if not towels(false,"до конца таймера персонаж в обычной одежде"):return
 var before_clothes:Dictionary=life.s.wardrobe.wear.duplicate(true)
 if OS.get_environment("ATELIER_HYGIENE_RELOAD_ACTIVE")=="1":
  if not await reload_active_shower():return
 if not await finish_naturally("shower"):return
 var after_shower:float=float(life.s.hygiene)
 check(after_shower>=after_toilet and after_shower<=100. and after_shower>=90.,
       "душ восстанавливает гигиену, не превышая 100%",after_shower)
 if not check_gauge(after_shower,"индикатор обновился по завершении душа"):return
 if not check(bool(life.s.get("towel_mode",false)),"после душа сохранено состояние полотенца"):return
 if OS.get_environment("ATELIER_HYGIENE_MODEL_ONLY")=="1":return
 if not towels(true,"после душа надето видимое полотенце"):return
 check(life.s.wardrobe.wear==before_clothes,"душ не переписал комплект в гардеробе")
 if not await navigate([BATH_CENTER,BATH_HALL,Vector3(.43,0,1.22)]):return
 if not towels(true,"полотенце остаётся надетым после реального движения"):return
 await capture("02-towel-in-apartment")
 var front:=OS.get_environment("ATELIER_HYGIENE_FRONT_DIR")
 if not front.is_empty():
  await orbit_to_front()
  await capture("towel-front-private",front)
 if not await press(hud,["CareerPhone","Смартфон"]):return
 var grime:Node=game.phone.find_child("PhoneHygiene",true,false)
 if not check(grime!=null and grime.is_visible_in_tree(),
    "смартфон показывает третий индикатор потребностей"):return
 var meter:ProgressBar=game.phone.get("_vital_bars").get("hygiene")
 check(meter!=null and roundi(meter.value)==roundi(after_shower),
    "показания HUD и смартфона совпадают",meter.value if meter!=null else -1.)
 if not await press(game.phone,["ClosePhone","Закрыть смартфон","Закрыть"]):return
 if not towels(true,"телефон не переодевает персонажа"):return
 if not await restart_real():return
 if not towels(true,"полотенце отображается из реального сохранения после загрузки"):return
 if not check_gauge(float(life.s.hygiene),"гигиена восстановилась в HUD из сохранения"):return
 check(life.s.wardrobe.wear==before_clothes,"старый комплект загружен отдельно от полотенца")
 if not await navigate([BED_HALL,BED_ENTRY,CLOSET_MIDDLE,CLOSET]):return
 if not await open_closet():return
 check(pick(game.closet,["DressSelected"],true).disabled,"до примерки выбранный комплект недоступен")
 if not await try_alternate_outfit():return
 check(bool(life.s.get("towel_mode",false)) and life.s.wardrobe.wear==before_clothes,
  "примерка в шкафу не меняет режим и сохранённую одежду до принятия")
 if not await press(game.closet,["Отмена"]):return
 if not towels(true,"Отмена в гардеробе оставляет полотенце"):return
 if not await open_closet():return
 var selection:=OS.get_environment("ATELIER_HYGIENE_DRESS_SELECTED")=="1"
 if not await dress_at_closet(selection):return
 if not check((life.s.wardrobe.wear!=before_clothes)==selection,"шкаф сохранил правильный (старый или выбранный) комплект"):return
 if not towels(false,"переодевание у настоящего шкафа снимает полотенце"):return
 if not await restart_real():return
 if not towels(false,"переодевание сохраняется после повторного запуска сцены"):return
 await old_portable(OS.get_environment("ATELIER_HYGIENE_OLD_CODE"))


func reload_active_shower()->bool:
 var activity:Dictionary=life.activity().duplicate(true)
 if not check(reload_current_scene()==OK,"имитируем перезапуск, не завершая душ"):return false
 await frames(85)
 attach(current_scene)
 if not check(life.activity()==activity and not bool(life.s.get("towel_mode",false)),
    "незавершённый душ восстановился с тем же концом, без награды"):return false
 if not await press(session.title,RELOAD_TITLES):return false
 hud=game.roam.hud
 return check(Vector2(point_delta(SHOWER).x,point_delta(SHOWER).z).length()<.24,
  "незавершённое действие вернуло персонажа к душу",game.roam.body.position)

func orbit_to_front():
 var target:float=game.roam.facing
 var amount:float=-angle_difference(float(game.roam.yaw),target)/.0053
 var start:=Vector2(root.size.x*(.52 if amount>0. else .94),root.size.y*.48)
 var end:=start+Vector2(amount,0)
 emit_touch(0,start,true)
 await frames(4)
 drag_finger(0,start,end)
 await frames(5)
 emit_touch(0,end,false)
 await frames(36)
 check(absf(angle_difference(float(game.roam.yaw),target))<.04,"поворотом камеры проверен передний вид полотенца")

func restart_real()->bool:
 var old=stage
 if not await press(hud,["GameMenu","Меню"]):return false
 if not await press(session.menu,["На главный экран"]):return false
 if not check(session.context=="title" and session.title.visible,"обычный выход сохранил игру и показал меню"):return false
 if not check(reload_current_scene()==OK,"новая сцена перечитывает данные с диска"):return false
 await frames(90)
 if not check(current_scene!=old and is_instance_valid(current_scene),
   "главный экран действительно перечитал сохранение"):return false
 attach(current_scene)
 if not await press(session.title,RELOAD_TITLES):return false
 if not check(is_instance_valid(game.roam),"Продолжить вернуло персонажа в квартиру"):return false
 hud=game.roam.hud
 await settle_world()
 return true

func open_closet()->bool:
 for i in 45:
  if game.last_pose!="closet_exit":break
  await physics_frame
 if not check(game.nearby=="closet","гардероб доступен именно у физического шкафа",game.nearby):return false
 if not await touch_node(hud.action_button,"Шкаф"):return false
 return check(game.closet.visible and hud.modal_input,"действительный шкаф открылся")

func try_alternate_outfit()->bool:
 var card_name:String=str(game.items["Noir"].get("name",""))
 var select:Button
 for b in game.closet.rows.find_children("*","Button",true,false):
  if b.text.ends_with(card_name):select=b;break
 if not await touch_node(select,"альтернативный бесплатный верх"):return false
 var accept:=pick(game.closet,["DressSelected"],true)
 return check(accept!=null and not accept.disabled and game.closet.selected.get("id")=="Noir",
   "выбрали действительную другую вещь в шкафу",game.closet.selected.get("id"))

func dress_at_closet(selection:bool)->bool:
 if selection:
  if not await try_alternate_outfit():return false
  return await press(game.closet,["DressSelected","Надеть выбранное"])
 return await press(game.closet,["RestorePreviousOutfit","Надеть прежний комплект"])
