extends SceneTree
# Original studio.tscn and controls. Mouse click input is pushed through the viewport at the global button center.
# Life mutations set up an in-flight job/order. Their timers/needs are checked via the actual game processing pause, not manually ticked.
var stage
var g
var s
var d
var checks=[]
var bad=[]
var snap={}
var path=OS.get_environment("QA57_SCENE")
func _initialize():
 root.size=Vector2i(1280,720)
 launch.call_deferred()
func checkpoint(label:String,good:bool,value:Variant=null)->bool:
 checks.append({"label":label,"ok":good,"observed":value})
 if not good:bad.append(label);print("QA57_FAIL ",label," ",value)
 return good
func frames(n:int=3):
 for i in n:await process_frame
func output():
 if path!="":
  var f=FileAccess.open(path,FileAccess.WRITE)
  if f:f.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"render":RenderingServer.get_current_rendering_method(),"audio":AudioServer.get_driver_name(),"viewport":str(root.get_visible_rect()),"checks":checks,"failed":bad,"limits":"Desktop headless, synthetic pointer; no Android latency, loudspeaker quality or finger ergonomics claim. Fixed 60 simulation FPS, not a performance benchmark."},"  "));f.close()
 print("QA57_END ",checks.size()," checks, failures: ",bad)
 if is_instance_valid(d):d.shutdown()
 if is_instance_valid(stage):stage.queue_free()
 stage=null; g=null; s=null; d=null
 var stop=Time.get_ticks_msec()+570
 while Time.get_ticks_msec()<stop:
  OS.delay_msec(12);await process_frame
 quit(0 if bad.is_empty() else 1)
func streams(base):
 var paths=[]
 for player in base.find_children("*","AudioStreamPlayer",true,false):
  if player.stream and player.playing:paths.append([player.stream.resource_path,float(player.volume_db),String(player.bus)])
 return paths
func plays(rows,keyword:String)->bool:
 for r in rows:
  if String(r[0]).contains(keyword) and float(r[1])>-80:return true
 return false
func sources(base,kind:String)->Array:
 var out=[]
 for p in base.find_children("*",kind,true,false):
  if p.stream: out.append({"name":str(p.name),"path":p.stream.resource_path,"playing":p.playing,"paused":p.stream_paused,"bus":str(p.bus),"xyz":str(p.global_position) if p is Node3D else ""})
 return out
func findbtn(base,needle):
 for b in base.find_children("*","Button",true,false):
  if b.is_visible_in_tree() and not b.disabled and (str(b.text)==needle or str(b.name)==needle):return b
 return null
func click(base,needle:String)->bool:
 var b=findbtn(base,needle)
 if not checkpoint("Кнопка доступна: "+needle,b!=null):return false
 var pos=b.get_global_rect().get_center()
 var m=InputEventMouseMotion.new();m.position=pos;m.global_position=pos;root.push_input(m,true)
 for down in [true,false]:
  var e=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.pressed=down;e.button_index=MOUSE_BUTTON_LEFT;root.push_input(e,true)
  await frames(1)
 await frames(3)
 return true
func state():
 return {"minute":g.life.s.minute,"energy":g.life.s.energy,"satiety":g.life.s.satiety,"cash":g.life.s.cash,"jobs":g.life.s.career.get("work",{}).duplicate(true),"personal":g.life.s.personal_action.duplicate(true),"orders":g.life.s.deliveries.duplicate(true),"fridge":g.life.s.fridge.duplicate(true),"carry":g.life._carry,"pos":str(stage.roam.body.position)}
func boot():
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage);await frames(6)
 g=stage.career_game
 if not checkpoint("Загружен настоящий studio.tscn и модуль №57",g!=null and g.get("audio_session")!=null):return false
 s=g.audio_session;d=s.director
 return true
func openmenu():
 if not await click(stage.roam.hud,"GameMenu"):return false
 return checkpoint("Меню HUD реально ставит SceneTree на паузу",paused and s.is_game_paused() and s.menu.visible and not g.can_process())
func launch():
 if not await boot():output();return
 checkpoint("Чистая установка: титул, карьеры ещё нет",s.title.visible and not g.is_created() and paused and stage.roam==null)
 await frames(100)
 var a=streams(d);checkpoint("Музыка титула воспроизводится в паузе",plays(a,"menu_"),a)
 if not await click(s.title,"Настройки"):output();return
 checkpoint("Настройки доступны до создания",s.menu.visible and paused)
 if not await click(s.menu,"Звук"):output();return
 var controls=s.menu.find_children("*","HSlider",true,false)
 checkpoint("Пять действующих каналов громкости",controls.size()==5,controls.size())
 # Drive one slider by keyboard input after focusing, not by poking audio state.
 var slider=s.menu.find_child("music",true,false)
 if slider:
  var oldval=float(slider.value);slider.grab_focus()
  var k=InputEventKey.new();k.keycode=KEY_LEFT;k.pressed=true;root.push_input(k,true);k.pressed=false;root.push_input(k,true);await frames(3)
  checkpoint("Клавиша на ползунке изменила уровень музыки в микшере",float(slider.value)<oldval and absf(float(d.get_level("music"))-float(slider.value)/100.0)<0.001,[oldval,slider.value,d.get_level("music")])
  slider.value=37.0
  checkpoint("Уровень 37% дошёл до звуковой подсистемы",is_equal_approx(float(d.get_level("music")),.37))
 if not await click(s.menu,"Назад"):output();return
 if not await click(s.menu,"Закрыть"):output();return
 checkpoint("Возврат к титулу без нежелательного старта игры",s.title.visible and paused and not s.menu.visible)
 if not await click(s.title,"Начать игру"):output();return
 checkpoint("Титул → редактор",s.context=="editor" and not paused and stage.panel.root.visible)
 await frames(14);var overlap=streams(d)
 checkpoint("При смене титул → редактор перекрываются две реальные музыкальные дорожки",plays(overlap,"menu_") and plays(overlap,"editor_"),overlap)
 await frames(125)
 var ed=streams(d);checkpoint("В редакторе отдельная композиция",plays(ed,"editor_"),ed)
 if not await click(stage.panel.root,"Начать игру"):output();return
 if not checkpoint("Диалог создания One показан",g.start_dialog!=null and g.start_dialog.visible):output();return
 g.start_dialog.get_ok_button().pressed.emit();await frames(9)
 if not checkpoint("One в квартире; редактор закрыт",g.is_created() and stage.roam!=null and s.context=="world" and not stage.panel.root.visible):output();return
 await frames(145)
 var day=streams(d);checkpoint("Днём в квартире другой трек",plays(day,"day_"),day)
 var env=sources(stage,"AudioStreamPlayer3D")
 var spots={};var count_ambient=0
 for item in env:
  if item.path.contains("/room_tone/"):
   spots[item.xyz]=1
   if item.playing:count_ambient+=1
 checkpoint("В сцене есть разные пространственные источники квартиры",count_ambient>=2 and spots.size()>=2,env)
 checkpoint("Заказ еды действительно в пути",g.life.order_food({"oats":1}) and g.life.s.deliveries.size()==1)
 g.channel.create_channel("Проверка №57")
 var took=false
 for j in g.channel.jobs():
  if j.available and not j.done:took=bool(g.channel.start_job(j.id).get("ok",false));break
 if not checkpoint("Рабочий заказ запущен",took and g.life.is_working()):output();return
 if not await openmenu():output();return
 var prior=state()
 await frames(180)
 checkpoint("180 кадров паузы: не изменились время, потребности, остаток таймера работы, доставка и позиция",prior==state(),{"before":prior,"after":state()})
 if not await click(s.menu,"Настройки"):output();return
 if not await click(s.menu,"Графика"):output();return
 checkpoint("Панель графики работает в паузе",paused and stage.graphics.is_menu_open())
 s.back();await frames(4)
 checkpoint("Закрытие графики вернуло в настройки и сохранило паузу",paused and s.menu.visible and not stage.graphics.is_menu_open())
 if not await click(s.menu,"Управление"):output();return
 checkpoint("Панель чувствительности открылась в паузе",paused and stage.roam.hud.controls_open())
 s.back();await frames(4)
 checkpoint("Закрытие управления вернуло в паузу",paused and s.menu.visible and not stage.roam.hud.controls_open())
 s.back();await frames(4)
 # When a modal opens its settings as entry, back may close rather than go to home.
 if s.menu.visible: s.resume();await frames(1)
 var from=int(g.life.s.minute)
 await frames(70)
 checkpoint("После снятия паузы работа идёт, без скачка на время паузы",int(g.life.s.minute)>from and int(g.life.s.minute)-from<=22,[from,g.life.s.minute])
 var ending=int(g.life.activity().get("end",g.life.s.minute))
 if ending>g.life.s.minute:g.life.advance_minutes(ending-int(g.life.s.minute))
 checkpoint("Доставка после снятия паузы действительно может завершиться",g.life.s.deliveries.is_empty() or int(g.life.s.deliveries[0].due)>int(g.life.s.minute))
 await frames(4)
 if not checkpoint("Начат настоящий сон",g.life.begin_sleep(8)):output();return
 await frames(3)
 if not await openmenu():output();return
 var sleeping=state()
 await frames(120)
 checkpoint("Пауза во время сна: не продвигается ускоренная симуляция",sleeping==state() and sleeping.personal.get("kind")=="sleep",{"before":sleeping,"after":state()})
 if not await click(s.menu,"Сохранить"):output();return
 checkpoint("Кнопка сохранить оставляет игру на паузе",paused and s.menu.visible)
 if not await click(s.menu,"На главный экран"):output();return
 checkpoint("Выход с незавершённым сном ведёт на титул",s.title.visible and paused and not s.menu.visible)
 d.shutdown();stage.queue_free();await frames(6)
 var retire=Time.get_ticks_msec()+570
 while Time.get_ticks_msec()<retire:
  OS.delay_msec(12);await process_frame
 if not await boot():output();return
 checkpoint("Перезапуск восстановил карьеру и уровень звука",s.title.visible and paused and g.is_created() and is_equal_approx(d.get_level("music"),.37) and g.life.activity().get("kind")=="sleep")
 if not await click(s.title,"Продолжить"):output();return
 checkpoint("Продолжить после перезапуска ведёт в квартиру",stage.roam!=null and not paused and s.context=="world")
 # Cross-fades must not restart on every game minute in the shoulder hours.
 g.set_process(false) # Freeze real clock only for injected boundary samples.
 for pair in [[5*60+38,"day"],[20*60+10,"night"]]:
  s.clock_changed(pair[0]);await frames(151)
  var first:Dictionary=d.previous_track.duplicate(true)
  var age=float(d.fade_age)
  for plus in [1,2,3]:
   s.clock_changed(int(pair[0])+plus)
  checkpoint("Треки не запускаются заново в "+str(pair[0])+" минут",age==d.fade_age and first==d.previous_track,{"before":first,"after":d.previous_track,"old_fade":age,"fade":d.fade_age})
 g.set_process(true)
 var now=int(g.life.s.minute);var night=posmod(23*60-posmod(now,1440),1440)
 g.life.advance_minutes(night)
 await frames(150);var ns=streams(d)
 checkpoint("После реального изменения часов включилась ночная композиция",plays(ns,"night_"),ns)
 output()
