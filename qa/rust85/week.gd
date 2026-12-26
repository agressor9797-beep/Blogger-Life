extends SceneTree
## Независимый регрессионный тест №56. НЕ использует сохранение игрока.
## godot --headless --path project -s res://tests/test_career56_e2e.gd
## QA56_REPORT=/absolute/path.json for machine-readable evidence.

const Life = preload("res://career/life.gd")
const Channel = preload("res://career/channel.gd")
var life
var channel
var checks: Array = []
var failures: Array = []
var days: Array = []
var directory: String
var suit_food: String
var food_price: int
var training_jobs := 0
var made_videos := 0
var saved_and_loaded := 0
var gear_upgrades := 0
var food_orders := 0
var meals_eaten := 0
var hot_meals := 0

func _initialize():
    directory = "user://qa56_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
    var ok = run_scenario()
    var result = {"scenario":"7 игровых дней в модели №56; без редактирования баланса в основном прохождении", "engine":Engine.get_version_info().string,"completed":ok,"checks":checks,"failures":failures,"days":days,"freelance_jobs":training_jobs,"videos":made_videos,"gear_upgrades":gear_upgrades,"food_orders":food_orders,"meals":meals_eaten,"reloads":saved_and_loaded}
    var dest = OS.get_environment("QA56_REPORT")
    if dest != "":
        var f = FileAccess.open(dest,FileAccess.WRITE)
        if f: f.store_string(JSON.stringify(result,"  ")); f.close()
        else: print("QA56 warning: report could not be written")
    for er in failures: print("QA56 FAIL ",er)
    print("QA56_RESULT ",JSON.stringify({"done":ok,"assertions":checks.size(),"daily_entries":days.size(),"failures":failures.size(),"videos":made_videos,"jobs":training_jobs,"first_gear":gear_upgrades,"orders":food_orders,"meals":meals_eaten,"reloads":saved_and_loaded}))
    quit(0 if ok and failures.is_empty() else 1)

func claim(label:String,v:bool,details:Variant={}) -> bool:
    checks.append({"label":label,"ok":v,"details":details})
    if not v: failures.append({"label":label,"details":details})
    return v

func fresh(path:String):
    life=Life.new()
    life.background_autosave=true
    life.save_path=directory+"/"+path+".json"
    channel=Channel.new(life)
    life.minute_hook=channel.on_time_advanced

func restart():
    life.finish_autosave()
    var p=life.save_path
    var prev=life.s.duplicate(true)
    life=Life.new()
    life.background_autosave=true
    life.save_path=p
    if not claim("Чтение сохранения",life.load_game()): return false
    channel=Channel.new(life)
    life.minute_hook=channel.on_time_advanced
    saved_and_loaded+=1
    # Godot JSON can read integer counts as floats. Compare semantically.
    var ok=true
    for k in ["minute","cash","energy","satiety"]:
        ok=ok and is_equal_approx(float(life.s.get(k,-99)),float(prev.get(k,-100)))
    for k in ["deliveries","ledger","notices"]:
        ok=ok and life.s[k].size()==prev[k].size()
    for k in ["profile","wardrobe","fridge","gear","career"]:
        ok=ok and equal_saved(life.s[k],prev[k])
    return claim("Перезапуск сохраняет деньги, время, внешность, одежду, технику, заказы, рабочую сессию и канал",ok)

func equal_saved(a:Variant,b:Variant) -> bool:
    if (a is float or a is int) and (b is float or b is int): return is_equal_approx(float(a),float(b))
    if a is Dictionary and b is Dictionary:
        if a.size()!=b.size(): return false
        for k in a:
            if not b.has(k) or not equal_saved(a[k],b[k]): return false
        return true
    if a is Array and b is Array:
        if a.size()!=b.size(): return false
        for i in a.size():
            if not equal_saved(a[i],b[i]): return false
        return true
    return a==b

func finish(with_reload:=false) -> bool:
    var w:Dictionary=channel.summary().get("work",{})
    if not claim("Действие занимает положительное игровое время",w.has("end") and int(w.end)>int(life.s.minute),w):return false
    var remain=int(w.end)-int(life.s.minute)
    if with_reload and remain>2:
        life.advance_minutes(1,"work")
        if not claim("Сохранение незавершённой работы",life.save_game()) or not restart(): return false
        remain=int(channel.summary().work.end)-int(life.s.minute)
    life.advance_minutes(remain,"work")
    return claim("Работа завершилась ровно в назначенный срок",channel.summary().work.is_empty(),channel.summary().get("work",{}))

func accepted(result) ->bool:
    return result is Dictionary and bool(result.get("ok",false))

func choose_food() -> String:
    var best=""
    var best_ratio=0.0
    for key in life.FOOD:
        var it=life.FOOD[key]
        var ratio=float(it.satiety)/maxf(1.0,float(it.price))
        if ratio>best_ratio:best=key; best_ratio=ratio
    return best

func deliver_food(verify_reload:=false) ->bool:
    var cart={}
    cart[suit_food]=1
    if int(life.s.cash)<food_price:return false
    var before=int(life.s.cash)
    var stored=int(life.s.fridge.get(suit_food,0))
    if not claim("Подтверждён заказ еды",life.order_food(cart)):return false
    food_orders+=1
    claim("Оплата снимется один раз",int(life.s.cash)==before-food_price)
    claim("Еда не оказалась в холодильнике немедленно",int(life.s.fridge.get(suit_food,0))==stored)
    if verify_reload:
        if not restart():return false
    var ds=life.s.deliveries
    if not claim("Есть положительное время доставки",not ds.is_empty() and int(ds[-1].due)>int(life.s.minute)):return false
    life.advance_minutes(int(ds[-1].due)-int(life.s.minute),"idle")
    return claim("Доставка добавила ровно одну порцию",int(life.s.fridge.get(suit_food,0))==stored+1 and life.s.deliveries.is_empty())

func meal_if_needed() ->void:
    if float(life.s.satiety)>62:return
    var best=""
    for key in life.s.fridge:
        if int(life.s.fridge[key])>0:best=key;break
    if best=="":
        if not deliver_food():return
        best=suit_food
    var h=float(life.s.satiety)
    if claim("Приём пищи повышает сытость",life.eat(best) and float(life.s.satiety)>h): meals_eaten+=1

func make_video(n:int,reload:=false) ->bool:
    var list=channel.topics()
    if not claim("Доступны категории",list.size()>=4):return false
    var t=list[n%list.size()].id
    var ii=channel.ideas(t)
    if not claim("У каждой выбранной темы есть идеи",not ii.is_empty()):return false
    if not claim("Взята тема и конкретная идея",accepted(channel.start_video(t,ii[n%ii.size()].id))):return false
    if n==0:
        claim("Нельзя пропустить съёмку и сразу публиковать",not accepted(channel.publish("Раньше времени",channel.covers()[0].id)))
        claim("Нельзя перепрыгнуть сразу к монтажу",not accepted(channel.start_stage("edit",1)))
    for stage in ["prepare","record","edit"]:
        meal_if_needed()
        var res=channel.start_stage(stage,1)
        if not claim("Старт этапа "+stage,accepted(res),res):return false
        if not finish(reload and stage=="record"):return false
    var cv=channel.covers()
    if not claim("Есть выбор обложек",cv.size()>=2):return false
    var prevalence=channel.summary().publications.size()
    var pub=channel.publish("Неделя в ателье: день %d"%(n+1),cv[n%cv.size()].id)
    if not claim("Ролик опубликован с названием и обложкой",accepted(pub) and channel.summary().publications.size()==prevalence+1,pub):return false
    claim("Повторная публикация того же черновика отклонена",not accepted(channel.publish("Дубль",cv[0].id)))
    made_videos+=1
    return true

func do_jobs(quota:int,first:=false) ->void:
    for ignored in quota:
        var choices=[]
        for j in channel.jobs():
            if j.available and not j.done: choices.append(j)
        if choices.is_empty(): return
        choices.sort_custom(func(a,b):return float(a.pay)/maxf(1,float(a.minutes))>float(b.pay)/maxf(1,float(b.minutes)))
        var next=choices[0]
        if first and training_jobs==0:
            claim("В день старта есть доступная подработка",next.available)
        var r=channel.start_job(next.id)
        if not accepted(r):return
        if first and training_jobs==0:
            claim("Не допускается одновременно взять ту же работу",not accepted(channel.start_job(next.id)))
        var cash_before=int(life.s.cash)
        if not finish(first and training_jobs==0):return
        training_jobs+=1
        claim("Монтажный заказ оплачен",int(life.s.cash)>=cash_before+int(next.pay),{"before":cash_before,"after":life.s.cash,"reward":next.pay})
        claim("Повторная оплата выполненного заказа запрещена",not accepted(channel.start_job(next.id)))
        meal_if_needed()

func main_week() ->bool:
    fresh("week")
    if not claim("Стартовый баланс, 0 подписчиков, день 1",int(life.s.cash)==Life.START_CASH and int(channel.summary().subscribers)==0 and life.day()==1):return false
    life.s.profile={"name":"Анна","created":true,"appearance":{"preset":"One"}}
    life.s.wardrobe["qa_outfit"]="Мой первый образ"
    if not claim("Создан именной канал",accepted(channel.create_channel("Будни Анны"))):return false
    suit_food=choose_food()
    if not claim("Есть товары с ценой и сытостью",suit_food!=""):return false
    food_price=int(life.FOOD[suit_food].price)
    if not deliver_food(true):return false
    if not claim("Приём первой доставки",life.eat(suit_food)):return false
    meals_eaten+=1
    var initial_skill=channel.skill_info().duplicate(true)
    var start=int(life.s.minute)
    var prev_views=0
    var prev_subs=0
    for d in 7:
        var day_start=start+d*1440
        # The week is a continuous clock. No setting a day or supplying cash, XP or equipment.
        if not claim("Непрерывное начало игровых суток %s"%(d+1),int(life.s.minute)>=day_start and int(life.s.minute)<day_start+300,life.s.minute):return false
        var cash_start=int(life.s.cash)
        var before_jobs=training_jobs
        var before_video=made_videos
        if d in [0,2,4,6]:
            if not make_video(d,d==0):return false
        do_jobs(3,d==0)
        if gear_upgrades==0:
            var cheapest=""
            var price=2147483647
            for key in life.GEAR:
                var q=int(life.gear_price(key))
                if q>0 and q<price:price=q;cheapest=key
            if int(life.s.cash)>=price+food_price and cheapest!="":
                var old=int(life.s.gear.get(cheapest,0))
                var before=int(life.s.cash)
                if claim("Покупка техники на заработанные деньги",life.buy_gear(cheapest) and int(life.s.gear[cheapest])==old+1 and life.s.cash==before-price,{"slot":cheapest,"price":price}):gear_upgrades+=1
        meal_if_needed()
        var until=day_start+1440-int(life.s.minute)
        if not claim("Действия и отдых укладываются в день",until>=60,until):return false
        var hours=mini(8,floori(until/60.0))
        var e=float(life.s.energy)
        var sleepstart=int(life.s.minute)
        if not claim("Сон занимает выбранное время и восстанавливает энергию",life.sleep(hours) and int(life.s.minute)==sleepstart+hours*60 and float(life.s.energy)>=e,{"hours":hours,"before":e,"after":life.s.energy}):return false
        var rest=day_start+1440-int(life.s.minute)
        if rest>0:life.advance_minutes(rest,"idle")
        if not claim("Границы характеристик",life.s.energy>=0 and life.s.energy<=100 and life.s.satiety>=0 and life.s.satiety<=100 and life.s.cash>=0):return false
        if not claim("Дневной автосейв доступен",life.save_game()) or not restart():return false
        var summary=channel.summary()
        claim("Публичная статистика накопительна",summary.views>=prev_views and summary.subscribers>=prev_subs and summary.likes<=summary.views and summary.comments<=summary.views)
        days.append({"day":d+1,"opened_at":day_start,"closed_at":int(life.s.minute),"cash_in":cash_start,"cash_out":life.s.cash,"jobs":training_jobs-before_jobs,"videos":made_videos-before_video,"views":summary.views,"subscribers":summary.subscribers,"channel_income":summary.income,"energy":life.s.energy,"satiety":life.s.satiety,"gear":life.s.gear.duplicate(true)})
        prev_views=summary.views;prev_subs=summary.subscribers
    var stats=channel.summary()
    var cash_at_day_eight=int(life.s.cash)
    var elapsed_at_day_eight=int(life.s.minute)
    var archive_rates=[]
    for pub in stats.publications:archive_rates.append(int(pub.get("views",0)))
    # Repeating the same timestamp may not duplicate social rewards.
    for i in 12:channel.on_time_advanced(elapsed_at_day_eight,elapsed_at_day_eight,"idle")
    claim("Повторная обработка той же временной метки не приносит новых денег и просмотров",int(life.s.cash)==cash_at_day_eight and int(channel.summary().views)==int(stats.views))
    claim("Ровно семь полных игровых суток",int(life.s.minute)-start==7*1440 and life.day()==8)
    claim("Не менее трёх опубликованных видео и отдельный доход от подработки",made_videos>=3 and training_jobs>=4)
    claim("Накопились реальные просмотры и реакции",int(stats.views)>0 and int(stats.likes)>0 and int(stats.subscribers)>0)
    claim("Уже опубликованный ролик продолжает собирать просмотры",stats.publications.size()>1 and int(stats.publications[0].get("views",0))>0)
    claim("За неделю доступно первое улучшение ПК без прямой выдачи денег",gear_upgrades>0)
    claim("Опыт навыков изменился",not equal_saved(initial_skill,channel.skill_info()))
    var last_pub=stats.publications[-1]
    var first_pub_views=int(last_pub.views)
    var first_pub_id=int(last_pub.id)
    life.advance_minutes(1440,"idle")
    var later=channel.summary()
    var grown=false
    for v in later.publications:
        if int(v.id)==first_pub_id and int(v.views)>first_pub_views: grown=true
    claim("Проверка за рамками семидневной таблицы: старейший ролик растёт без новой публикации",grown,{"id":first_pub_id,"before":first_pub_views,"after":later.publications[-1].views})
    print("QA56_WEEK ",JSON.stringify(days))
    return true

func run_scenario() -> bool:
    var week=main_week()
    var more=isolated_cases()
    return week and more and failures.is_empty()

func isolated_cases() -> bool:
    fresh("invalid")
    life.s.cash=500 # Exercise unaffordable purchases independently of the test budget.
    life.s.profile={"name":"Тест","created":true}
    var before=life.s.duplicate(true)
    for cart in [{},{"oats":-1},{"oats":0},{"oats":1.5},{"oats":21},{"not_food":5},{"salmon":20}]:
        claim("Неверная или неподъёмная корзина отклонена",not life.order_food(cart) and life.s.cash==before.cash and life.s.deliveries.size()==0,cart)
    claim("Нельзя купить технику без средств",not life.buy_gear("gpu") and life.s.cash==before.cash)
    claim("Нельзя убрать деньги отрицательной ценой",not life.spend(-500,"QA") and life.s.cash==before.cash)
    claim("Нельзя есть отсутствующую еду",not life.eat("oats") and life.s.cash==before.cash)
    var m=int(life.s.minute)
    life.advance_minutes(-30)
    claim("Нет обратного течения времени",int(life.s.minute)==m)
    # Controlled edge fixture: money/needs forced to simulate total bankruptcy,
    # NEVER used to assist the seven-day playthrough.
    fresh("bankrupt")
    life.s.profile={"name":"Тест","created":true}
    life.s.cash=0
    life.s.energy=0.0
    life.s.satiety=0.0
    claim("Нулевые потребности не дают полной эффективности",life.condition_factor()>0.0 and life.condition_factor()<1.0)
    var rescue=life.emergency_meal()
    if not claim("Выход из кризиса: бесплатная еда, но не деньги",rescue and life.s.satiety>0 and life.s.cash==0):return false
    if not restart():return false
    claim("Нельзя бесконечно получать помощь после перезапуска",not life.emergency_meal() and life.s.cash==0)
    var old_e=float(life.s.energy)
    claim("Доступен бесплатный сон",life.sleep(3) and life.s.energy>old_e)
    var openjob={}
    for j in channel.jobs():
        if j.available and not j.done:openjob=j;break
    if not claim("Есть стартовая работа даже без канала и денег",not openjob.is_empty()):return false
    if not claim("Разорившийся игрок может принять работу",accepted(channel.start_job(openjob.id))):return false
    var at=int(life.s.minute)
    var overlapping=life.sleep(3) or life.begin_sleep(3) or life.rest(30) or life.begin_rest(30) or life.emergency_meal()
    if not claim("Нельзя совместить оплачиваемую работу с отдыхом либо едой",not overlapping and int(life.s.minute)==at):return false
    if not finish(true):return false
    var c=int(life.s.cash)
    if not claim("Из кризиса заработаны деньги без стартового капитала",c>=food_price):return false
    claim("Повторная выдача той же оплаты запрещена",not accepted(channel.start_job(openjob.id)))
    if not claim("Сохранение выплаченной работы",life.save_game()) or not restart():return false
    life.advance_minutes(1,"idle")
    claim("После загрузки баланс и закрытый заказ прежние",int(life.s.cash)==c and not accepted(channel.start_job(openjob.id)))
    # Clock, upload earnings work identically across render frame rates at default speed.
    var expected=-1
    for fps in [15,30,60]:
        fresh("clock"+str(fps))
        life.autosave=false
        var start=int(life.s.minute)
        for f in fps*5: life.tick(1.0/float(fps))
        claim("До создания героя время не идёт: "+str(fps),int(life.s.minute)==start)
        life.s.profile={"created":true}
        for f in fps*60: life.tick(1.0/float(fps))
        var minutes=int(life.s.minute)-start
        claim("Одна минута = один час при %d FPS"%fps,absi(60-minutes)<=1,minutes)
        if expected>=0:claim("Время не привязано к FPS",absi(expected-minutes)<=1)
        expected=minutes
    return true
