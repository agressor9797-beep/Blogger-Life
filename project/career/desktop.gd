extends Control
## Career desk: presentation only. The shared Life/Channel own time and money.
signal closed
signal food_requested
signal action_played(kind: String, minutes: int)
signal state_changed

const BG := Color("#172327")
const PANEL := Color("#203036")
const TILE := Color("#293d42")
const LINE := Color("#42595d")
const LIGHT := Color("#f0f5eb")
const MUTED := Color("#bbcac6")
const MINT := Color("#96edd0")
const INK := Color("#113931")
const GOLD := Color("#f1cb94")
const ERROR := Color("#ffb8a9")
const NAMES := {"home":"Обзор","create":"Видеостудия","jobs":"Биржа монтажа","stats":"Аналитика","gear":"Мой компьютер"}
const STEPS := {"prepare":"Подготовка","record":"Съёмка","edit":"Монтаж","publish":"Публикация"}
var life
var channel
var _page := "home"
var _mode := ""
var _topic := ""
var _idea := ""
var _effort := 1
var _job_id := ""
var _stats_page := 0
var _channel_text := ""
var _notice := ""
var _bad := false
var _dirty_form := false
var _since := 0.0
var _key := ""
var _generation := 0
var _frame: PanelContainer
var _main: VBoxContainer
var _rail: VBoxContainer
var _clock: Label
var _msg: Label
var _progress: ProgressBar
var _work_label: Label
var _scroll: ScrollContainer
var _tween: Tween

class CoverArt extends Control:
	var tint := Color("#4c8280")
	var variant := 0
	var badge := ""
	func _draw() -> void:
		var s := size
		var p := Color("#142e35")
		var paper := Color("#f4e3bf")
		var ink := Color("#21373a")
		draw_rect(Rect2(Vector2.ZERO,s), tint.darkened(0.65))
		var block := Rect2(Vector2(0,0), Vector2(s.x*0.83,s.y))
		draw_rect(block, tint)
		var k := minf(s.x/2.1,s.y)
		var o := Vector2(s.x*0.42,s.y*0.51)
		if variant%3 == 0:
			# Filmed window: staggered panes, cobalt hills, sun.
			draw_rect(Rect2(o-Vector2(k*0.51,k*0.38),Vector2(k*1.04,k*0.76)), paper)
			draw_rect(Rect2(o-Vector2(k*0.43,k*0.31),Vector2(k*0.88,k*0.62)),tint.darkened(0.34))
			draw_circle(o+Vector2(k*0.19,-k*0.15), k*0.092, Color("#ffd891"),true,-1,true)
			draw_colored_polygon(PackedVector2Array([o+Vector2(-k*.43,k*.15),o+Vector2(-k*.13,-k*.08),o+Vector2(k*.14,k*.16),o+Vector2(k*.39,-k*.02),o+Vector2(k*.45,k*.10),o+Vector2(k*.45,k*.31),o+Vector2(-k*.43,k*.31)]),ink)
		elif variant%3 == 1:
			# Editorial sound waves, all bars composed within their own panel.
			var heights := [0.20,0.38,0.55,0.30,0.67,0.84,0.57,0.28,0.46,0.65,0.32]
			for i in range(heights.size()):
				var h:float=float(heights[i])*k*.82
				draw_rect(Rect2(o.x-k*.56+i*k*.105,o.y-h*.5,k*.05,h),paper if i<7 else p)
		else:
			# Film slate with graphical perforations.
			draw_rect(Rect2(o-Vector2(k*.51,k*.30),Vector2(k*1.02,k*.61)),ink)
			draw_rect(Rect2(o-Vector2(k*.51,k*.29),Vector2(k*1.02,k*.16)),paper)
			for i in range(5):
				var x:=o.x-k*.50+i*k*.21
				draw_colored_polygon(PackedVector2Array([Vector2(x,o.y-k*.29),Vector2(x+k*.12,o.y-k*.29),Vector2(x+k*.02,o.y-k*.13),Vector2(x-k*.07,o.y-k*.13)]),tint.darkened(.22))
			draw_line(o+Vector2(-k*.34,k*.06),o+Vector2(k*.30,k*.06),paper,2,true)
			draw_line(o+Vector2(-k*.34,k*.18),o+Vector2(k*.08,k*.18),paper,2,true)
		var x := s.x*0.91
		for i in range(3):
			draw_line(Vector2(x-3,s.y*.33+i*7),Vector2(x+3,s.y*.33+i*7),paper.darkened(.12),1.2,true)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()
	set_process(false)

func setup(p_life,p_channel) -> void:
	life=p_life
	channel=p_channel

func open_page(which: String="home") -> void:
	if life==null or channel==null: return
	_page=which if NAMES.has(which) else "home"
	_notice=""; _bad=false; _mode=""; _job_id=""
	show(); set_process(true)
	_build_shell()
	_content()
	if is_instance_valid(_tween): _tween.kill()
	_frame.modulate.a=0.15
	_tween=create_tween()
	_tween.tween_property(_frame,"modulate:a",1.0,0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func close_panel() -> void:
	if not visible: return
	_flush_form()
	hide();set_process(false)
	closed.emit()

func _input(e:InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _mode!="" or _job_id!="":
			_mode="";_job_id="";_content()
		else: close_panel()

func _free_children(n:Node) -> void:
	for c in n.get_children():
		n.remove_child(c); c.queue_free()

func _box(fill:Color,radius:int=13,border:Color=Color.TRANSPARENT,px:int=0,pad:int=0) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=fill
	b.set_corner_radius_all(radius)
	b.set_border_width_all(px)
	b.border_color=border
	b.content_margin_left=pad;b.content_margin_right=pad
	b.content_margin_top=pad;b.content_margin_bottom=pad
	return b

func _txt(p:Control,t:String,sz:int=19,tone:Color=LIGHT,wrap:bool=true) -> Label:
	var n:=Label.new(); n.text=t; n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.add_theme_font_size_override("font_size",sz)
	n.add_theme_color_override("font_color",tone)
	if wrap: n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	p.add_child(n)
	return n

func _row(p:Control,gap:int=10) -> HBoxContainer:
	var n:=HBoxContainer.new();n.add_theme_constant_override("separation",gap);p.add_child(n);return n

func _col(p:Control,gap:int=6) -> VBoxContainer:
	var n:=VBoxContainer.new();n.add_theme_constant_override("separation",gap);p.add_child(n);return n

func _card(p:Control,fill:Color=TILE,pad:int=14) -> VBoxContainer:
	var k:=PanelContainer.new(); k.add_theme_stylebox_override("panel",_box(fill,14,LINE,1,pad))
	k.size_flags_horizontal=Control.SIZE_EXPAND_FILL;p.add_child(k)
	return _col(k,6)

func _button(p:Control,t:String,cb:Callable,active:bool=false,narrow:bool=false) -> Button:
	var n:=Button.new();n.text=t;n.clip_text=true
	n.custom_minimum_size=Vector2(70 if narrow else 108,44)
	n.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	n.add_theme_font_size_override("font_size",17)
	n.add_theme_color_override("font_color",INK if active else LIGHT)
	n.add_theme_color_override("font_hover_color",INK if active else LIGHT)
	n.add_theme_color_override("font_pressed_color",INK)
	n.add_theme_color_override("font_focus_color",INK if active else LIGHT)
	n.add_theme_stylebox_override("normal",_box(MINT if active else TILE,10,LINE,0 if active else 1,7))
	n.add_theme_stylebox_override("hover",_box(MINT.lightened(.10) if active else TILE.lightened(.08),10,LINE,0 if active else 1,7))
	n.add_theme_stylebox_override("pressed",_box(MINT.darkened(.08),10,LINE,0,7))
	n.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,10,MINT,2))
	n.pressed.connect(cb);p.add_child(n);return n

func _entry(p:Control,prompt:String,current:String,maxlen:int,changed:Callable) -> LineEdit:
	var f:=LineEdit.new()
	f.placeholder_text=prompt;f.text=current;f.max_length=maxlen
	f.virtual_keyboard_enabled=true
	f.custom_minimum_size=Vector2(100,48);f.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	f.add_theme_font_size_override("font_size",19)
	f.add_theme_stylebox_override("normal",_box(BG,10,LINE,1,10))
	f.add_theme_stylebox_override("focus",_box(BG,10,MINT,2,10))
	f.text_changed.connect(changed);p.add_child(f);return f

func _build_shell() -> void:
	_free_children(self)
	var dim:=ColorRect.new();dim.color=Color(0.03,.07,.07,.66);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(dim)
	_frame=PanelContainer.new();add_child(_frame)
	_frame.anchor_left=.035;_frame.anchor_right=.965;_frame.anchor_top=.035;_frame.anchor_bottom=.965
	_frame.add_theme_stylebox_override("panel",_box(BG,18,LINE,1,12))
	var all:=_col(_frame,8)
	var top:=_row(all,9)
	var title:=_txt(top,"АТЕЛЬЕ  /  РАБОЧИЙ СТОЛ",18,MINT,false);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_clock=_txt(top,"",17,MUTED,false)
	var exit:=_button(top,"Закрыть ПК",close_panel,false,true);exit.size_flags_horizontal=Control.SIZE_SHRINK_END;exit.custom_minimum_size.x=119
	var h:=_row(all,14);h.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var left_scroller:=ScrollContainer.new();left_scroller.custom_minimum_size.x=clampf(get_viewport_rect().size.x*0.15,137,220)
	left_scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;h.add_child(left_scroller)
	_rail=_col(left_scroller,6);_rail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var paper:=PanelContainer.new();paper.size_flags_horizontal=Control.SIZE_EXPAND_FILL;paper.size_flags_vertical=Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel",_box(PANEL,15,LINE,1,12));h.add_child(paper)
	var column:=_col(paper,6)
	_scroll=ScrollContainer.new();_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;_scroll.follow_focus=true;column.add_child(_scroll)
	_main=_col(_scroll,10);_main.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_msg=_txt(column,"",17,MINT)
	_top_values()

func _navigate(id:String) -> void:
	_flush_form();_mode="";_job_id="";_notice="";_bad=false;_page=id;_content()

func _leftnav() -> void:
	_free_children(_rail)
	for id in NAMES.keys():
		var b:=_button(_rail,String(NAMES[id]),_navigate.bind(id),_page==id,true)
		b.custom_minimum_size.x=85
	var fd:=_button(_rail,"Доставка еды",_open_food,false,true)
	fd.custom_minimum_size.x=85

func _open_food() -> void:
	_flush_form()
	food_requested.emit()

func _top_values() -> void:
	if is_instance_valid(_clock):
		_clock.text="День %d   ·   %s   ·   %s ₽" % [life.day(),life.clock_text(),_num(int(life.s.get("cash",0)))]

func _num(n:int) -> String:
	var raw:=str(n);var out:=""
	for i in range(raw.length()):
		if i>0 and (raw.length()-i)%3==0: out+=" "
		out+=raw[i]
	return out

func _heading(kicker:String,title:String,tagline:String="") -> void:
	_txt(_main,kicker.to_upper(),15,MINT)
	_txt(_main,title,28,LIGHT)
	if not tagline.is_empty(): _txt(_main,tagline,18,MUTED)

func _summary_key(s:Dictionary) -> String:
	var w:Dictionary=s.get("work",{});var d:Dictionary=s.get("draft",{})
	return "%s/%s/%s/%d/%s" % [w.get("start","-"),w.get("kind",""),d.get("stage",""),(s.get("publications",[]) as Array).size(),s.get("name","")]

func _process(delta:float) -> void:
	_since+=delta
	if _since<.45: return
	_since=0
	if not visible or channel==null: return
	var s:Dictionary=life.s.get("career",{})
	_top_values()
	if _key!=_summary_key(s):
		_notice=""; _bad=false
		_content();return
	_work_progress(s.get("work",{}))
	# Keep live analytics fresh without ever replacing an active text field.
	if _page=="stats":
		var v:=int(s.get("views",0))
		if get_meta("shown_views",-1)!=v: _content(false)

func _content(reset_scroll:bool=true) -> void:
	if not is_instance_valid(_main): return
	_generation+=1
	var old_scroll:=_scroll.scroll_vertical
	_free_children(_main); _leftnav()
	_progress=null;_work_label=null
	var s:Dictionary=channel.summary()
	_key=_summary_key(s);_top_values()
	_msg.text=_notice
	_msg.modulate=ERROR if _bad else Color.WHITE
	_msg.visible=not _notice.is_empty()
	match _page:
		"create": _studio(s)
		"jobs": _jobs(s)
		"stats": _analytics(s)
		"gear": _equipment()
		_: _home(s)
	_scroll.set_deferred("scroll_vertical",0 if reset_scroll else old_scroll)

func _home(s:Dictionary) -> void:
	var account:=String(s.get("name",""))
	_heading("Личный кабинет", "Добро пожаловать" if account.is_empty() else account, "Ваше рабочее место для съёмки, монтажа и публикации роликов.")
	_work(s)
	if account.is_empty():
		var c:=_card(_main); _txt(c,"Первый канал",21)
		_txt(c,"Придумайте название. Вы начнёте без подписчиков, а первый ролик станет отправной точкой.",17,MUTED)
		_button(c,"Создать канал",_navigate.bind("create"),true)
	else:
		var d:Dictionary=s.get("draft",{})
		var c:=_card(_main);_txt(c,"Сейчас в студии",16,MINT)
		_txt(c,String(d.get("idea_name","Новый ролик")),23)
		_txt(c,"Выберите идею и подготовьте съёмку." if d.is_empty() else "Следом: %s." % STEPS.get(d.get("stage",""),"работа"),17,MUTED)
		_button(c,"Открыть видеостудию",_navigate.bind("create"),true)
	var c:=_card(_main);_txt(c,"Биржа монтажа",21)
	_txt(c,"Зарабатывайте на чужих роликах, пока растёт собственный канал.",17,MUTED)
	_button(c,"Посмотреть заказы",_navigate.bind("jobs"))
	var stat:=_row(_main,7)
	_metric(stat,"Подписчики",_num(int(s.get("subscribers",0))))
	_metric(stat,"Ролики",str((s.get("publications",[]) as Array).size()))
	_metric(stat,"Просмотры",_num(int(s.get("views",0))))

func _metric(p:Control,caption:String,value:String) -> void:
	var c:=_card(p,TILE,9);_txt(c,value,24,LIGHT)
	_txt(c,caption,16,MUTED)

func _create_account() -> void:
	_result(channel.create_channel(_channel_text),true)

func _result(r:Dictionary,rebuild:bool=true) -> bool:
	var ok:=bool(r.get("ok",false));_notice=String(r.get("message","Готово." if ok else "Не удалось выполнить действие."));_bad=not ok
	if ok: state_changed.emit()
	if rebuild: _content(false)
	else:
		_msg.text=_notice;_msg.modulate=ERROR if _bad else Color.WHITE;_msg.show()
	return ok

func _active_work(s:Dictionary) -> bool:
	return not (s.get("work",{}) as Dictionary).is_empty()

func _work(s:Dictionary) -> void:
	var w:Dictionary=s.get("work",{})
	if w.is_empty(): return
	var c:=_card(_main,Color("#294943"),12)
	_txt(c,"В РАБОТЕ",15,MINT)
	_txt(c,String(w.get("label","Выполняется заказ")),21)
	_progress=ProgressBar.new();_progress.custom_minimum_size.y=8;_progress.show_percentage=false;_progress.max_value=100
	_progress.add_theme_stylebox_override("background",_box(BG,4))
	_progress.add_theme_stylebox_override("fill",_box(MINT,4))
	c.add_child(_progress)
	_work_label=_txt(c,"",17,MUTED)
	_work_progress(w)

func _work_progress(w:Dictionary) -> void:
	if w.is_empty() or not is_instance_valid(_progress): return
	var at:=int(life.s.get("minute",0));var start:=int(w.get("start",at));var end:=int(w.get("end",at))
	_progress.value=clampf(100.0*(at-start)/maxi(1,end-start),0.0,100.0)
	_work_label.text="Осталось: %d игр. мин.  ·  До %02d:%02d" % [maxi(0,end-at),(end%1440)/60,end%60]

func _studio(s:Dictionary) -> void:
	var d:Dictionary=s.get("draft",{})
	_heading("Творческая мастерская","Видеостудия")
	if String(s.get("name","")).is_empty():
		var c:=_card(_main);_txt(c,"Название вашего канала",22)
		_txt(c,"Его зрители увидят рядом с каждым роликом.",17,MUTED)
		var editor:=_entry(c,"Например: Тихий кадр",_channel_text,36,func(v:String): _channel_text=v)
		editor.text_submitted.connect(func(_v:String):_create_account())
		_button(c,"Открыть канал",_create_account,true)
		return
	if _active_work(s):
		_work(s)
		_txt(_main,"Пока идёт работа, можно посмотреть аналитику и баланс. Повторный запуск заказа не требуется.",17,MUTED);return
	if d.is_empty():
		_new_draft()
		return
	if String(d.get("stage",""))=="publish": _publish_ui(d);return
	_production(d)

func _new_draft() -> void:
	if _topic=="":
		_txt(_main,"01 / Выберите тематику",22)
		_txt(_main,"Интерес аудитории меняется. У каждой темы свой набор идей.",17,MUTED)
		for each in channel.topics():
			var d:Dictionary=each
			var c:=_card(_main)
			var r:=_row(c);var a:=_txt(r,String(d.get("name","")),21);a.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			_txt(r,"Интерес %d / 100" % int(d.get("interest",0)),16,MINT,false)
			_button(c,"Посмотреть идеи",_choose_topic.bind(String(d.get("id",""))))
	else:
		var topic_name:=_topic
		for e in channel.topics():
			if String(e.id)==_topic: topic_name=String(e.name)
		_txt(_main,"02 / Выберите идею",22)
		_txt(_main,"Тематика: %s" % topic_name,17,MUTED)
		for each in channel.ideas(_topic):
			var d:Dictionary=each
			var c:=_card(_main)
			_txt(c,String(d.get("name","")),21)
			if not String(d.get("description","")).is_empty(): _txt(c,String(d.description),17,MUTED)
			_button(c,"Взять в работу",_begin_draft.bind(String(d.get("id",""))))
		_button(_main,"Назад к темам",_choose_topic.bind(""))

func _choose_topic(id:String) -> void:
	_topic=id;_notice="";_content()

func _begin_draft(id:String) -> void:
	var r:Dictionary=channel.start_video(_topic,id)
	if bool(r.get("ok",false)): _topic="";_effort=1;_mode=""
	_result(r,false);_content()

func _production(d:Dictionary) -> void:
	var stage:=String(d.get("stage","prepare"))
	var c:=_card(_main)
	_txt(c,String(d.get("topic_name","")).to_upper(),15,MINT);_txt(c,String(d.get("idea_name","Ролик")),24)
	var step_num:=int({"prepare":1,"record":2,"edit":3}.get(stage,1))
	_txt(c,"Этап %d из 4  ·  %s" % [step_num,STEPS.get(stage,"Производство")],18,GOLD)
	var description:={"prepare":"Соберите материал, продумайте план и найдите удачную подачу.","record":"Выберите темп съёмки. Камера, микрофон и свет влияют на исходную запись.","edit":"Соберите сюжет и обработайте звук. Скорость зависит от комплектующих и навыка монтажа."}
	_txt(c,String(description.get(stage,"")),17,MUTED)
	_txt(_main,"Темп работы",19)
	var r:=_row(_main,6)
	for i in range(3): _button(r,["Быстро","Обычно","Тщательно"][i],_set_effort.bind(i),_effort==i,true)
	var minutes:=int(channel.stage_minutes(stage,_effort))
	_txt(_main,["Меньше времени на этап; качество работы ниже.","Сбалансированный темп работы.","Больше времени на проработку; результат качественнее."][_effort],17,MUTED)
	_txt(_main,"Продолжительность: %d игр. мин.  ·  Энергия сейчас: %d / 100" % [minutes,roundi(float(life.s.get("energy",0)))],17,MUTED)
	_button(_main,{"prepare":"Начать подготовку","record":"Начать съёмку","edit":"Начать монтаж"}.get(stage,"Начать"),_start_stage.bind(stage),true)

func _set_effort(n:int) -> void:
	_effort=n;_notice="";_content(false)

func _start_stage(stage:String) -> void:
	var r:Dictionary=channel.start_stage(stage,_effort)
	if bool(r.get("ok",false)):
		var w:Dictionary=channel.summary().get("work",{})
		action_played.emit(stage,maxi(0,int(w.get("end",0))-int(w.get("start",0))))
	_result(r,false);_content()

func _publish_form(d:Dictionary) -> Dictionary:
	var p:Dictionary=life.s.get("profile",{})
	var key:=str(d.get("id",str(d.get("idea",""))))
	var f:Dictionary=p.get("desktop_video_form",{})
	if str(f.get("key",""))!=key:
		var cs:Array=channel.covers()
		f={"key":key,"title":"","cover":str(cs[0].get("id","")) if cs.size()>0 else ""}
		p["desktop_video_form"]=f
	return f

func _flush_form() -> void:
	if _dirty_form and life!=null:
		life.save_game()
		_dirty_form=false

func _update_title(s:String) -> void:
	_publish_form(channel.summary().get("draft",{}))["title"]=s
	_dirty_form=true

func _set_cover(id:String) -> void:
	_publish_form(channel.summary().get("draft",{}))["cover"]=id
	_dirty_form=true; _flush_form();_content(false)

func _cover(p:Control,info:Dictionary,variant:int,min_height:float=74) -> void:
	var a:=CoverArt.new()
	a.tint=Color.from_string(str(info.get("color","538480")),Color("#52877c"));a.variant=variant
	a.custom_minimum_size=Vector2(45,min_height)
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_child(a)

func _publish_ui(d:Dictionary) -> void:
	var f:=_publish_form(d);var covers:Array=channel.covers()
	_txt(_main,"04 / Название и обложка",22)
	_txt(_main,"Монтаж готов. Осталось оформить ролик «%s»." % d.get("idea_name",""),17,MUTED)
	_entry(_main,"Как назвать ролик?",str(f.get("title","")),64,_update_title)
	var row:=_row(_main,7)
	for i in range(covers.size()):
		# For more than three designs wrap into a fresh row, never shrink touch targets.
		if i>0 and i%3==0: row=_row(_main,7)
		var info:Dictionary=covers[i]
		var id:=str(info.get("id",""));var selected:=id==str(f.get("cover",""))
		var card:=_card(row,Color("#294842") if selected else TILE,7)
		_cover(card,info,i)
		_txt(card,str(info.get("name","")),17)
		_button(card,"Выбрано" if selected else "Выбрать",_set_cover.bind(id),selected,true)
	_button(_main,"Опубликовать ролик",_publish,true)

func _publish() -> void:
	var d:Dictionary=channel.summary().get("draft",{})
	if d.is_empty(): return
	var f:=_publish_form(d)
	var r:Dictionary=channel.publish(str(f.get("title","")),str(f.get("cover","")))
	if r.get("ok",false):
		(life.s.profile as Dictionary).erase("desktop_video_form")
		_dirty_form=true;_flush_form()
		_page="stats";_topic=""
	_result(r,false);_content()

func _jobs(s:Dictionary) -> void:
	_heading("Монтаж на заказ","Биржа монтажа","Заказ приносит деньги и опыт монтажа. Награда начисляется после сдачи готовой работы.")
	if _active_work(s): _work(s);return
	var jobs:Array=channel.jobs()
	if not _job_id.is_empty():
		for e in jobs:
			if str(e.get("id",""))==_job_id and bool(e.get("available",false)) and not bool(e.get("done",false)):
				_job_offer(e,true);return
		_job_id=""
	for e in jobs: _job_offer(e,false)
	if jobs.is_empty(): _txt(_main,"На сегодня заказов нет. Проверьте предложения на следующий игровой день.",17,MUTED)

func _job_offer(d:Dictionary,review:bool) -> void:
	var c:=_card(_main)
	if review: _txt(c,"ПОДТВЕРЖДЕНИЕ ЗАКАЗА",16,GOLD)
	_txt(c,str(d.get("name","Заказ")),22)
	_txt(c,str(d.get("description","")),17,MUTED)
	_txt(c,"%s ₽   ·   %d игр. мин.   ·   Монтаж: ур. %d" % [_num(int(d.get("pay",0))),int(d.get("minutes",0)),int(d.get("level",1))],18,MINT)
	if d.has("energy_cost"): _txt(c,"Расход энергии: %d" % int(d.energy_cost),16,MUTED)
	if review:
		_txt(c,"Начав заказ, вы займёте рабочий стол. Игровое время будет идти быстрее.",17,MUTED)
		var h:=_row(c,8)
		_button(h,"Назад",_choose_job.bind(""))
		_button(h,"Начать заказ",_start_job.bind(str(d.get("id",""))),true)
	elif d.get("done",false): _txt(c,"Заказ уже сдан",17,MUTED)
	elif not d.get("available",false): _txt(c,"Пока недоступно: проверьте требуемый уровень монтажа.",17,MUTED)
	else: _button(c,"Условия заказа",_choose_job.bind(str(d.get("id",""))))

func _choose_job(id:String) -> void:
	_job_id=id;_notice="";_content()

func _start_job(id:String) -> void:
	var r:Dictionary=channel.start_job(id)
	if r.get("ok",false):
		_job_id=""
		var w:Dictionary=channel.summary().get("work",{})
		action_played.emit("job",maxi(0,int(w.get("end",0))-int(w.get("start",0))))
	_result(r,false);_content()

func _analytics(s:Dictionary) -> void:
	set_meta("shown_views",int(s.get("views",0)))
	_heading("Канал / статистика",str(s.get("name","")) if str(s.get("name",""))!="" else "Аналитика", "Опубликованные ролики продолжают собирать просмотры с течением игрового времени.")
	var r:=_row(_main,7)
	_metric(r,"Просмотры",_num(int(s.get("views",0))))
	_metric(r,"Подписчики",_num(int(s.get("subscribers",0))))
	_metric(r,"Доход",_num(int(s.get("income",0)))+" ₽")
	var res:=_row(_main,7)
	_metric(res,"Отметки «Нравится»",_num(int(s.get("likes",0))))
	_metric(res,"Комментарии",_num(int(s.get("comments",0))))
	var skills:=_card(_main);_txt(skills,"Навыки автора",21)
	for e in channel.skill_info():
		var rr:=_row(skills,10)
		var v:=_txt(rr,"%s · ур. %d" % [str(e.get("name","")),int(e.get("level",1))],18);v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_txt(rr,"%d / %d опыта" % [int(e.get("xp",0)),int(e.get("next",1))],16,MINT,false)
	var vids:Array=s.get("publications",[])
	_txt(_main,"Библиотека роликов · %d" % vids.size(),22)
	if vids.is_empty(): _txt(_main,"После публикации здесь появится ролик с его обложкой и результатами.",17,MUTED);return
	var covers:Array=channel.covers()
	_stats_page=clampi(_stats_page,0,maxi(0,ceili(vids.size()/6.0)-1))
	for j in range(_stats_page*6,mini(vids.size(),(_stats_page+1)*6)):
		var e:Dictionary=vids[j]
		var c:=_card(_main);var row:=_row(c,10);var arr:=_col(row);arr.custom_minimum_size.x=96
		var art:Dictionary={};var which:=0
		for i in range(covers.size()):
			if str(covers[i].get("id",""))==str(e.get("cover","")): art=covers[i];which=i;break
		_cover(arr,art,which,54)
		var desc:=_col(row);desc.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_txt(desc,str(e.get("title","Без названия")),21)
		var time:=int(e.get("published_at",0))
		_txt(desc,"%s   ·   День %d, %02d:%02d" % [str(e.get("topic_name","")),1+int(time/1440),(time%1440)/60,time%60],16,MUTED)
		_txt(c,"%s просмотров   ·   %s лайков   ·   %s комментариев" % [_num(int(e.get("views",0))),_num(int(e.get("likes",0))),_num(int(e.get("comments",0)))],17)
		_txt(c,"Подписчики: +%s   ·   Доход: %s ₽" % [_num(int(e.get("subscribers",0))),_num(int(e.get("income",0)))],16,MINT)

		var samples:Array=e.get("comment_samples",[])
		if not samples.is_empty(): _txt(c,"Последний комментарий: «%s»" % str(samples.back()),16,MUTED)
	if vids.size()>6:
		var pager:=_row(_main,8)
		if _stats_page>0: _button(pager,"Новее",_show_stats_page.bind(_stats_page-1))
		if (_stats_page+1)*6<vids.size(): _button(pager,"Старее",_show_stats_page.bind(_stats_page+1))

func _show_stats_page(which:int) -> void:
	_stats_page=which
	_content(false)

func _equipment() -> void:
	_heading("Система / оборудование","Мой компьютер","Здесь показана установленная техника. Покупки и улучшения доступны в магазине электроники на смартфоне.")
	for key in life.GEAR:
		var spec:Dictionary=life.GEAR[key]
		var tier:=int(life.s.get("gear",{}).get(key,0));var tier_txt:=""
		var names:Variant=spec.get("tiers",[])
		if names is Array and names.size()>tier:
			var part:Variant=names[tier]
			tier_txt=str(part.get("name","")) if part is Dictionary else str(part)
		var c:=_card(_main,TILE,10)
		var r:=_row(c,8);var a:=_txt(r,str(spec.get("name",key)),19);a.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_txt(r,"Ур. %d" % (tier+1),17,MINT,false)
		if tier_txt!="": _txt(c,tier_txt,17,MUTED)
		_txt(c,str(spec.get("effect","")),16,MUTED)
