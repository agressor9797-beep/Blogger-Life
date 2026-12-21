extends Control
## Career OS, a full-screen modal drawn at native UI resolution. No per-frame
## polling when hidden: a 1 Hz Timer updates clocks and delivery countdowns.
signal dismissed
signal app_changed(id: String)
const NAVY := Color("#172529")
const BASE := Color("#162126")
const INK := Color("#eff7f0")
const SUB := Color("#b5c8c0")
const MINT := Color("#9ae3c6")
const AMBER := Color("#f4cd91")
const TILE := Color("#243339")
const EDGE := Color("#39504e")
const NAMES := {"food":"Доставка еды","gear":"Электроника","clothes":"Одежда","bank":"Банк","stats":"Мой канал","notifications":"Уведомления"}
const CAPTIONS := {"food":"Блюда и заказы","gear":"Техника для студии","clothes":"Вещи для One","bank":"Счёт и операции","stats":"Аудитория и ролики","notifications":"События дня"}
const ACCENTS := {"food":"efbe86","gear":"99bde9","clothes":"d5ade0","bank":"9ee3c4","stats":"f3a5a1","notifications":"d7ca8a"}
const PATH := "res://career/phone_assets/"
var life
var channel
var clothes_provider := Callable()
var buy_clothes := Callable()
var app := "home"
var prev_app := "home"
var cart: Dictionary = {}
var filtered_style := ""
var _timer: Timer
var _panel: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _footer: HBoxContainer
var _back: Button
var _title: Label
var _clock: Label
var _balance: Label
var _note: Label
var _shade: ColorRect
var _closing := false
var _tween: Tween
var _last_stamp := ""
var _last_views := -1
var _row_window := 16
var _pending_id := ""
var _textures := {}
var _assets := {}
var _need_layout := false
var _compact := false

func setup(life_object, channel_object, catalog := Callable(), purchase := Callable()) -> void:
	life = life_object
	channel = channel_object
	clothes_provider = catalog
	buy_clothes = purchase

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 80
	_build()
	resized.connect(_layout)
	_layout()

func _build() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.025,0.055,0.066,0.76)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: close_phone()
	)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel",_box(BASE,25,Color("#4c6860"),2,16,13))
	add_child(_panel)
	_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	_panel.add_child(stack)
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation",8)
	stack.add_child(status)
	status.add_child(_label("АТЕЛЬЕ   /   СВЯЗЬ",14,MINT))
	var spacer := Control.new()
	spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status.add_child(spacer)
	_clock = _label("",15,SUB)
	status.add_child(_clock)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation",8)
	stack.add_child(hdr)
	_back = _button("", func(): _go_back(), false,"back")
	_back.tooltip_text="Назад"
	hdr.add_child(_back)
	_title = _label("Смартфон",26,INK)
	_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	hdr.add_child(_title)
	_balance = _label("",18,MINT)
	hdr.add_child(_balance)
	var close := _button("",Callable(self,"close_phone"),false,"close")
	close.tooltip_text = "Закрыть смартфон"
	hdr.add_child(close)
	var line := ColorRect.new()
	line.custom_minimum_size.y=1
	line.color=EDGE
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_child(line)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus=true
	stack.add_child(_scroll)
	_body=VBoxContainer.new()
	_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",8)
	_scroll.add_child(_body)
	_note=_label("",16,AMBER,true)
	_note.hide()
	stack.add_child(_note)
	_footer=HBoxContainer.new()
	_footer.add_theme_constant_override("separation",8)
	stack.add_child(_footer)
	_timer=Timer.new()
	_timer.wait_time=1.0
	_timer.timeout.connect(_refresh_live)
	add_child(_timer)

func _layout() -> void:
	if not is_instance_valid(_panel) or size.x<=0 or size.y<=0: return
	var target := Vector2(minf(size.x*0.94,990.0), minf(size.y*0.945,695.0))
	_panel.size=target
	_panel.position=((size-target)*0.5).round()
	var narrow := target.x < 670
	if narrow!=_compact and visible:
		_need_layout=true
	_compact=narrow

func open_app(id: String="home") -> void:
	if not is_node_ready():
		call_deferred("open_app",id)
		return
	if life == null: return
	if not NAMES.has(id) and id!="home": id="home"
	var opening := not visible or _closing
	_closing=false
	visible=true
	_layout()
	if opening:
		if _tween: _tween.kill()
		modulate.a=0
		_tween=create_tween()
		_tween.tween_property(self,"modulate:a",1.0,0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_timer.start()
	_scroll.scroll_vertical=0
	_show(id)

func close_phone() -> void:
	if not visible or _closing: return
	_closing=true
	_timer.stop()
	if _tween: _tween.kill()
	_tween=create_tween()
	_tween.tween_property(self,"modulate:a",0.0,0.11)
	_tween.tween_callback(func():
		hide()
		_closing=false
		modulate.a=1
		dismissed.emit()
	)

func _input(e: InputEvent) -> void:
	if not visible: return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()

func _go_back() -> void:
	match app:
		"home": close_phone()
		"cart": _show("food")
		"confirm": _show(prev_app)
		_: _show("home")

func _show(id:String, keep_scroll:=false) -> void:
	if _closing: return
	var previous_app := app
	var old_scroll := _scroll.scroll_vertical
	app=id
	if not keep_scroll and previous_app!=id: _row_window=16
	_clear(_body)
	_clear(_footer)
	_note.hide()
	_back.visible=id!="home"
	_title.text=str(NAMES.get(id,{"home":"Смартфон","cart":"Корзина","confirm":"Проверка покупки"}.get(id,"Смартфон")))
	_need_layout=false
	_clock.text="День %d   ·   %s"%[life.day(),life.clock_text()]
	_balance.text=_money(int(life.s.get("cash",0)))
	match app:
		"home": _home()
		"food": _food()
		"cart": _cart()
		"gear": _gear()
		"clothes": _clothing()
		"bank": _bank()
		"stats": _stats()
		"notifications": _notifications()
		"confirm": _confirmation()
	_footer.visible=_footer.get_child_count()>0
	_last_stamp=_stamp()
	_last_views=int(life.s.get("career",{}).get("views",0))
	if keep_scroll:
		_scroll.set_deferred("scroll_vertical",old_scroll)
	else:
		_scroll.scroll_vertical=0
	app_changed.emit(id)

func _stamp() -> String:
	return "%d/%d/%d/%d/%d"%[int(life.s.cash),life.s.deliveries.size(),life.s.ledger.size(),life.s.notices.size(),int(life.s.minute)]

func _refresh_live() -> void:
	if not visible or _closing or life==null: return
	if _need_layout:
		_show(app,true)
		return
	_clock.text="День %d   ·   %s"%[life.day(),life.clock_text()]
	_balance.text=_money(int(life.s.cash))
	var stamp:=_stamp()
	if app=="stats" and int(life.s.get("career",{}).get("views",0))!=_last_views:
		_show(app,true)
		return
	if app=="home":
		for n in _body.find_children("*","Label",true,false):
			if n.has_meta("vital"):
				n.text="%d из 100"%roundi(float(life.s.get(str(n.get_meta("vital")),0)))
	if stamp==_last_stamp: return
	var old:=_last_stamp.split("/")
	_last_stamp=stamp
	# Don't rebuild a dragged list at every game minute. Only its ETA labels
	# update, so the scroll position and a finger held above +/- stay intact.
	if old.size()!=5: return
	var changed_economy:bool = int(old[0])!=int(life.s.cash) or int(old[1])!=life.s.deliveries.size() or int(old[3])!=life.s.notices.size()
	if changed_economy and app in ["home","bank","notifications","food","cart","stats"]:
		_show(app,true)
		return
	if app=="food" or app=="home":
		for n in _body.find_children("*","Label",true,false):
			if n.has_meta("due_minute"):
				n.text=_eta(int(n.get_meta("due_minute")))

func _home() -> void:
	var hero:=_card(_body,Color("#29433e"),Color("#48635a"))
	hero.add_child(_label("ЛИЧНЫЙ КАБИНЕТ",13,MINT))
	var pending:int=life.s.deliveries.size()
	hero.add_child(_label("День %d в квартире"%int(life.day()),23,INK))
	if pending>0:
		var eta:=_label("",16,SUB)
		eta.set_meta("due_minute",int(life.s.deliveries[0].due))
		eta.text=_eta(int(life.s.deliveries[0].due))
		hero.add_child(eta)
	else: hero.add_child(_label("Заказы, покупки и новости канала в одном месте.",16,SUB,true))
	var grid:=GridContainer.new()
	grid.columns=2 if _compact else 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	_body.add_child(grid)
	for app_id in ["food","gear","clothes","bank","stats","notifications"]:
		var id:=str(app_id)
		var btn:=_button("",func(): _show(id))
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size=Vector2(0,66 if _compact else 80)
		btn.tooltip_text=str(NAMES[id])
		grid.add_child(btn)
		var h:=HBoxContainer.new()
		btn.add_child(h)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left=9
		h.offset_right=-4
		h.add_theme_constant_override("separation",8)
		h.alignment=BoxContainer.ALIGNMENT_CENTER
		h.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var graphic:=TextureRect.new()
		graphic.texture=_texture("icon_"+id)
		graphic.modulate=Color(ACCENTS[id])
		graphic.custom_minimum_size=Vector2(26,26)
		graphic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		graphic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		graphic.mouse_filter=Control.MOUSE_FILTER_IGNORE
		h.add_child(graphic)
		var v:=VBoxContainer.new()
		v.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		v.mouse_filter=Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		v.add_theme_constant_override("separation",1)
		v.add_child(_label(str(NAMES[id]),17,INK))
		if not _compact: v.add_child(_label(str(CAPTIONS[id]),13,SUB))

	_section("Сегодня", "")
	var briefing:=HBoxContainer.new()
	briefing.add_theme_constant_override("separation",8)
	_body.add_child(briefing)
	var food_stat:=_card(briefing,Color("#263a36"))
	food_stat.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	food_stat.add_child(_label("Сытость",14,SUB))
	var food_number:=_label("%d из 100"%roundi(float(life.s.satiety)),19,INK)
	food_number.set_meta("vital","satiety")
	food_stat.add_child(food_number)
	var energy_stat:=_card(briefing,Color("#333b3d"))
	energy_stat.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	energy_stat.add_child(_label("Энергия",14,SUB))
	var energy_number:=_label("%d из 100"%roundi(float(life.s.energy)),19,INK)
	energy_number.set_meta("vital","energy")
	energy_stat.add_child(energy_number)
	var latest:=_card(_body)
	latest.add_child(_label("ПОСЛЕДНЯЯ ОПЕРАЦИЯ",13,MINT))
	if not life.s.ledger.is_empty():
		var entry:Dictionary=life.s.ledger.back()
		latest.add_child(_label("%s   ·   %s"%[str(entry.label),_money(int(entry.amount))],18,INK,true))
	else: latest.add_child(_label("Операций пока нет",16,SUB))


func _food() -> void:
	if not life.s.deliveries.is_empty():
		var tr:=_card(_body,Color("#2a403b"))
		tr.add_child(_label("В ПУТИ",13,MINT))
		for d in life.s.deliveries:
			var eta:=_label(_eta(int(d.due)),15,SUB,true)
			eta.set_meta("due_minute",int(d.due))
			tr.add_child(eta)
	_section("Меню", "Добавь блюда в корзину. Курьер оставит заказ в холодильнике.")
	for k in life.FOOD:
		var id:=str(k)
		var f:Dictionary=life.FOOD[id]
		var row:=_row(_body)
		var art:=TextureRect.new()
		art.texture=_texture("meal_"+id)
		art.custom_minimum_size=Vector2(70,50) if _compact else Vector2(90,64)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(art)
		var desc:=_column(row)
		desc.add_child(_label(str(f.name),18,INK,true))
		desc.add_child(_label("%s  ·  +%d сытости"%[_money(int(f.price)),int(f.satiety)],15,SUB,true))
		if not _compact: desc.add_child(_label(str(f.get("description","")),14,SUB,true))
		var minus:=_button("",func(): _adjust_cart(id,-1),false,"minus")
		minus.disabled=int(cart.get(id,0))<=0
		minus.tooltip_text="Убрать одну порцию"
		row.add_child(minus)
		row.add_child(_label(str(cart.get(id,0)),17,INK))
		var plus:=_button("",func(): _adjust_cart(id,1),false,"plus")
		plus.tooltip_text="Добавить одну порцию"
		plus.disabled=int(cart.get(id,0))>=9
		row.add_child(plus)
	var checkout:=_button("Корзина · %s"%_money(_total()),func(): _show("cart"),true,"cart")
	checkout.disabled=cart.is_empty()
	_wide_footer(checkout)

func _adjust_cart(id:String,delta:int) -> void:
	var n:=clampi(int(cart.get(id,0))+delta,0,9)
	if n<=0: cart.erase(id)
	else: cart[id]=n
	_show(app,true)

func _cart() -> void:
	if cart.is_empty():
		_section("Корзина пуста","В меню можно выбрать одно или несколько блюд.")
		_wide_footer(_button("Перейти в меню",func(): _show("food"),true))
		return
	_section("Проверь заказ","Оплата игровой валютой. После доставки еда появится в холодильнике.")
	for k in cart:
		var id:=str(k)
		var f:Dictionary=life.FOOD[id]
		var row:=_row(_body)
		var col:=_column(row)
		col.add_child(_label(str(f.name),18,INK,true))
		col.add_child(_label("%d × %s"%[int(cart[id]),_money(int(f.price))],15,SUB))
		row.add_child(_label(_money(int(cart[id])*int(f.price)),18,INK))
	var total:=_total()
	_info("К оплате",_money(total))
	if int(life.s.cash)<total: _section("Не хватает %s"%_money(total-int(life.s.cash)), "Вернись в меню, чтобы изменить заказ.")
	_wide_footer(_button("Изменить заказ",func(): _show("food")))
	var pay:=_button("Оплатить · %s"%_money(total),func():
		if life.order_food(cart.duplicate()):
			cart.clear()
			_show("food")
			_feedback("Заказ принят. Срок доставки указан над меню.",true)
		else: _feedback(str(life.last_error))
	,true)
	pay.disabled=int(life.s.cash)<total
	_wide_footer(pay)

func _gear() -> void:
	_section("Комплектующие и техника","Сначала приобретается следующий уровень. Каждая покупка улучшает рабочее место.")
	for k in life.GEAR:
		var id:=str(k)
		var info:Dictionary=life.GEAR[id]
		var t:int=int(life.s.gear.get(id,0))
		var prices:Array=info.prices
		var tiers:Array=info.tiers
		var row:=_row(_body)
		var col:=_column(row)
		col.add_child(_label(str(info.name)+" · "+str(tiers[t]),18,INK,true))
		var done:=t+1>=tiers.size()
		col.add_child(_label(str(info.effect),15,SUB,true))
		if not done: col.add_child(_label("Следующее: "+str(tiers[t+1]),15,AMBER,true))
		var btn:=_button("Максимум" if done else _money(int(prices[t+1])),func(): _confirm_for("gear",id))
		btn.disabled=done
		row.add_child(btn)

func _clothing() -> void:
	var items:Array=clothes_provider.call() if clothes_provider.is_valid() else []
	_section("Магазин одежды","Купленные вещи доступны в шкафу квартиры.")
	var filters:Array[String]=["Все"]
	for item in items:
		var category:=str(item.get("category",""))
		if not category.is_empty() and not filters.has(category): filters.append(category)
	if not filters.has(filtered_style): filtered_style="Все"
	if filters.size()>1:
		var frow:=HFlowContainer.new()
		frow.add_theme_constant_override("h_separation",5)
		frow.add_theme_constant_override("v_separation",5)
		_body.add_child(frow)
		for f in filters:
			var val:=str(f)
			var fb:=_button(val,func(): filtered_style=val; _show("clothes"),filtered_style==val)
			frow.add_child(fb)
	for item in items:
		if filtered_style!="Все" and str(item.get("category",""))!=filtered_style: continue
		var id:=str(item.get("id",""))
		var row:=_row(_body)
		var tex= item.get("texture")
		if tex is Texture2D:
			var art:=TextureRect.new()
			art.texture=tex
			art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.custom_minimum_size=Vector2(62,54)
			row.add_child(art)
		var col:=_column(row)
		col.add_child(_label(str(item.get("name",id)),18,INK,true))
		col.add_child(_label(str(item.get("category","")),15,SUB))
		var owned:=bool(item.get("owned",false))
		var btn:=_button("В шкафу" if owned else _money(int(item.get("price",0))),func(): _confirm_for("clothes",id))
		btn.disabled=owned or not buy_clothes.is_valid()
		row.add_child(btn)
	if items.is_empty(): _section("Нет доступных позиций","")

func _confirm_for(source:String,id:String) -> void:
	prev_app=source
	_pending_id=id
	_show("confirm")

func _confirmation() -> void:
	var name_ := ""
	var price := 0
	if prev_app=="gear":
		var item:Dictionary=life.GEAR.get(_pending_id,{})
		if item.is_empty(): _show(prev_app); return
		var t:int=int(life.s.gear.get(_pending_id,0))
		if t+1>=item.tiers.size(): _show(prev_app); return
		name_=str(item.name)+" · "+str(item.tiers[t+1])
		price=int(life.gear_price(_pending_id))
	elif clothes_provider.is_valid():
		for i in clothes_provider.call():
			if str(i.id)==_pending_id and not bool(i.owned):
				name_=str(i.name)
				price=int(i.price)
				break
	if name_.is_empty(): _show(prev_app); return
	_section("Подтверждение",name_)
	_info("Стоимость",_money(price))
	_info("На счёте",_money(int(life.s.cash)))
	if price<=int(life.s.cash): _info("После покупки",_money(int(life.s.cash)-price))
	else: _section("Не хватает %s"%_money(price-int(life.s.cash)),"Можно взять заказ на монтаж за компьютером.")
	_wide_footer(_button("Отмена",func(): _show(prev_app)))
	var btn:=_button("Купить · %s"%_money(price),func():
		var ok:=false
		var msg:=""
		if prev_app=="gear":
			ok=bool(life.buy_gear(_pending_id))
			if not ok: msg=str(life.last_error)
		elif buy_clothes.is_valid():
			var result=buy_clothes.call(_pending_id)
			if result is Dictionary:
				ok=bool(result.get("ok",false))
				msg=str(result.get("message",""))
			else: ok=bool(result)
		if ok:
			_show(prev_app)
			_feedback("Покупка завершена: "+name_,true)
		else: _feedback(msg if not msg.is_empty() else "Покупка не выполнена.")
	,true)
	btn.disabled=price>int(life.s.cash)
	_wide_footer(btn)

func _bank() -> void:
	var card:=_card(_body,Color("#28463e"))
	card.add_child(_label("ТЕКУЩИЙ СЧЁТ",13,MINT))
	card.add_child(_label(_money(int(life.s.cash)),32,INK))
	_section("История операций","Списания и поступления по игровому счёту.")
	var list:Array=life.s.ledger
	var start:=maxi(0,list.size()-_row_window)
	for idx in range(list.size()-1,start-1,-1):
		var op:Dictionary=list[idx]
		var row:=_row(_body)
		var col:=_column(row)
		col.add_child(_label(str(op.get("label","Операция")),17,INK,true))
		col.add_child(_label(_at(int(op.at))+"  ·  Остаток "+_money(int(op.balance)),14,SUB,true))
		var change:=int(op.amount)
		row.add_child(_label(("+" if change>0 else "")+_money(change),18,MINT if change>0 else AMBER))
	if list.is_empty(): _section("Пока нет операций","")
	_more(list.size())

func _stats() -> void:
	if channel==null: return
	var a:Dictionary=channel.summary()
	if str(a.get("name","")).is_empty():
		_section("Канал ещё не создан","Сядь за компьютер и задай своему каналу название.")
		return
	var card:=_card(_body,Color("#323e43"))
	card.add_child(_label("КАНАЛ  /  АНАЛИТИКА",13,MINT))
	card.add_child(_label(str(a.name),25,INK,true))
	var line:=HFlowContainer.new()
	line.add_theme_constant_override("h_separation",12)
	card.add_child(line)
	for kv in [["Подписчики","subscribers"],["Просмотры","views"],["Лайки","likes"],["Комментарии","comments"]]:
		line.add_child(_label("%s: %d"%[kv[0],int(a.get(kv[1],0))],16,SUB))
	_info("Доход канала",_money(int(a.get("income",0))))
	for s in channel.skill_info():
		_info(str(s.name),"Ур. %d · %d/%d опыта"%[int(s.level),int(s.xp),int(s.next)])
	var videos:Array=a.get("publications",[])
	if videos.is_empty(): _section("Публикаций пока нет","Подготовь первый ролик в студии на компьютере.")
	else: _section("Публикации","Статистика растёт в течение игрового времени.")
	for idx in range(mini(_row_window,videos.size())):
		var v:Dictionary=videos[idx]
		var tile:=_card(_body)
		tile.add_child(_label(str(v.title),18,INK,true))
		tile.add_child(_label("%s · %s"%[str(v.get("topic_name","")),_at(int(v.published_at))],14,SUB,true))
		tile.add_child(_label("Просмотры %d  ·  Лайки %d  ·  Комментарии %d  ·  Доход %s"%[int(v.views),int(v.likes),int(v.comments),_money(int(v.income))],15,MINT,true))
		for sample in v.get("comment_samples",[]):
			tile.add_child(_label("«%s»"%str(sample),15,SUB,true))
	_more(videos.size())

func _notifications() -> void:
	var list:Array=life.s.notices
	_section("События","Доставка, работа и важные изменения в одном месте.")
	var start:=maxi(0,list.size()-_row_window)
	for idx in range(list.size()-1,start-1,-1):
		var n:Dictionary=list[idx]
		var tile:=_card(_body)
		tile.add_child(_label(_at(int(n.at)),14,MINT))
		tile.add_child(_label(str(n.text),17,INK,true))
	if list.is_empty(): _section("Новых событий нет","Когда придёт первый заказ, здесь появится уведомление.")
	_more(list.size())

func _more(count:int) -> void:
	if count>_row_window: _body.add_child(_button("Показать ещё",func(): _row_window+=16; _show(app,true)))

func _money(n:int) -> String:
	var raw:=str(absi(n))
	var result:=""
	for i in range(raw.length()):
		if i>0 and (raw.length()-i)%3==0: result+=" "
		result+=raw.substr(i,1)
	return ("−" if n<0 else "")+result+" ₽"

func _at(minute:int) -> String:
	var m:=maxi(0,minute)
	return "День %d · %02d:%02d"%[floori(m/1440.0)+1,floori((m%1440)/60.0),m%60]

func _eta(due:int) -> String:
	return "Доставка · осталось %d мин"%maxi(0,due-int(life.s.minute))

func _total() -> int:
	if cart.is_empty(): return 0
	return maxi(0,int(life.cart_price(cart)))

func _section(t:String,sub:String) -> void:
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",2)
	_body.add_child(v)
	v.add_child(_label(t,20,INK,true))
	if not sub.is_empty(): v.add_child(_label(sub,15,SUB,true))

func _info(left:String,right:String) -> void:
	var r:=_row(_body)
	var l:=_label(left,16,SUB,true)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(_label(right,17,INK,true))

func _feedback(msg:String,ok:=false) -> void:
	_note.text=msg
	_note.add_theme_color_override("font_color",MINT if ok else AMBER)
	_note.visible=not msg.is_empty()

func _wide_footer(b:Button) -> void:
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_footer.add_child(b)

func _card(parent:Node,color:=TILE,edge:=EDGE) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_box(color,12,edge,1,13,9))
	parent.add_child(panel)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",3)
	panel.add_child(v)
	return v

func _row(parent:Node) -> HBoxContainer:
	var tile:=_card(parent)
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",8)
	tile.add_child(h)
	return h

func _column(parent:Node) -> VBoxContainer:
	var col:=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation",1)
	parent.add_child(col)
	return col

func _label(t:String,fontsize:int,color:Color,wrap:=false) -> Label:
	var l:=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",fontsize)
	l.add_theme_color_override("font_color",color)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func _button(t:String,cb:Callable,active:=false,asset:="") -> Button:
	var b:=Button.new()
	b.text=t
	b.custom_minimum_size=Vector2(44,44)
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_constant_override("icon_max_width",21)
	if not asset.is_empty():
		b.icon=_texture("icon_"+asset)
		if t.is_empty(): b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var bg:=MINT if active else TILE
	var fg:=NAVY if active else INK
	b.add_theme_stylebox_override("normal",_box(bg,10,Color("#73baa3") if active else EDGE,1,10,3))
	b.add_theme_stylebox_override("hover",_box(bg.lightened(0.09),10,MINT,1,10,3))
	b.add_theme_stylebox_override("pressed",_box(bg.darkened(0.12),10,MINT,2,10,3))
	b.add_theme_stylebox_override("disabled",_box(Color("#24302f"),10,Color("#354441"),1,10,3))
	for n in ["font_color","font_hover_color","font_pressed_color","icon_normal_color","icon_hover_color","icon_pressed_color"]: b.add_theme_color_override(n,fg)
	b.add_theme_color_override("font_disabled_color",Color("#9aada5"))
	b.add_theme_color_override("icon_disabled_color",Color("#708681"))
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	# Defer until Godot finishes dispatching the current touch release. Most
	# callbacks rebuild the app and detach this very button. A late second
	# tap on a replaced checkout is discarded instead of buying twice.
	b.pressed.connect(func(): _dispatch_button.call_deferred(weakref(b),cb))
	return b

func _dispatch_button(ref: WeakRef,cb:Callable) -> void:
	var b=ref.get_ref()
	if not is_instance_valid(b) or not b.is_inside_tree() or not b.is_visible_in_tree() or b.disabled or _closing: return
	if cb.is_valid(): cb.call()

func _texture(stem:String) -> Texture2D:
	if not _textures.has(stem):
		var p:=PATH+stem+".svg"
		_textures[stem]=load(p) if ResourceLoader.exists(p) else null
	return _textures[stem]

func _box(bg:Color,r:int,border:Color,line:int,px:int,py:int) -> StyleBoxFlat:
	var key:="%s-%s-%d-%d-%d-%d"%[bg.to_html(),border.to_html(),r,line,px,py]
	if _assets.has(key): return _assets[key]
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.set_corner_radius_all(r)
	style.border_color=border
	style.set_border_width_all(line)
	style.content_margin_left=px
	style.content_margin_right=px
	style.content_margin_top=py
	style.content_margin_bottom=py
	_assets[key]=style
	return style

func _clear(n:Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
