extends Control
## Career OS, a full-screen modal drawn at native UI resolution. No per-frame
## polling when hidden: a 1 Hz Timer updates clocks and delivery countdowns.
signal dismissed
signal app_changed(id: String)
# Shared Atelier HUD colors, with a deeper display well and a lilac metal shell.
const NAVY := Color("#211a37")
const BASE := Color("#211e34")
const INK := Color("#fff4dd")
const SUB := Color("#c9b9e8")
const MINT := Color("#8df4dc")
const AMBER := Color("#f5bf8d")
const ICE := Color("#8fd8f5")
const TILE := Color("#2a2446")
const EDGE := Color("#594977")
const ACCENT := Color("#b18cf4")
const NAMES := {"food":"Доставка еды","gear":"Электроника","clothes":"Одежда","bank":"Банк","stats":"Мой канал","notifications":"Уведомления","messages":"Сообщения","donations":"Донаты"}
const HOME_NAMES := {"food":"Еда","gear":"Техника","clothes":"Одежда","bank":"Банк","stats":"Мой канал","notifications":"События","messages":"Сообщения","donations":"Донаты"}
const CAPTIONS := {"food":"Блюда и заказы","gear":"Техника для студии","clothes":"Вещи для One","bank":"Счёт и операции","stats":"Аудитория и ролики","notifications":"События дня","messages":"Письма, счета и приглашения","donations":"Кошелёк трансляций и вопросы зрителей"}
const SMS_VIEW := preload("res://career/phone_messages57.gd")
const DONATIONS_VIEW := preload("res://career/phone_donations57.gd")
const SOCIAL_VIEW := preload("res://career/social_platforms_view57.gd")
const SOCIAL_NAMES := {"kadr":"Кадр","efir":"Эфир"}
const SOCIAL_CAPTIONS := {"kadr":"Съёмка и монтаж влогов","efir":"Прямые эфиры и чат"}
const PATH := "res://career/phone_assets/"
const ART_PATH := "res://data/ui57/phone/"
const HUD_PATH := "res://data/ui57/"
var life
var channel
var clothes_provider := Callable()
var buy_clothes := Callable()
var app := "home"
var prev_app := "home"
var cart: Dictionary = {}
var filtered_style := ""
var _timer: Timer
var _device: Control
var _panel: PanelContainer
var _header: HBoxContainer
var _home_key: Button
var _inner_close: Button
var _outer_close: Button
var _hero_time: Label
var _hero_day: Label
var _vital_labels: Dictionary = {}
var _vital_bars: Dictionary = {}
var _bold_font: FontVariation
var _body: VBoxContainer
var _scroll: ScrollContainer
var _swipe: Node
var _footer: HFlowContainer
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
var _shop_scroll63:=0
var _shop_choice63:=""
var _shop_epoch63:=0
var _shop_focus63:=false
var _try_origin63:="clothes"
var _catalog_button63:Button
const FITTING63=preload("res://career/fitting_preview63.gd")
var _textures := {}
var _assets := {}
var _need_layout := false
var _compact := false
var _sms_view := SMS_VIEW.new()
var _sms_id := ""
var _sms_signature := 0
var _sms_inbox_scroll := 0
var _sms_save_warnings: Dictionary = {}
var _sms_badge: PanelContainer
var _sms_badge_number: Label
var _social_view := SOCIAL_VIEW.new()
var _social_peek := Callable()
var _social_apply := Callable()
var _social_key := ""
var _social_feedback := ""
var _social_ok := false
var _social_channel_text := ""
var _social_origin := 0

var _donations_view := DONATIONS_VIEW.new()
var _donation_peek := Callable()
var _donation_apply := Callable()
var _donation_key := ""
var _donation_feedback := ""
var _donation_ok := false
var _donation_badge: Label

func setup_donations(peek:Callable,apply:Callable) -> void:
	_donation_peek=peek
	_donation_apply=apply

func setup_social(peek:Callable,apply:Callable) -> void:
	_social_peek=peek
	_social_apply=apply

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
	_swipe=preload("res://career/device_swipe.gd").new()
	add_child(_swipe)
	_swipe.setup(self,_device,_scroll,null,_efir_chat_scroll)
	resized.connect(_layout)
	_layout()

func _build() -> void:
	_bold_font = FontVariation.new()
	_bold_font.base_font = ThemeDB.fallback_font
	_bold_font.variation_embolden = 0.43
	_shade = ColorRect.new()
	_shade.color = Color(0.047,0.026,0.088,0.41)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: close_phone()
	)
	_device = Control.new()
	_device.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_device)
	var bezel := NinePatchRect.new()
	bezel.texture = _texture_from(ART_PATH, "bezel")
	bezel.patch_margin_left = 42
	bezel.patch_margin_top = 42
	bezel.patch_margin_right = 42
	bezel.patch_margin_bottom = 42
	bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(bezel)
	bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Volume/power rails are decorative pieces of the shell, not game controls.
	_side_rail(false,108,32)
	_side_rail(false,149,43)
	_side_rail(true,122,56)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel",_box(BASE,32,Color("#120d23"),2,14,9))
	_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	_device.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left=9
	_panel.offset_top=9
	_panel.offset_right=-9
	_panel.offset_bottom=-9
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	_panel.add_child(stack)
	var status_plate:=Control.new()
	status_plate.custom_minimum_size.y=29
	status_plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_child(status_plate)
	var status:=HBoxContainer.new()
	status.add_theme_constant_override("separation",7)
	status_plate.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status.offset_left=5
	status.offset_right=-4
	var brand:=_label("АТЕЛЬЕ",12,SUB,false,true)
	status.add_child(brand)
	var spacer := Control.new()
	spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status.add_child(spacer)
	_clock = _label("",13,SUB,false,true)
	status.add_child(_clock)
	_inner_close=_button("",Callable(self,"close_phone"),false,"close")
	_inner_close.custom_minimum_size=Vector2(36,36)
	_inner_close.tooltip_text="Закрыть смартфон"
	status.add_child(_inner_close)
	var lens:=Panel.new()
	lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens.add_theme_stylebox_override("panel",_box(Color("#090717"),11,Color("#48385d"),1,0,0))
	status_plate.add_child(lens)
	lens.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lens.offset_left=-9
	lens.offset_top=-9
	lens.offset_right=9
	lens.offset_bottom=9
	var lens_glint:=Panel.new()
	lens_glint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens_glint.add_theme_stylebox_override("panel",_box(Color("#59458a"),3,Color("#111126"),1,0,0))
	lens.add_child(lens_glint)
	lens_glint.position=Vector2(5,5)
	lens_glint.size=Vector2(5,5)
	_header = HBoxContainer.new()
	_header.add_theme_constant_override("separation",7)
	stack.add_child(_header)
	_back = _button("", func(): _go_back(), false,"back")
	_back.tooltip_text="Назад"
	_header.add_child(_back)
	_title = _label("Смартфон",22,INK,false,true)
	_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	_header.add_child(_title)
	var balance_plate:=PanelContainer.new()
	balance_plate.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	balance_plate.add_theme_stylebox_override("panel",_box(TILE,15,EDGE,1,8,4))
	_header.add_child(balance_plate)
	_balance = _label("",15,MINT,false,true)
	balance_plate.add_child(_balance)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus=true
	stack.add_child(_scroll)
	var scroll_bar:=_scroll.get_v_scroll_bar()
	scroll_bar.add_theme_stylebox_override("scroll",_box(Color("#28213d"),3,Color.TRANSPARENT,0,2,2))
	scroll_bar.add_theme_stylebox_override("grabber",_box(Color("#765aa1"),3,Color.TRANSPARENT,0,3,3))
	scroll_bar.add_theme_stylebox_override("grabber_highlight",_box(ACCENT,3,Color.TRANSPARENT,0,3,3))
	scroll_bar.add_theme_stylebox_override("grabber_pressed",_box(MINT,3,Color.TRANSPARENT,0,3,3))
	_body=VBoxContainer.new()
	_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",8)
	_scroll.add_child(_body)
	_note=_label("",15,AMBER,true)
	_note.hide()
	stack.add_child(_note)
	_footer=HFlowContainer.new()
	_footer.add_theme_constant_override("h_separation",6)
	_footer.add_theme_constant_override("v_separation",5)
	stack.add_child(_footer)
	_home_key=Button.new()
	_home_key.tooltip_text="Домой"
	_home_key.custom_minimum_size.y=31
	_home_key.flat=true
	_home_key.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_home_key.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,10,ACCENT,1,2,2))
	stack.add_child(_home_key)
	var gesture:=Panel.new()
	gesture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gesture.add_theme_stylebox_override("panel",_box(Color("#e8d9f9"),4,Color.TRANSPARENT,0,0,0))
	_home_key.add_child(gesture)
	gesture.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	gesture.offset_left=-44
	gesture.offset_right=44
	gesture.offset_top=-2
	gesture.offset_bottom=2
	_home_key.pressed.connect(func(): _dispatch_button.call_deferred(weakref(_home_key),func(): _show("home")))
	_outer_close = _button("",Callable(self,"close_phone"),false,"close")
	_outer_close.tooltip_text = "Закрыть смартфон"
	_outer_close.custom_minimum_size=Vector2(52,52)
	_outer_close.add_theme_constant_override("icon_max_width",28)
	_outer_close.add_theme_stylebox_override("normal",_box(Color("#3b3257"),26,Color("#8c70bb"),1,10,3))
	_outer_close.add_theme_stylebox_override("hover",_box(Color("#564372"),26,ACCENT,1,10,3))
	_outer_close.add_theme_stylebox_override("pressed",_box(Color("#302748"),26,MINT,1,10,3))
	add_child(_outer_close)
	_timer=Timer.new()
	_timer.wait_time=1.0
	_timer.timeout.connect(_refresh_live)
	add_child(_timer)

func _side_rail(right:bool,y:float,length:float) -> void:
	var rail:=Panel.new()
	rail.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rail.add_theme_stylebox_override("panel",_box(Color("#655087"),3,Color("#a283c3"),1,0,0))
	_device.add_child(rail)
	if right:
		rail.anchor_left=1
		rail.anchor_right=1
	rail.offset_left=-1 if right else -3
	rail.offset_right=3 if right else 1
	rail.offset_top=y
	rail.offset_bottom=y+length

func _layout() -> void:
	if not is_instance_valid(_panel) or size.x<=0 or size.y<=0: return
	var target:=Vector2(minf(size.x*0.94,400.0),minf(size.y*0.972,710.0))
	var right_side:=size.x>=target.x+310
	var pos_x:=clampf(size.x*0.735-target.x*0.5,0.0,size.x-target.x-62.0) if right_side else (size.x-target.x)*0.5
	_device.size=target
	_device.position=Vector2(pos_x,(size.y-target.y)*0.5).round()
	_outer_close.visible=right_side
	_inner_close.visible=not right_side
	_outer_close.position=_device.position+Vector2(target.x+13,17)
	_outer_close.size=Vector2(52,52)
	var narrow:=target.x<345 or target.y<650
	if narrow!=_compact and visible: _need_layout=true
	_compact=narrow

func open_app(id: String="home") -> void:
	if not is_node_ready():
		call_deferred("open_app",id)
		return
	if life == null: return
	if not NAMES.has(id) and not (_social_peek.is_valid() and SOCIAL_NAMES.has(id)) and id!="home": id="home"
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
	if app=="fitting63":_clear(_body)
	_swipe.cancel()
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
		"fitting63": _show(_try_origin63)
		"sms_thread":
			_sms_id=""
			_show("messages")
			_scroll.set_deferred("scroll_vertical",_sms_inbox_scroll)
		"kadr","efir":
			_show("home")
			_scroll.set_deferred("scroll_vertical",_social_origin)
		_: _show("home")

func _show(id:String, keep_scroll:=false) -> void:
	if _closing: return
	if id in ["iskra","lenta"]:id="home"
	_swipe.invalidate_taps()
	_shop_epoch63+=1
	var previous_app := app
	var old_scroll := _scroll.scroll_vertical
	if previous_app=="home" and SOCIAL_NAMES.has(id):_social_origin=old_scroll
	if previous_app=="clothes" and id in ["confirm","fitting63"]:
		_shop_scroll63=old_scroll
		_shop_focus63=is_instance_valid(get_viewport().gui_get_focus_owner()) and _body.is_ancestor_of(get_viewport().gui_get_focus_owner())
	app=id
	_catalog_button63=null
	if previous_app!=id:
		_social_feedback=""
		_donation_feedback=""
	if not keep_scroll and previous_app!=id: _row_window=16
	_clear(_body)
	_clear(_footer)
	_note.hide()
	_note.name="SmsFeedback" if id=="sms_thread" else "PhoneFeedback"
	_sms_badge=null
	_sms_badge_number=null
	_donation_badge=null
	_vital_labels.clear()
	_vital_bars.clear()
	_header.visible=id!="home"
	_home_key.disabled=id=="home"
	_title.text=str(SOCIAL_NAMES[id]) if SOCIAL_NAMES.has(id) else str(NAMES.get(id,{"home":"Смартфон","cart":"Корзина","confirm":"Проверка покупки","fitting63":"Примерочная","sms_thread":"Сообщения"}.get(id,"Смартфон")))
	_need_layout=false
	_clock.text=life.clock_text()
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
		"messages": _sms_view.inbox(self,_inbox_rows(),_unread_count())
		"donations": _render_donations()
		"sms_thread": _sms_view.conversation(self,_current_sms())
		"confirm": _confirmation()
		"fitting63": _fitting63()
		"kadr","efir": _render_social(id)
	if app in ["messages","sms_thread"]: _sms_signature=_sms_stamp()
	_footer.visible=_footer.get_child_count()>0
	_last_stamp=_stamp()
	_last_views=int(life.s.get("career",{}).get("views",0))
	if id=="clothes" and previous_app in ["confirm","fitting63"]:
		if _shop_focus63 and is_instance_valid(_catalog_button63):_catalog_button63.grab_focus()
		_restore_catalog_scroll63(_shop_scroll63,_shop_epoch63)
	elif keep_scroll:
		_scroll.set_deferred("scroll_vertical",old_scroll)
	else:
		_scroll.scroll_vertical=0
	app_changed.emit(id)

func _restore_catalog_scroll63(value:int,epoch:int)->void:
	# ScrollContainer clamps writes against its OLD (confirmation page) extent
	# until the nested phone containers have completed their queued resize.
	for n in 2:
		await get_tree().process_frame
		if app!="clothes" or epoch!=_shop_epoch63 or not is_instance_valid(_scroll):return
		_scroll.scroll_vertical=value

func _stamp() -> String:
	return "%d/%d/%d/%d/%d"%[int(life.s.cash),life.s.deliveries.size(),life.s.ledger.size(),life.s.notices.size(),int(life.s.minute)]

func _refresh_live() -> void:
	if not visible or _closing or life==null: return
	if _need_layout:
		_show(app,true)
		return
	_clock.text=life.clock_text()
	_balance.text=_money(int(life.s.cash))
	var stamp:=_stamp()
	if app=="stats" and int(life.s.get("career",{}).get("views",0))!=_last_views:
		_show(app,true)
		return
	if SOCIAL_NAMES.has(app) and _social_peek.is_valid() and int(_swipe.get("_finger"))<0:
		var focus:=get_viewport().gui_get_focus_owner()
		var editing:=focus is LineEdit and is_ancestor_of(focus)
		if app=="efir" or not editing:
			var social_data:Dictionary=_social_peek.call(app)
			if _social_refresh_key(social_data)!=_social_key:
				if not _update_stream_view(social_data) and not editing:_show(app,true)
				return
	if app=="home":
		_refresh_home()
	elif app=="donations" and _donation_peek.is_valid() and int(_swipe.get("_finger"))<0:
		var data:Dictionary=_donation_peek.call()
		if _wallet_render_key(data)!=_donation_key:
			_show(app,true)
			return
	elif app in ["messages","sms_thread"]:
		# Clock/ETA samples alone don't repaint a stable thread; a raw held
		# touch also wins over a redraw when a new message arrives.
		if int(_swipe.get("_finger"))<0 and _sms_stamp()!=_sms_signature:
			_show(app,true)
			return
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
	var hero:=Control.new()
	hero.custom_minimum_size.y=124 if _compact else 173
	_body.add_child(hero)
	var sky:=_graphic(_texture_from(ART_PATH,"wallpaper"),Vector2.ZERO,TextureRect.STRETCH_SCALE)
	hero.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hero_text:=VBoxContainer.new()
	hero_text.alignment=BoxContainer.ALIGNMENT_CENTER
	hero_text.add_theme_constant_override("separation",0)
	hero.add_child(hero_text)
	hero_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero_text.offset_bottom=-27 if _compact else -41
	_hero_time=_label("",46 if _compact else 59,INK,false,true)
	_hero_time.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_hero_time.add_theme_color_override("font_shadow_color",Color("#29193bc4"))
	_hero_time.add_theme_constant_override("shadow_offset_y",2)
	hero_text.add_child(_hero_time)
	_hero_day=_label("",15,INK,false,true)
	_hero_day.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_hero_day.add_theme_color_override("font_shadow_color",Color("#3a1c4ece"))
	_hero_day.add_theme_constant_override("shadow_offset_y",1)
	hero_text.add_child(_hero_day)

	var banking:=_card(_body,Color("#352a53"),Color("#746198"))
	var amount_row:=HBoxContainer.new()
	amount_row.add_theme_constant_override("separation",9)
	banking.add_child(amount_row)
	amount_row.add_child(_graphic(_texture_from(HUD_PATH,"wallet"),Vector2(47,44)))
	var amount_copy:=_column(amount_row)
	amount_copy.add_child(_label("БАЛАНС",11,SUB,false,true))
	amount_copy.add_child(_label(_money(int(life.s.cash)),25,INK,false,true))
	if not life.s.ledger.is_empty():
		var entry:Dictionary=life.s.ledger.back()
		var tx:=VBoxContainer.new()
		tx.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tx.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		tx.add_theme_constant_override("separation",1)
		amount_row.add_child(tx)
		var description:=_label(str(entry.label),12,SUB)
		description.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		description.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		tx.add_child(description)
		var amount:=_label(("+" if int(entry.amount)>0 else "")+_money(int(entry.amount)),15,MINT if int(entry.amount)>=0 else AMBER,false,true)
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		tx.add_child(amount)

	if _social_peek.is_valid():
		var jump:=_button("Соцсети  ↓",_jump_to_social)
		jump.name="PhoneSocialShortcut"
		jump.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		jump.custom_minimum_size.y=34
		_body.add_child(jump)

	var grid:=GridContainer.new()
	grid.columns=3 if _device.size.x>=290 else 2
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",4)
	_body.add_child(grid)
	for id in ["messages","food","gear","clothes","bank","donations","stats","notifications"]:
		if id!="donations" or _donation_peek.is_valid():
			_launcher_tile(grid,id,str(NAMES[id]),str(HOME_NAMES[id]),str(CAPTIONS[id]),ART_PATH)
	if _social_peek.is_valid():
		var title:=_label("СОЦСЕТИ",12,SUB,false,true)
		title.name="PhoneSocialSection"
		_body.add_child(title)
		var socials:=GridContainer.new()
		socials.columns=2
		socials.add_theme_constant_override("h_separation",5)
		socials.add_theme_constant_override("v_separation",4)
		_body.add_child(socials)
		for id in SOCIAL_NAMES:
			var label:=str(SOCIAL_NAMES[id])
			_launcher_tile(socials,id,label,label,str(SOCIAL_CAPTIONS[id]),"res://data/ui57/social/")

	var vitals:=_card(_body,Color("#31274b"),Color("#685386"))
	var duo:=HBoxContainer.new()
	duo.add_theme_constant_override("separation",13)
	vitals.add_child(duo)
	_add_vital(duo,"satiety","Сытость","croissant",Color("#f89b86"))
	_add_vital(duo,"energy","Энергия","energy",MINT)
	_add_hygiene(vitals)
	_refresh_home()
	if not life.s.deliveries.is_empty():
		var pending:=_card(_body,Color("#3a2f51"))
		var eta:=_label(_eta(int(life.s.deliveries[0].due)),15,AMBER,false,true)
		eta.set_meta("due_minute",int(life.s.deliveries[0].due))
		pending.add_child(eta)

func _jump_to_social() -> void:
	if app!="home":return
	var header:=_body.get_node_or_null("PhoneSocialSection") as Control
	if is_instance_valid(header):_scroll.scroll_vertical=roundi(header.position.y)

func _launcher_tile(grid:GridContainer,id:String,label:String,short_name:String,description:String,path:String) -> void:
	var btn:=_button(label,func(): _show(id))
	# Keep the real Button caption for accessibility, keyboard focus and
	# automation; the visible launcher caption is independently placed.
	btn.add_theme_font_size_override("font_size",1)
	for state_ in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color","font_disabled_color","font_outline_color"]:
		btn.add_theme_color_override(state_,Color.TRANSPARENT)
	btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size=Vector2(0,78 if _compact else 101)
	btn.tooltip_text="%s · %s"%[label,description]
	btn.add_theme_stylebox_override("normal",_box(Color.TRANSPARENT,16,Color.TRANSPARENT,0,3,3))
	btn.add_theme_stylebox_override("hover",_box(Color("#44345b"),16,Color("#715a91"),1,3,3))
	btn.add_theme_stylebox_override("pressed",_box(Color("#35284c"),16,ACCENT,1,3,3))
	grid.add_child(btn)
	var tile:=VBoxContainer.new()
	tile.alignment=BoxContainer.ALIGNMENT_CENTER
	tile.add_theme_constant_override("separation",0)
	tile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	btn.add_child(tile)
	tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(_graphic(_texture_from(path,id),Vector2(0,58 if _compact else 74)))
	var caption:=_label(short_name,14 if _compact else 15,INK,false,true)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(caption)
	if SOCIAL_NAMES.has(id): btn.name="SocialPhone_"+id
	if id=="messages":
		btn.name="PhoneMessages"
		_add_sms_badge(btn)


	if id=="donations":
		btn.name="PhoneDonations"
		var amount:=_label("",11,Color("#241832"),false,true)
		amount.name="PhoneDonationsBadge"
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		amount.add_theme_stylebox_override("normal",_box(Color("#ffd8a1"),13,Color("#fff0cb"),1,6,2))
		btn.add_child(amount)
		amount.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		amount.offset_top=3;amount.offset_bottom=25
		amount.offset_left=-56;amount.offset_right=-4
		_donation_badge=amount

func _wallet_render_key(data:Dictionary) -> String:
	return "%s/%s/%s" % [data.get("wallet_revision",0),data.get("today",0),data.get("tier",0)]

func _render_donations() -> void:
	if not _donation_peek.is_valid():return
	var data:Dictionary=_donation_peek.call()
	_donation_key=_wallet_render_key(data)
	_donations_view.build(_body,data,_donation_action)
	if not _donation_feedback.is_empty():_feedback(_donation_feedback,_donation_ok)

func _donation_action(kind:String,value:Variant) -> void:
	if app!="donations" or _closing or not visible or not _donation_apply.is_valid():return
	var result:Dictionary=_donation_apply.call(kind,value)
	_donation_ok=bool(result.get("ok",false))
	_donation_feedback=str(result.get("message",""))
	_show(app,true)


func _social_refresh_key(data:Dictionary) -> String:
	return "%s/%s" % [data.get("refresh_key",""),data.get("channel_subscribers","")]

func _render_social(platform:String) -> void:
	if not _social_peek.is_valid():return
	var data:Dictionary=_social_peek.call(platform)
	_social_key=_social_refresh_key(data)
	if platform=="kadr" and str(data.get("channel_name","")).is_empty():
		var card:=_card(_body,Color("#372f58"))
		card.add_child(_label("Твой канал в Кадре",20,INK,true,true))
		card.add_child(_label("Дай каналу имя перед первой публикацией. Если канал уже создан на компьютере, он появится здесь автоматически.",14,SUB,true))
		var field:=LineEdit.new()
		field.name="SocialChannelName"
		field.text=_social_channel_text
		field.max_length=36
		field.placeholder_text="Название канала"
		field.custom_minimum_size.y=44
		field.text_changed.connect(func(value:String):_social_channel_text=value)
		field.text_submitted.connect(func(value:String):_social_action("name_channel",value,platform))
		card.add_child(field)
		card.add_child(_button("Создать канал",func():_social_action("name_channel",field.text,platform)))
	_social_view.build(_body,platform,data,_social_action.bind(platform),true)
	if not _social_feedback.is_empty():_feedback(_social_feedback,_social_ok)

func _social_action(kind:String,value:Variant,platform:String) -> void:
	if platform!=app or not visible or _closing or not _social_apply.is_valid():return
	var result:Dictionary=_social_apply.call(platform,kind,value)
	_social_ok=bool(result.get("ok",false)) and bool(result.get("saved",true))
	_social_feedback=str(result.get("message",""))
	if bool(result.get("ok",false)):
		if app=="efir" and _update_stream_view(_social_peek.call(app)):
			_feedback(_social_feedback,_social_ok)
		else:_show(app,true)
	else:_feedback(_social_feedback,false)

func _update_stream_view(data:Dictionary) -> bool:
	if app!="efir" or not _social_view.has_method("refresh_live") or not _social_view.refresh_live(app,data):return false
	_social_key=_social_refresh_key(data)
	return true

func _efir_chat_scroll() -> ScrollContainer:
	if app!="efir" or not is_instance_valid(_body):return null
	return _body.find_child("SocialEfirChatScroll",true,false) as ScrollContainer

func has_visible_webcam() -> bool:
	if app!="efir" or _closing or not is_visible_in_tree() or not _social_view.has_method("visible_webcam"):return false
	var image:Control=_social_view.visible_webcam()
	return is_instance_valid(image) and image.is_visible_in_tree() and _scroll.get_global_rect().intersects(image.get_global_rect())

func _add_vital(host:HBoxContainer,key:String,caption:String,asset:String,tint:Color) -> void:
	var cluster:=VBoxContainer.new()
	cluster.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	cluster.add_theme_constant_override("separation",3)
	host.add_child(cluster)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",4)
	cluster.add_child(row)
	row.add_child(_graphic(_texture_from(HUD_PATH,asset),Vector2(29,27)))
	var title:=_label(caption,13,SUB)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(title)
	var number:=_label("",16,INK,false,true)
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	var gauge:=_vital_meter(tint)
	cluster.add_child(gauge)
	_vital_labels[key]=number
	_vital_bars[key]=gauge

func _add_hygiene(host:VBoxContainer) -> void:
	var row:=HBoxContainer.new()
	row.name="PhoneHygiene"
	row.add_theme_constant_override("separation",6)
	host.add_child(row)
	row.add_child(_graphic(_texture_from(HUD_PATH,"hygiene"),Vector2(27,25)))
	row.add_child(_label("Гигиена",13,SUB))
	var gauge:=_vital_meter(ICE)
	gauge.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	gauge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(gauge)
	var number:=_label("",16,INK,false,true)
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	number.custom_minimum_size.x=29
	row.add_child(number)
	_vital_bars["hygiene"]=gauge
	_vital_labels["hygiene"]=number

func _vital_meter(tint:Color) -> ProgressBar:
	var gauge:=ProgressBar.new()
	gauge.custom_minimum_size.y=7
	gauge.show_percentage=false
	gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gauge.add_theme_stylebox_override("background",_box(Color("#211b35"),4,Color("#5c4a77"),1,3,3))
	gauge.add_theme_stylebox_override("fill",_box(tint,4,Color.TRANSPARENT,0,3,3))
	return gauge

func _refresh_home() -> void:
	_hero_time.text=life.clock_text()
	var hour:=int(posmod(int(life.s.minute),1440)/60.0)
	var period:="Ночь" if hour<5 or hour>=22 else ("Утро" if hour<12 else ("День" if hour<18 else "Вечер"))
	_hero_day.text="День %d  ·  %s"%[life.day(),period]
	if is_instance_valid(_sms_badge):
		var unread:=_unread_count()
		_sms_badge.visible=unread>0
		_sms_badge_number.text=str(unread) if unread<=99 else "99+"
	for key in _vital_labels:
		var value:=clampi(roundi(float(life.s.get(key,90.0 if key=="hygiene" else 0.0))),0,100)
		_vital_labels[key].text=str(value)
		_vital_bars[key].value=value

	if is_instance_valid(_donation_badge) and _donation_peek.is_valid():
		var wallet:Dictionary=_donation_peek.call()
		var cash:=int(wallet.get("balance",0))
		_donation_badge.visible=cash>0
		_donation_badge.text=("%d ₽" % cash) if cash<1000 else "999+ ₽"

func _add_sms_badge(tile:Button) -> void:
	_sms_badge=PanelContainer.new()
	_sms_badge.name="PhoneMessagesBadge"
	_sms_badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_sms_badge.custom_minimum_size=Vector2(23,23)
	_sms_badge.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	_sms_badge.add_theme_stylebox_override("panel",_box(MINT,12,Color("#dbffef"),1,4,0))
	tile.add_child(_sms_badge)
	_sms_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_sms_badge.offset_left=-31
	_sms_badge.offset_right=-7
	_sms_badge.offset_top=2
	_sms_badge.offset_bottom=25
	_sms_badge_number=_label("",12,NAVY,false,true)
	_sms_badge_number.name="PhoneMessagesUnread"
	_sms_badge_number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_sms_badge.add_child(_sms_badge_number)

func _inbox_rows() -> Array:
	return life.sms_inbox() if life.has_method("sms_inbox") else []

func _unread_count() -> int:
	return int(life.sms_unread_count()) if life.has_method("sms_unread_count") else 0

func _current_sms() -> Dictionary:
	return life.sms_thread(_sms_id) if life.has_method("sms_thread") else {}

func _sms_stamp() -> int:
	if app=="messages": return hash(_inbox_rows())
	var row:=_current_sms()
	return hash([row,int(life.s.cash)]) if str(row.get("kind",""))=="bill" and str(row.get("status","")) in ["pending","overdue"] else hash(row)

func _open_sms_thread(id:String) -> void:
	if app!="messages" or not life.has_method("sms_thread"): return
	var row:Dictionary=life.sms_thread(id)
	if row.is_empty(): return
	_sms_id=id
	_sms_inbox_scroll=_scroll.scroll_vertical
	var read_ok:=not bool(row.get("unread",false)) or bool(life.sms_mark_read(id))
	_show("sms_thread")
	if not read_ok: _feedback("Не удалось отметить сообщение прочитанным.")

func _pay_sms(id:String,sequence:int) -> void:
	if app!="sms_thread" or id!=_sms_id or not life.has_method("sms_pay"): return
	# The backend validates the bill's displayed issuance to reject a stale
	# button as well as a repeated tap; we never charge a later bill here.
	var ok:=bool(life.sms_pay(id,sequence))
	var message:=str(life.last_error)
	if ok and not message.is_empty():
		_sms_save_warnings[_sms_key(id,sequence)]="Списание принято в этой сессии, но сохранить его не удалось. Не оплачивай тот же счёт снова."
	_show("sms_thread",true)
	if not ok: _feedback(message if not message.is_empty() else "Не удалось оплатить счёт. Проверь баланс и попробуй снова.")

func _reply_sms(id:String,answer:String) -> void:
	if app!="sms_thread" or id!=_sms_id or not life.has_method("sms_reply"): return
	var sequence:=int(_current_sms().get("sequence",1))
	var ok:=bool(life.sms_reply(id,answer))
	var message:=str(life.last_error)
	if ok and not message.is_empty():
		_sms_save_warnings[_sms_key(id,sequence)]="Ответ принят в этой сессии, но сохранить его не удалось. Не отправляй тот же ответ снова."
	_show("sms_thread",true)
	if not ok: _feedback(message if not message.is_empty() else "Не удалось сохранить ответ.")

func _sms_key(id:String,sequence:int) -> String:
	return "%s/%d"%[id,sequence]

func _sms_warning_for(row:Dictionary) -> String:
	return str(_sms_save_warnings.get(_sms_key(str(row.get("id","")),int(row.get("sequence",-1))),""))

func _graphic(tex:Texture2D,minimum:Vector2,stretch:=TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var rect:=TextureRect.new()
	rect.texture=tex
	rect.custom_minimum_size=minimum
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode=stretch
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return rect

func _app_intro(icon_id:String,heading:String,detail:String) -> void:
	var card:=_card(_body,Color("#3b3257"),Color("#746198"))
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",9)
	card.add_child(row)
	row.add_child(_graphic(_texture_from(ART_PATH,icon_id),Vector2(57,57)))
	var copy:=_column(row)
	copy.add_child(_label(heading,19,INK,true,true))
	if not detail.is_empty(): copy.add_child(_label(detail,14,SUB,true))

func _food() -> void:
	if not life.s.deliveries.is_empty():
		var tr:=_card(_body,Color("#35294b"))
		tr.add_child(_label("В ПУТИ",13,MINT))
		for d in life.s.deliveries:
			var eta:=_label(_eta(int(d.due)),15,SUB,true)
			eta.set_meta("due_minute",int(d.due))
			tr.add_child(eta)
	_app_intro("food","Меню","Добавь блюда в корзину. Курьер оставит заказ в холодильнике.")
	for k in life.FOOD:
		var id:=str(k)
		var f:Dictionary=life.FOOD[id]
		var row:=_row(_body)
		var art:=TextureRect.new()
		art.texture=_texture("meal_"+id)
		art.custom_minimum_size=Vector2(54,48) if _compact else Vector2(64,55)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(art)
		var desc:=_column(row)
		desc.add_child(_label(str(f.name),18,INK,true))
		desc.add_child(_label("%s  ·  +%d сытости"%[_money(int(f.price)),int(f.satiety)],15,SUB,true))
		desc.add_child(_label(str(f.get("description","")),13,SUB,true))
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
	_app_intro("gear","Комплектующие и техника","Сначала приобретается следующий уровень. Каждая покупка улучшает рабочее место.")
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
	_app_intro("clothes","Магазин одежды","Aster бесплатно; новые комплекты покупаются целиком. Надевай их в гардеробе.")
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
			var fb:=_button(val,func(): filtered_style=val; _shop_choice63=""; _show("clothes"),filtered_style==val)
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
		col.add_child(_label(("✓ " if _shop_choice63==id else "")+str(item.get("name",id)),18,INK,true))
		col.add_child(_label(str(item.get("detail","")) if not str(item.get("detail","")).is_empty() else str(item.get("category","")),15,SUB,true))
		var owned:=bool(item.get("owned",false))
		var btn:=_button("В шкафу" if owned else _money(int(item.get("price",0))),func(): _confirm_for("clothes",id))
		btn.disabled=owned or not buy_clothes.is_valid()
		var actions:=VBoxContainer.new()
		actions.add_theme_constant_override("separation",1)
		row.add_child(actions);actions.add_child(btn)
		if _can_fit63():
			var try_on:=_button("Примерить",func():_start_fitting63(id,"clothes"))
			actions.add_child(try_on)
			if id==_shop_choice63:_catalog_button63=try_on
		elif id==_shop_choice63 and not btn.disabled:_catalog_button63=btn
	if items.is_empty(): _section("Нет доступных позиций","")

func _confirm_for(source:String,id:String) -> void:
	prev_app=source
	if source=="clothes":_shop_choice63=id
	_pending_id=id
	_show("confirm")

func _can_fit63()->bool:
	if not clothes_provider.is_valid():return false
	var game=clothes_provider.get_object()
	return is_instance_valid(game) and game.has_method("view") and is_instance_valid(game.get("stage"))

func _start_fitting63(id:String,origin:String)->void:
	_shop_choice63=id
	_try_origin63=origin
	_show("fitting63")

func _fitting63()->void:
	var offer:Dictionary={}
	for row in clothes_provider.call():
		if str(row.id)==_shop_choice63:offer=row;break
	if offer.is_empty():_show("clothes");return
	_section(str(offer.name),"Только примерка: образ и баланс не изменяются.")
	var studio=FITTING63.new()
	_body.add_child(studio)
	if not studio.configure(clothes_provider.get_object(),offer):
		studio.queue_free()
		_section("Не удалось показать модель","Вернитесь в каталог.")
	else:
		var tools:=HFlowContainer.new()
		_body.add_child(tools)
		tools.add_child(_button("↶ 45°",studio.turn.bind(-1)))
		tools.add_child(_button("С другой стороны",studio.reverse))
		tools.add_child(_button("45° ↷",studio.turn.bind(1)))
		tools.add_child(_button("Крупнее / целиком",studio.zoom))
	_wide_footer(_button("К покупке" if _try_origin63=="confirm" else "К каталогу",_go_back,true))

func _confirmation() -> void:
	var name_ := ""
	var outfit_detail := ""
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
				outfit_detail=str(i.get("detail",""))
				price=int(i.price)
				break
	if name_.is_empty(): _show(prev_app); return
	_section("Подтверждение",name_)
	if prev_app=="clothes" and _can_fit63():
		_body.add_child(_button("Примерить на One · 3D",func():_start_fitting63(_pending_id,"confirm")))

	if not outfit_detail.is_empty():_section("Весь комплект",outfit_detail)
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
	var card:=_card(_body,Color("#302c50"),Color("#746198"))
	var hero:=HBoxContainer.new()
	hero.add_theme_constant_override("separation",9)
	card.add_child(hero)
	hero.add_child(_graphic(_texture_from(ART_PATH,"bank"),Vector2(62,60)))
	var account:=_column(hero)
	account.add_child(_label("ТЕКУЩИЙ СЧЁТ",12,MINT,false,true))
	account.add_child(_label(_money(int(life.s.cash)),31,INK,false,true))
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
		_app_intro("stats","Канал ещё не создан","Сядь за компьютер и задай своему каналу название.")
		return
	var card:=_card(_body,Color("#392b58"),Color("#746198"))
	var hero:=HBoxContainer.new()
	hero.add_theme_constant_override("separation",9)
	card.add_child(hero)
	hero.add_child(_graphic(_texture_from(ART_PATH,"stats"),Vector2(61,59)))
	var hero_text:=_column(hero)
	hero_text.add_child(_label("КАНАЛ  /  АНАЛИТИКА",12,MINT,false,true))
	hero_text.add_child(_label(str(a.name),23,INK,true,true))
	var metrics:=GridContainer.new()
	metrics.columns=2
	metrics.add_theme_constant_override("h_separation",6)
	metrics.add_theme_constant_override("v_separation",6)
	_body.add_child(metrics)
	for kv in [["Подписчики","subscribers"],["Просмотры","views"],["Лайки","likes"],["Комментарии","comments"]]:
		var tile:=_card(metrics,Color("#30274b"))
		tile.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tile.add_child(_label(str(kv[0]),13,SUB,true))
		tile.add_child(_label(str(int(a.get(kv[1],0))),21,INK,true,true))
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
	_app_intro("notifications","События","Доставка, работа и важные изменения в одном месте.")
	var start:=maxi(0,list.size()-_row_window)
	for idx in range(list.size()-1,start-1,-1):
		var n:Dictionary=list[idx]
		var tile:=_row(_body)
		tile.add_child(_graphic(_texture_from(HUD_PATH,"notification"),Vector2(32,32)))
		var note:=_column(tile)
		note.add_child(_label(_at(int(n.at)),13,MINT))
		note.add_child(_label(str(n.text),16,INK,true))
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
	v.add_child(_label(t,19,INK,true,true))
	if not sub.is_empty(): v.add_child(_label(sub,15,SUB,true))

func _info(left:String,right:String) -> void:
	var r:BoxContainer=_row(_body) if _device.size.x>=300 else _card(_body)
	var l:=_label(left,16,SUB,true)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	r.add_child(l)
	var value:=_label(right,17,INK,_device.size.x<300,true)
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if _device.size.x>=300 else HORIZONTAL_ALIGNMENT_LEFT
	r.add_child(value)

func _feedback(msg:String,ok:=false) -> void:
	_note.text=msg
	_note.add_theme_color_override("font_color",MINT if ok else AMBER)
	_note.visible=not msg.is_empty()

func _wide_footer(b:Button) -> void:
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_footer.add_child(b)

func _card(parent:Node,color:=TILE,edge:=EDGE) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_box(color,16,edge,1,11,8))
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

func _label(t:String,fontsize:int,color:Color,wrap:=false,bold:=false) -> Label:
	var l:=Label.new()
	l.text=t
	if bold: l.add_theme_font_override("font",_bold_font)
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
	b.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_font_override("font",_bold_font)
	b.add_theme_constant_override("icon_max_width",21)
	if not asset.is_empty():
		b.icon=_texture("icon_"+asset)
		if t.is_empty(): b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var bg:=MINT if active else Color("#3b3257")
	var fg:=NAVY if active else INK
	b.add_theme_stylebox_override("normal",_box(bg,16,Color("#c6ffed") if active else Color("#7563aa"),1,10,3))
	b.add_theme_stylebox_override("hover",_box(bg.lightened(0.12),16,MINT if active else ACCENT,1,10,3))
	b.add_theme_stylebox_override("pressed",_box(bg.darkened(0.12),16,MINT if active else ACCENT,2,10,3))
	b.add_theme_stylebox_override("disabled",_box(Color("#28223b"),16,Color("#504565"),1,10,3))
	for n in ["font_color","font_hover_color","font_pressed_color","icon_normal_color","icon_hover_color","icon_pressed_color"]: b.add_theme_color_override(n,fg)
	b.add_theme_color_override("font_disabled_color",Color("#a79aba"))
	b.add_theme_color_override("icon_disabled_color",Color("#9988b0"))
	b.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,16,MINT,2,8,3))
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
	return _texture_from(PATH,stem)

func _texture_from(path:String,stem:String) -> Texture2D:
	var file:=path+stem+".svg"
	if not _textures.has(file):
		_textures[file]=load(file) if ResourceLoader.exists(file) else null
	return _textures[file]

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
		if c.has_method("retire63"):c.retire63()
		n.remove_child(c)
		c.queue_free()
