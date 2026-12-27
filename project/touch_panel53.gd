extends ColorRect

signal done
const ATELIER := preload("res://ui57_system_theme.gd")

var desktop:=preload("res://desktop92.gd").enabled()
var profile
var card := Panel.new()
var sliders := {}
var values := {}
var mode := Button.new()
var reset_button := Button.new()
var done_button := Button.new()
var hint: Label
# Panel touch gestures have their own captures; a finger held in the game never
# acquires a slider simply by crossing into the panel.
var owned := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	color = ATELIER.SCRIM
	add_child(card)
	card.size = Vector2(640, 432)
	card.add_theme_stylebox_override("panel", ATELIER.card())
	ATELIER.rule(card,Vector2(26,0),54,true)
	ATELIER.rule(card,Vector2(26,73),588)
	ATELIER.rule(card,Vector2(26,320),588)
	var title := _label("Управление", Vector2(26,15), Vector2(450,45), 28)
	title.add_theme_font_override("font", ATELIER.title_font(title.get_theme_font("font")))
	_button(done_button,"Готово",Vector2(490,15),Vector2(124,48), true)
	done_button.name = "TouchDone"
	done_button.pressed.connect(func(): done.emit())
	if desktop:
		card.add_child(mode)
		mode.hide()
		for i in 4:
			var row_y:=82.+44.*i
			var key:=_label(["WASD  /  Стрелки","Мышь  /  Колесо","E  /  P","Esc  /  F11"][i],Vector2(26,row_y),Vector2(208,42),18)
			key.add_theme_color_override("font_color",ATELIER.MINT)
			_label(["Передвижение","Поворот камеры  /  Масштаб","Действие  /  Смартфон","Меню или назад  /  Полный экран"][i],Vector2(230,row_y),Vector2(388,42),18)
	else:
		_label("Положение стика",Vector2(26,82),Vector2(258,48),21)
		_button(mode,"",Vector2(292,82),Vector2(322,48))
		mode.name = "TouchMode"
		mode.pressed.connect(_mode)
		_make_slider("deadzone","Мёртвая зона",0.02,0.30,0.01,150)
		_make_slider("sensitivity","Отклик стика",0.60,1.50,0.05,208)
	_make_slider("look_sensitivity","Скорость обзора",0.50,2.0,0.05,266)
	_button(reset_button,"Сбросить",Vector2(26,332),Vector2(176,48))
	reset_button.name = "TouchReset"
	reset_button.pressed.connect(_reset)
	hint = _label("",Vector2(220,328),Vector2(394,74),17)
	hint.add_theme_color_override("font_color", ATELIER.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resized.connect(_layout)
	refresh()
	_layout()

func _layout() -> void:
	var scale_fit := minf(1.0, minf((size.x - 24.0)/640.0, (size.y - 20.0)/432.0))
	card.scale = Vector2.ONE * maxf(0.1,scale_fit)
	card.position = (size - card.size * card.scale) * 0.5

func _label(words: String, xy: Vector2, wh: Vector2, fs: int) -> Label:
	var label := Label.new()
	card.add_child(label); label.position=xy; label.size=wh; label.text=words
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",fs)
	label.add_theme_color_override("font_color",ATELIER.PAPER)
	return label

func _button(button: Button, words: String, xy: Vector2, wh: Vector2, active: bool = false) -> void:
	card.add_child(button); button.text=words; button.position=xy; button.size=wh
	button.focus_mode=Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size",19)
	ATELIER.button(button, active, 15, true)

func _make_slider(key: String, words: String, lo: float, hi: float, step_size: float, y: float) -> void:
	_label(words,Vector2(26,y),Vector2(226,48),21)
	var slider:=HSlider.new()
	slider.name="Touch_"+key
	card.add_child(slider); slider.position=Vector2(258,y); slider.size=Vector2(277,48)
	slider.min_value=lo; slider.max_value=hi; slider.step=step_size
	slider.focus_mode=Control.FOCUS_NONE
	ATELIER.slider(slider)
	var value_label:=_label("",Vector2(540,y),Vector2(75,48),20)
	value_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_color_override("font_color",ATELIER.MINT)
	values[key]=value_label; sliders[key]=slider
	slider.value_changed.connect(func(value: float):
		profile.set(key, value)
		_refresh_value(key)
	)

func _mode() -> void:
	profile.floating=not profile.floating
	refresh()

func _reset() -> void:
	if desktop:profile.look_sensitivity=1.0
	else:profile.reset()
	refresh()

func _refresh_value(key: String) -> void:
	values[key].text="%d%%" % roundi(float(profile.get(key))*100)

func refresh() -> void:
	mode.text="Под пальцем" if profile.floating else "На одном месте"
	hint.text="Коснись нижней левой части экрана: стик появится под пальцем." if profile.floating else "Стик закреплён слева. Палец можно увести за край круга."
	if desktop:hint.text="Для обзора удерживайте кнопку мыши и двигайте мышь."
	for key in sliders:
		sliders[key].set_value_no_signal(profile.get(key))
		_refresh_value(key)

func _hit(p: Vector2) -> String:
	for key in sliders:
		if sliders[key].get_global_rect().grow(4.0).has_point(p):return key
	for entry in [[mode,"mode"],[done_button,"done"],[reset_button,"reset"]]:
		if entry[0].is_visible_in_tree() and entry[0].get_global_rect().has_point(p):return entry[1]
	return ""

func _apply_drag(key: String,p: Vector2) -> void:
	var slider: HSlider = sliders[key]
	var local_p: Vector2 = slider.get_global_transform().affine_inverse()*p
	var t:=clampf(local_p.x/maxf(1.,slider.size.x),0.0,1.0)
	slider.value=lerpf(slider.min_value,slider.max_value,t)

func handle_touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var id:int=e.index
		if e.pressed and not e.canceled:
			var key:=_hit(e.position)
			if not key.is_empty() and not owned.values().has(key):
				owned[id]=key
				if sliders.has(key):_apply_drag(key,e.position)
		elif owned.has(id):
			var key: String=owned[id]; owned.erase(id)
			if not e.canceled and key==_hit(e.position):
				match key:
					"mode":_mode()
					"reset":_reset()
					"done":done.emit()
	elif e is InputEventScreenDrag and owned.has(e.index):
		var key: String=owned[e.index]
		if sliders.has(key):_apply_drag(key,e.position)
		elif key!=_hit(e.position):owned.erase(e.index)
