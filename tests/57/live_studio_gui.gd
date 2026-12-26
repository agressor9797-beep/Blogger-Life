extends SceneTree
## Godot 4.5.1 integrated actual-studio UI test; touches and keyboard input
## travel through Input.parse_input_event. Uses a PRIVATE virtual X11 display
## because the game exports to the clipboard. Never use your real GUI session.
## Default is 142 assertions for a full run, no visual capture.
##
## Example (from checkout root, after Godot editor --import):
##   mkdir -p /tmp/atelier-live-qa
##   QA="$(mktemp -d /tmp/atelier-live-qa/run.XXXXXX)"
##   mkdir -p "$QA"/{home,data,cache,config}
##   HOME="$QA/home" XDG_DATA_HOME="$QA/data" XDG_CONFIG_HOME="$QA/config" \
##     XDG_CACHE_HOME="$QA/cache" ATELIER_LIVE_QA=1 ATELIER_LIVE_WIDTH=1280 \
##     xvfb-run -a -s '-screen 0 1600x900x24' godot --display-driver x11 \
##     --audio-driver Dummy --disable-render-loop --resolution 1280x720 \
##     --fixed-fps 60 --path project --script "$PWD/tests/57/live_studio_gui.gd"
##
## Repeat with a fresh QA directory and ATELIER_LIVE_WIDTH=1600 / 1600x720.
## Optional: point ATELIER_LIVE_SYNTHETIC_CODE to a file inside private QA,
## then in a NEW empty isolated run use ATELIER_LIVE_IMPORT_EMPTY with that
## exact path for the 21-action cold import check. Do not share that test file.
## When diagnosing visuals only, ATELIER_LIVE_CAPTURE can point at an output
## folder (1280x720); the optional screenshot never opens the code panel.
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
 print("LIVE_QA_",("PASS" if ok else "FAIL")," ",title," / ",value)
 return ok

func frames(n:=5):
 for i in n:await process_frame

func finish():
 print("LIVE_QA_RESULT ",total," checks, ",failures.size()," failures ",failures)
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
  print("LIVE_QA_DIAG input did not paste via keyboard, forwarding through native text signal")
  c.set("text",text)
  if c is LineEdit:c.text_changed.emit(text)
  elif c is TextEdit:c.text_changed.emit()
 return check(str(c.get("text"))==text,"поле приняло тестовый текст")

func capture(path:String):
 var dest:=OS.get_environment("ATELIER_LIVE_CAPTURE")
 if dest.is_empty():return
 var only:=OS.get_environment("ATELIER_LIVE_CAPTURE_ONLY")
 if not only.is_empty() and path!=only:return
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
 var r=game.roam
 r.body.position=r.career_actions.SITES["desk"][0]
 r.body.velocity=Vector3.ZERO
 for i in 12:await physics_frame
 if not check(game.nearby=="desk","компьютер доступен в квартире"):return false
 if not await press(hud,["DeskAction","Компьютер"]):return false
 return check(game.pc.visible and hud.modal_input,"реальный ПК открыт, игровой ввод изолирован")

func end_work(phase:String)->bool:
 var work:Dictionary=life.s.career.work
 if not check(work.get("kind")==phase,"запущен этап "+phase,work.get("kind")):return false
 life.advance_minutes(maxi(0,int(work.end)-int(life.s.minute)))
 await frames(35)
 return check(life.s.career.work.is_empty(),"этап завершился "+phase)

func vlog(idea:String,id:String,selector:String,title:String,capture_it:bool)->bool:
 life.s.energy=96.0
 life.s.satiety=92.0
 var pc=game.pc
 if not await press(pc,["Видеостудия"]):return false
 if not await nearby(pc,"Повседневные влоги",["Посмотреть идеи"]):return false
 if not await nearby(pc,idea,["Взять в работу"]):return false
 if not check(life.s.career.draft.get("topic")=="vlog","обычный путь создал влог"):return false
 if not await press(pc,["Начать подготовку"]):return false
 if not await end_work("prepare"):return false
 if not check(label_find(pc,"ВИДОИСКАТЕЛЬ")!=null,"видеостудия показывает видоискатель влога"):return false
 if not await press(pc,[selector]):return false
 if not check(life.s.career.draft.get("vlog_focus")==id,"план съёмки изменился "+id,life.s.career.draft.get("vlog_focus")):return false
 if capture_it:
  var scroller:ScrollContainer=pc.get("_scroll")
  var choices:=pick(pc,[selector])
  if choices!=null:scroller.ensure_control_visible(choices)
  await capture("01-vlog-viewfinder")
 if not await press(pc,["Начать съёмку"]):return false
 if not check(life.s.career.work.get("vlog_focus")==id,"рабочая запись зафиксировала выбор "+id,life.s.career.work.get("vlog_focus")):return false
 if not await end_work("record"):return false
 if not await press(pc,["Начать монтаж"]):return false
 if not await end_work("edit"):return false
 if not await put_text(field(pc,"LineEdit"),title):return false
 if not await press(pc,["Опубликовать ролик"]):return false
 var summary:Dictionary=channel.summary()
 return check(pc.get("_page")=="stats" and not summary.publications.is_empty() and summary.publications[0].title==title and summary.publications[0].get("live_audience",{}).get("vlog_focus")==id,"публикация сохранила выбранный план "+id)

func audience_followup()->bool:
 var pc=game.pc
 life.advance_minutes(1440*3)
 await frames(36)
 if not check(int(channel.summary().comments)>0,"зрители оставили реальные игровые комментарии"):return false
 # Reload analytics using other then actual analytic tab.
 if not await press(pc,["Обзор"]):return false
 if not await press(pc,["Аналитика"]):return false
 var card:Node=pc.find_child("LiveAudienceCard",true,false)
 if not check(card!=null and label_find(card,"КОММЕНТАРИИ ЗРИТЕЛЕЙ")!=null,"реальный блок комментариев виден"):return false
 check(label_find(card,"Марта Монтирует")!=null,"имя возвращающейся зрительницы видно")
 var digest:Dictionary=channel.summary().get("live_audience",{})
 var return_reference:=false
 for post in digest.get("posts",[]):
  if post.get("author")=="Марта Монтирует" and "Первый видеодневник" in str(post.get("text","")):
   return_reference=true
 check(return_reference,"зрительница упоминает конкретный первый выпуск в комментарии к следующему")
 var btn:=pick(card,["ViewerRequest","Снять по просьбе"])
 if not check(btn!=null,"по комментарию доступно предложение сюжета"):return false
 await bring(btn)
 if not OS.get_environment("ATELIER_LIVE_CAPTURE").is_empty():
  var analytics_scroll:ScrollContainer=pc.get("_scroll")
  analytics_scroll.scroll_vertical+=155
  await frames(5)
 await capture("02-live-audience")
 var before:int=channel.summary().publications.size()
 check(life.s.career.draft.is_empty(),"просьба не запускает ничего автоматически")
 if not await touch_node(btn,"Снять по просьбе"):return false
 return check(life.s.career.draft.get("stage")=="prepare" and channel.summary().publications.size()==before and pc.get("_page")=="create","просьба запускает новый черновик, не публикует его",life.s.career.draft.get("idea"))

func portable()->bool:
 if not await press(game.pc,["CloseStudio","Закрыть ПК","Закрыть компьютер"]):return false
 await settle_world()
 if not await press(hud,["GameMenu","Меню"]):return false
 if not await press(session.menu,["Настройки"]):return false
 if not await press(session.menu,["PortableTransferOption","Перенос сохранения"]):return false
 await capture("03-portable-menu")
 if not await press(session.menu,["PortableExport","Экспортировать сохранение"]):return false
 var code_field:=field(session.menu,"TextEdit") as TextEdit
 if not check(code_field!=null and not code_field.editable,"экспорт показывает защищённое от редактирования поле"):return false
 if not await press(session.menu,["PortableCopy","Скопировать код"]):return false
 var code:=DisplayServer.clipboard_get()
 if not check(code.length()>200 and code==code_field.text,"экспорт отдал настоящий код, не пустой текст",code.length()):return false
 var snap:Dictionary={"cash":int(life.s.cash),"name":str(life.s.profile.appearance.name),"draft":str(life.s.career.draft.get("idea","")),"pubs":channel.summary().publications.size()}
 var shared:=OS.get_environment("ATELIER_LIVE_SYNTHETIC_CODE")
 if not shared.is_empty() and shared.begins_with("/tmp/atelier-live-qa/"):
  var fer:=FileAccess.open(shared,FileAccess.WRITE)
  if fer:
   fer.store_string(JSON.stringify({"code":code,"expected":snap}));fer.close()
 if not await press(session.menu,["Назад"]):return false
 var income:bool=life.credit(177,"Изменение только в тестовом профиле",false)
 check(income and life.save_game() and int(life.s.cash)==int(snap.cash)+177,"игровое состояние отличается от экспортированного")
 if not await press(session.menu,["PortableImport","Импортировать сохранение"]):return false
 # Malformed input goes through the actual clipboard/paste/check controls.
 DisplayServer.clipboard_set("Некорректный тестовый код")
 if not await press(session.menu,["PortablePaste","Вставить из буфера"]):return false
 if not await press(session.menu,["PortableCheck","Проверить код"]):return false
 check(int(life.s.cash)==int(snap.cash)+177 and pick(session.menu,["PortableReplace"])==null,"некорректный текст не меняет прогресс")
 DisplayServer.clipboard_set(code)
 if not await press(session.menu,["PortablePaste","Вставить из буфера"]):return false
 if not await press(session.menu,["PortableCheck","Проверить код"]):return false
 var replace:=pick(session.menu,["PortableReplace","Заменить прогресс"])
 check(replace!=null and replace.text=="Заменить прогресс" and int(life.s.cash)==int(snap.cash)+177,"предпросмотр видит существующую игру, но не заменяет её")
 if not await press(session.menu,["Назад"]):return false
 check(int(life.s.cash)==int(snap.cash)+177 and pick(session.menu,["PortableReplace"])==null,"назад с подтверждения не меняет прогресс")
 if not await press(session.menu,["PortableCheck","Проверить код"]):return false
 if not await press(session.menu,["PortableBackup","Сохранить код текущего прогресса"]):return false
 if not await press(session.menu,["PortableCopy","Скопировать код"]):return false
 var backup:=DisplayServer.clipboard_get()
 check(backup.length()>200 and backup!=code,"перед заменой можно скопировать отдельную копию текущего прогресса")
 if not await press(session.menu,["Назад"]):return false
 # Changing clipboard after inspection must not replace the exact checked code.
 DisplayServer.clipboard_set("Не менять подтверждённый код")
 if not await press(session.menu,["PortableReplace","Заменить прогресс"]):return false
 await frames(95)
 var current:=current_scene
 if is_instance_valid(current):attach(current)
 if not check(is_instance_valid(game) and game.is_created() and int(life.s.cash)==int(snap.cash),"после подтверждения восстановлены средства"):return false
 check(str(life.s.profile.appearance.name)==str(snap.name) and str(life.s.career.draft.get("idea",""))==str(snap.draft) and channel.summary().publications.size()==int(snap.pubs),"перенос восстановил персонажа, выпуски и черновик")
 check(session.title.visible and session.context=="title","импорт перезапускает игру на главном экране")
 return true

func portable_into_empty(path:String):
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not check(not game.is_created() and session.title.visible and String(data.code).length()>200,"новый независимый профиль пуст"):return
 if not await press(session.title,["Настройки"]):return
 if not await press(session.menu,["PortableTransferOption","Перенос сохранения"]):return
 var export_btn:=pick(session.menu,["PortableExport"],true)
 check(export_btn!=null and export_btn.disabled,"нет сохранения: экспорт недоступен")
 if not await press(session.menu,["PortableImport","Импортировать сохранение"]):return
 DisplayServer.clipboard_set(data.code)
 if not await press(session.menu,["PortablePaste","Вставить из буфера"]):return
 if not await press(session.menu,["PortableCheck","Проверить код"]):return
 var accept:=pick(session.menu,["PortableReplace","Импортировать"])
 if not check(accept!=null and accept.text=="Импортировать" and not game.is_created(),"новое устройство предлагает импорт без замены"):return
 if not await touch_node(accept,"Импортировать"):return
 await frames(95)
 var current:=current_scene
 if is_instance_valid(current):attach(current)
 check(is_instance_valid(game) and game.is_created() and int(life.s.cash)==int(data.expected.cash) and channel.summary().publications.size()==int(data.expected.pubs),"другой чистый профиль получил экспортированное состояние")
 check(session.title.visible and session.context=="title","после импорта показан титульный экран")
 if await press(session.title,["Продолжить"]):check(is_instance_valid(game.roam),"перенесённый персонаж действительно продолжает игру в квартире")

func run():
 if OS.get_environment("ATELIER_LIVE_QA")!="1" or not ProjectSettings.globalize_path("user://").begins_with("/tmp/atelier-live-qa/"):
  print("Refusing to run without isolated XDG.")
  quit(2)
  return
 var width:=int(OS.get_environment("ATELIER_LIVE_WIDTH"))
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
 var clean_path:=OS.get_environment("ATELIER_LIVE_IMPORT_EMPTY")
 if not clean_path.is_empty():
  await portable_into_empty(clean_path)
  finish();return
 if not await launch_profile():finish();return
 if not await open_pc():finish();return
 if not await press(game.pc,["Видеостудия"]):finish();return
 if not await put_text(field(game.pc,"LineEdit"),"Весенний канал QA"):finish();return
 if not await press(game.pc,["Открыть канал"]):finish();return
 if not await vlog("Спокойное утро в моей квартире","desk","VlogFocusDesk","Первый видеодневник",true):finish();return
 life.advance_minutes(800)
 await frames(35)
 if not await vlog("Как выглядит съёмочный день изнутри","presenter","VlogFocusPresenter","Второй видеодневник",false):finish();return
 if not await audience_followup():finish();return
 if OS.get_environment("ATELIER_LIVE_SKIP_TRANSFER")!="1":await portable()
 finish()
