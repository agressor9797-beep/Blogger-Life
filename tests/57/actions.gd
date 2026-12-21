extends SceneTree
# Real packed project scene + its actual buttons; event positions are routed through its viewport.
# Movement to station marks and elapsed simulation minutes are advanced explicitly and reported separately.
var stage
var g
var roam
var checks=[]
var failures=[]
var output=OS.get_environment("QA57_ACTIONS")
var failed=false

func _initialize():
    root.size=Vector2i(1280,720)
    run.call_deferred()
func check(name:String,ok:bool,details:Variant={}) ->bool:
    checks.append({"label":name,"ok":ok,"details":details})
    if not ok:
        failed=true;failures.append(name)
        print("UI_FAIL ",name," ",details)
    return ok
func save_report():
    if output!="":
        var f=FileAccess.open(output, FileAccess.WRITE)
        if f:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"method":"Godot real studio.tscn and controls, pointer events for root surface, dialog native buttons pressed, headless; station placements and waits automated, no physical touchscreen claim"},"  "));f.close()
    print("ACTIONS57_RESULT ",checks.size()," checks, failures: ",failures)
    if g and g.audio_session:g.audio_session.director.shutdown()
    stage.queue_free(); stage=null; g=null; roam=null
    var stop=Time.get_ticks_msec()+570
    while Time.get_ticks_msec()<stop:
        OS.delay_msec(12);await process_frame
    quit(1 if failed else 0)

func settle(n:=4):
    for i in n:await process_frame
func nodebtn(base,needle:String):
    for b in base.find_children("*","Button",true,false):
        if b.is_visible_in_tree() and not b.disabled and (str(b.text).contains(needle) or str(b.tooltip_text)==needle or str(b.name)==needle):return b
    return null
func push(p:Vector2,down:bool):
    var motion=InputEventMouseMotion.new();motion.position=p;motion.global_position=p
    root.push_input(motion,true)
    var ev=InputEventMouseButton.new()
    ev.button_index=MOUSE_BUTTON_LEFT;ev.position=p;ev.global_position=p;ev.pressed=down
    root.push_input(ev,true)
func press(base,needle:String) -> bool:
    var b=nodebtn(base,needle)
    if not check("Доступна кнопка: "+needle,b!=null):return false
    var c=b.get_parent()
    while c!=null:
        if c is ScrollContainer:
            c.ensure_control_visible(b)
            break
        c=c.get_parent()
    await settle(3)
    var p=b.get_global_rect().get_center()
    push(p,true)
    await settle(1)
    push(p,false)
    await settle(4)
    return true
func move_to_station(id:String):
    # This verifies proximity/visibility and input but not a human route from the door.
    roam.body.position=roam.career_actions.SITES[id][0]
    for i in 12:await physics_frame
    check("Контекстное действие у "+id,g.nearby==id,{"seen":g.nearby,"position":str(roam.body.position)})
func run():
    var loaded_scene=load("res://studio.tscn")
    stage=loaded_scene.instantiate();root.add_child(stage)
    await settle(6)
    g=stage.career_game
    await press(g.audio_session.title,"Начать игру")
    if not check("Первый запуск: редактор",g!=null and not g.is_created() and stage.roam==null and stage.panel.root.visible):
        save_report();return
    var creator_name="Тест Анны"
    var edit=stage.panel.pane.find_children("*","LineEdit",true,false)
    if not check("Поле имени доступно",edit.size()>0):save_report();return
    var field=edit[0]
    field.text=creator_name;field.text_changed.emit(creator_name)
    await press(stage.panel.root,"Начать игру")
    if not check("Предупреждение перед фиксацией внешности",g.start_dialog!=null and g.start_dialog.visible and g.start_dialog.dialog_text.contains("изменить нельзя")):
        save_report();return
    g.start_dialog.get_cancel_button().pressed.emit()
    await settle()
    check("Отмена сохраняет режим редактирования",not g.is_created() and stage.roam==null)
    await press(stage.panel.root,"Начать игру")
    if not check("Повторное подтверждение доступно",g.start_dialog!=null):save_report();return
    g.start_dialog.get_ok_button().pressed.emit()
    await settle(8)
    roam=stage.roam
    if not check("Открылась квартира с фиксированной внешностью",g.is_created() and roam!=null and not stage.panel.root.visible and g.life.s.profile.appearance.name==creator_name):
        save_report();return
    check("Убраны ручные кнопки времени, диагностики и редактора",not roam.hud.light_button.visible and not roam.hud.diagnostics_button.visible and not roam.hud.exit_button.visible)
    check("На HUD есть пять показателей, время и день",roam.hud.hud_skin57.cash==g.life.START_CASH and roam.hud.stats.text.contains("Сытость") and roam.hud.stats.text.contains("Энергия") and roam.hud.stats.text.contains("Подписчики") and roam.hud.hint.text.contains("День"))
    await press(roam.hud,"Смартфон")
    if not check("Смартфон открывается поверх квартиры",g.phone.visible and g.phone.app=="home"):save_report();return
    await press(g.phone,"Одежда")
    await press(g.phone,"420 ₽")
    if not check("Покупка одежды требует подтверждения",g.phone.app=="confirm" and g.life.s.cash==g.life.START_CASH): save_report();return
    await press(g.phone,"Купить")
    check("Колготки куплены один раз",g.life.s.cash==g.life.START_CASH-420 and "tights" in g.life.s.wardrobe.owned)
    await press(g.phone,"Назад")
    await press(g.phone,"Доставка еды")
    await press(g.phone,"Добавить одну порцию")
    await press(g.phone,"Корзина")
    check("До подтверждения за еду ничего не списано",g.phone.app=="cart" and g.life.s.cash==g.life.START_CASH-420)
    await press(g.phone,"Оплатить")
    check("Доставка оплачена и ожидается",g.life.s.cash==g.life.START_CASH-500 and g.life.s.deliveries.size()==1)
    if g.life.s.deliveries.size()==0:save_report();return
    var target=int(g.life.s.deliveries[0].due)
    g.phone.close_phone();await create_timer(.2).timeout
    await move_to_station("closet")
    await press(roam.hud,"Гардероб")
    if not check("У шкафа открылась примерочная",g.closet.visible):save_report();return
    await press(g.closet,"Колготки")
    check("Покупку можно примерить на 3D-модели",int(stage.state.hosiery)==1)
    await press(g.closet,"Сохранить образ")
    check("Образ сохранён",not g.closet.visible and int(g.life.s.wardrobe.wear.get("hosiery",-1))==1)
    for i in 45:
        if g.last_pose!="closet_exit":break
        await physics_frame
    if not check("Гардероб вернул управление после завершения движения",g.last_pose!="closet_exit"):save_report();return
    g.life.advance_minutes(maxi(0,target-int(g.life.s.minute)),"idle")
    await move_to_station("fridge")
    await press(roam.hud,"Холодильник")
    await press(g.overlay,"Овсянка")
    check("Запущена анимация еды, блюдо зарезервировано",g.life.activity().get("kind","")=="eat" and int(g.life.s.fridge.get("oats",0))==0)
    await settle(30) # actual meal sound is triggered during the movement, not the dialog.
    var act=g.life.activity()
    if not act.is_empty():g.life.advance_minutes(int(act.end)-int(g.life.s.minute),"eat")
    await settle()
    await move_to_station("bed")
    await press(roam.hud,"Кровать")
    await press(g.overlay,"2 ч · Спать")
    check("На кровати выбран двухчасовой сон",g.life.activity().get("kind","")=="sleep")
    # Let the real entry settle and reach its normal cloth cue before this
    # fixture skips the game minutes. Physical exit always runs normally.
    for i in 300:
        if g.bed_phase=="sleep":break
        await physics_frame
    if not check("Сон ускоряется только после укладывания",g.bed_phase=="sleep"):save_report();return
    act=g.life.activity()
    if not act.is_empty():g.life.advance_minutes(int(act.end)-int(g.life.s.minute),"sleep")
    for i in 300:
        if g.bed_phase.is_empty():break
        await physics_frame
    if not check("Управление возвращено после подъёма с кровати",g.bed_phase.is_empty()):save_report();return
    await settle()
    await move_to_station("desk")
    await press(roam.hud,"Компьютер")
    if not check("Рабочий стол открылся, камера и One остаются в квартире",g.pc.visible and roam.cam.current):save_report();return
    await press(g.pc,"Создать канал")
    var ch=g.pc.find_children("*","LineEdit",true,false)
    if not check("На компьютере создаётся канал через поле имени",not ch.is_empty()):save_report();return
    ch[0].text="Канал из квартиры";ch[0].text_changed.emit(ch[0].text)
    await press(g.pc,"Открыть канал")
    check("Название цифрового канала сохранено",g.channel.summary().name=="Канал из квартиры")
    await press(g.pc,"Биржа монтажа")
    await press(g.pc,"Условия заказа")
    await press(g.pc,"Начать заказ")
    check("С ПК принят оплачиваемый заказ",g.channel.summary().work.get("kind","")=="job")
    var dir=g.audio_session.director
    for cue in ["purchase","delivery","closet_open","closet_close","dress","fridge_open","fridge_close","pc_on","ui","chair_sit","cloth","eat"]:
        check("Действие запустило локальный звук "+cue,dir.previous_variant.has(cue),dir.previous_variant.get(cue))
    # Capture selected source files (stream selected by the real cue), not just dispatched events.
    var saw_key_or_mouse=false
    for i in 2:
        await settle(8)
        saw_key_or_mouse=saw_key_or_mouse or dir.previous_variant.has("key") or dir.previous_variant.has("mouse")
    check("Активное рабочее место звучит",saw_key_or_mouse)
    # Restart into exactly this accepted but unpaid work, no free money injected.
    check("Сохранение в середине заказа",g.life.save_game())
    var endm=int(g.channel.summary().work.get("end",0));var money=int(g.life.s.cash)
    g.audio_session.director.shutdown();stage.queue_free();await settle(6)
    var retire=Time.get_ticks_msec()+570
    while Time.get_ticks_msec()<retire:
        OS.delay_msec(12);await process_frame
    stage=loaded_scene.instantiate();root.add_child(stage)
    await settle(8);g=stage.career_game;roam=stage.roam
    await press(g.audio_session.title,"Продолжить");roam=stage.roam
    if not check("Следующий запуск загружает квартиру",g.is_created() and roam!=null and not stage.panel.root.visible):save_report();return
    check("Имя и надетые колготки восстановились",int(stage.state.hosiery)==1 and stage.state.name==creator_name)
    check("Канал и незавершённый платный заказ восстановлены",g.channel.summary().name=="Канал из квартиры" and int(g.channel.summary().work.get("end",-1))==endm and int(g.life.s.cash)==money)
    if endm>int(g.life.s.minute):g.life.advance_minutes(endm-int(g.life.s.minute),"work")
    check("После завершения работы есть оплата и нет занятой станции",int(g.life.s.cash)>money and g.channel.summary().work.is_empty())
    var d=g.audio_session.director
    for cue in ["money","edit_done"]:
        check("Перезагрузка: завершение настоящего заказа даёт звук "+cue,d.previous_variant.has(cue),d.previous_variant.get(cue))
    # A generic notification is deliberately suppressed right after a higher-priority reward.
    OS.delay_msec(420)
    g.life.notify("Проба отдельного сообщения")
    check("Отдельное сообщение смартфона запускает уведомление",d.previous_variant.has("notify"))
    var items=g.channel.topics()
    var topic=items[0].id
    var idea=g.channel.ideas(topic)[0].id
    if check("Старт разработки настоящего ролика",bool(g.channel.start_video(topic,idea).get("ok"))):
        for kind in ["prepare","record","edit"]:
            var r=g.channel.start_stage(kind,1)
            if not check("Старт работы "+kind,r.get("ok",false),r):break
            var end=int(g.life.activity().end)
            g.life.advance_minutes(end-int(g.life.s.minute))
            await settle(4)
        var r=g.channel.publish("Ролик для проверки звука",g.channel.covers()[0].id)
        check("Успешна публикация в карьере",r.get("ok",false))
        for cue in ["record_start","record_end","edit_done","publish"]:
            check("Запись/монтаж/выпуск запустили звук "+cue,d.previous_variant.has(cue),d.previous_variant.get(cue))
    # A rejected publication must not send another publisher event.
    var previous=d.previous_variant.get("publish",-1);var rejected=g.channel.publish("Дубль",g.channel.covers()[0].id)
    check("Отклонённая повторная публикация не создаёт звук успеха",not rejected.get("ok",false) and previous==d.previous_variant.get("publish",-1))
    save_report()
