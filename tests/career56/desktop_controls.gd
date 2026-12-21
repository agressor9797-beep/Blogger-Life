extends SceneTree
# Run with Godot 4.5.1 --headless --path project --script ../tests/career56/desktop_controls.gd.
const Desk = preload("res://career/desktop.gd")
const Life = preload("res://career/life.gd")
const Channel = preload("res://career/channel.gd")
var checks:=0
var faults:Array[String]=[]
var pc
var life
var channel
var actions:Array=[]
var food:=0
var times_closed:=0

func _initialize() -> void: call_deferred("_exercise")

func verify(v:bool,what:String) -> bool:
	checks+=1
	if not v: faults.append(what);push_error(what)
	return v

func click(label:String,index:int=0) -> bool:
	var nodes:Array=pc.find_children("*","Button",true,false)
	for b in nodes:
		if b.text==label:
			if index>0: index-=1;continue
			b.pressed.emit();return true
	verify(false,"Missing visible button: %s"%label);return false

func text_input(next:String) -> void:
	var fields:Array=pc.find_children("*","LineEdit",true,false)
	if not verify(fields.size()==1,"Exactly one editable field"): return
	fields[0].text=next; fields[0].text_changed.emit(next)

func finish_work() -> void:
	var busy:Dictionary=life.activity()
	if not verify(not busy.is_empty(),"A timed action began"):return
	var n:=int(busy.end)-int(life.s.minute)
	verify(n>0,"Timed positive duration")
	var prev:int=life.s.minute
	life.advance_minutes(n)
	verify(life.s.minute==prev+n,"Correct elapsed time")
	pc._process(0.5)

func _exercise() -> void:
	life=Life.new();life.save_path="user://desktop56_integration_test";life.autosave=false
	life.s.profile["created"]=true
	channel=Channel.new(life);life.minute_hook=channel.on_time_advanced
	pc=Desk.new();root.add_child(pc);pc.setup(life,channel)
	pc.closed.connect(func():times_closed+=1)
	pc.food_requested.connect(func():food+=1)
	pc.action_played.connect(func(k,n):actions.append([k,n]))
	root.size=Vector2i(832,378)
	pc.open_page()
	await process_frame
	verify(pc.visible,"Opening PC"); verify(pc.get_node_or_null(".")!=null,"Instantiated")
	click("Создать канал");text_input("Кадры на кухне");click("Открыть канал")
	verify(channel.summary().name=="Кадры на кухне","Channel named via editor")
	click("Посмотреть идеи");click("Взять в работу")
	verify(channel.summary().draft.stage=="prepare","Persistent draft from actual buttons")
	for i in range(3):
		click("Тщательно")
		click(["Начать подготовку","Начать съёмку","Начать монтаж"][i])
		# Retrying cannot start the same timed stage again, and it has no button while running.
		verify(pc._work_label!=null,"Displays timed work")
		finish_work()
	text_input("Неделя маленьких перемен");click("Выбрать")
	# Switching applications retains publication metadata before final confirmation.
	click("Мой компьютер");click("Видеостудия")
	var f=pc.find_children("*","LineEdit",true,false)
	verify(f.size()==1 and f[0].text=="Неделя маленьких перемен","Publication metadata survives reopening editor")
	click("Опубликовать ролик")
	var s:Dictionary=channel.summary()
	verify(s.publications.size()==1 and s.publications[0].title=="Неделя маленьких перемен","Valid publication from interface")
	verify(s.publications[0].cover=="sun","Second selectable design retained")
	verify(s.publications[0].views==0,"No invented launch views")
	click("Биржа монтажа");click("Условия заказа");var balance:int=life.s.cash
	click("Начать заказ")
	verify(life.s.cash==balance,"No premature payout")
	finish_work()
	verify(life.s.cash>balance,"Payout after completion")
	verify(actions.size()==4 and actions[0][0]=="prepare" and actions[3][0]=="job","Four actual action signals")
	click("Аналитика");life.advance_minutes(1440);pc._process(.5)
	verify(int(channel.summary().views)>0,"Statistics accrue and update in analytics")
	click("Доставка еды");verify(food==1,"Delivery application shortcut")
	click("Закрыть ПК");verify(times_closed==1 and not pc.visible,"Close signal and input release")
	print("DESK56 UI: %d checks, %d failures: %s" % [checks,faults.size(),faults])
	quit(0 if faults.is_empty() else 1)
