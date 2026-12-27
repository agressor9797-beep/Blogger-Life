extends Control
## Solid, readable overlay. Ordinary Godot buttons are usable by both touch and mouse.
const ATELIER := preload("res://ui57_system_theme.gd")
const GRID := [
	["fps","Частота кадров",["30 к/с","60 к/с","90 к/с","120 к/с","144 к/с"]],
	["scale","Фиксированное 3D",["50%","55%","60%","65%","70%","80%","85%","95%","100%","110%"]],
	["adaptive_30","Адаптивное 3D в квартире",["Выкл.","Авто 50–65% · 30 к/с"]],
	["shadows","Тени",["Выкл.","Обычные","Дальние","Расширенные"]],
	["textures","Детали текстур",["Мягкие","Стандарт","Чёткие"]],
	["lighting","Освещение",["Два источника","Мягкое","Полное"]],
	["aa","Сглаживание",["Выкл.","MSAA 2×","MSAA 4×"]],
	["detail","Дальность деталей",["Ближняя","Средняя","Дальняя","Максимум"]],
	["indirect","Непрямое освещение",["Выкл.","Контактные тени","Тени и отражённый свет"]],
	["bloom","Свечение бликов",["Выкл.","Вкл."]],
	["diagnostics_enabled","Диагностика",["Выкл. полностью","Доступна в квартире"]],
]
var graphics
var card := Panel.new()
var dim := ColorRect.new()
var preset_buttons: Array[Button] = []
var value_buttons := {}
var summary: Label
var status_line: Label
var auto_button: Button
var close_button: Button

func _show_option(_key:String)->bool:
	return true # Diagnostics are opt-in, including a real career session.

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	dim.color=ATELIER.SCRIM
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.size=Vector2(706,696)
	card.add_theme_stylebox_override("panel",ATELIER.card())
	ATELIER.rule(card,Vector2(29,0),62,true)
	var heading := _label("Графика   ·   "+("Forward+" if graphics.forward else "OpenGL"),29,22,500,40,29,ATELIER.PAPER)
	heading.add_theme_font_override("font",ATELIER.title_font(heading.get_theme_font("font")))
	close_button=_button("Готово",553,20,124,47,19)
	close_button.name="GraphicsDone"
	_skin(close_button,true)
	close_button.pressed.connect(graphics.close)
	for i in 4:
		var b := _button(graphics.NAMES[i],29+164*i,80,155,48,20)
		b.name="GraphicsPreset"+str(i)
		b.pressed.connect(_preset.bind(i))
		preset_buttons.append(b)
	summary=_label("",29,139,648,43,17,ATELIER.MUTED)
	ATELIER.rule(card,Vector2(29,190),648)
	for i in GRID.size():
		var entry: Array = GRID[i]
		if not _show_option(entry[0]):continue
		var y: float = 186+38*i
		ATELIER.rule(card,Vector2(29,y+38),332)
		_label(entry[1],31,y,341,41,20,ATELIER.PAPER)
		var p := _button("",377,y+2,300,35,18)
		p.name="GraphicsOption_"+entry[0]
		p.pressed.connect(_cycle.bind(entry[0]))
		value_buttons[entry[0]]=p
	status_line=_label("",29,606,648,28,17,ATELIER.MINT)
	auto_button=_button("Автоподбор",29,642,211,43,19)
	auto_button.name="GraphicsAutoTune"
	auto_button.pressed.connect(_auto)
	_label("Замер в квартире, до 20 секунд.",260,642,417,43,17,ATELIER.MUTED)
	resized.connect(_layout)
	graphics.changed.connect(refresh)
	graphics.calibration_status.connect(func(msg: String):status_line.text=msg)
	_layout()
	refresh()

func _layout() -> void:
	var scale_fit := minf(1.,minf((size.x-36.)/706.,(size.y-24.)/696.))
	card.scale=Vector2.ONE*scale_fit
	card.position=(size-card.size*scale_fit)*.5

func _preset(i: int) -> void:
	if not graphics.calibrating:
		status_line.text=""
		graphics.select_preset(i)

func _cycle(key: String) -> void:
	if graphics.calibrating:return
	var choices: Array = graphics.OPTIONS[key]
	var next := wrapi(choices.find(graphics.values[key])+1,0,choices.size())
	status_line.text=""
	graphics.set_option(key,choices[next])

func _auto() -> void:
	if graphics.calibrating:graphics.cancel_calibration()
	else:graphics.calibrate()

func refresh() -> void:
	for i in preset_buttons.size():
		var b := preset_buttons[i]
		b.disabled=graphics.calibrating
		_skin(b,i==graphics.profile_index)
	for entry in GRID:
		var key: String = entry[0]
		if not value_buttons.has(key):continue
		var index: int = graphics.OPTIONS[key].find(graphics.values[key])
		var b: Button = value_buttons[key]
		b.text=str(entry[2][maxi(0,index)])+"    ›"
		if key=="adaptive_30" and bool(graphics.values.adaptive_30) and graphics.has_ultra_quality():
			b.text="Авто 50–100% · 30 к/с    ›"
		if key=="adaptive_30" and bool(graphics.values.adaptive_30) and int(graphics.values.fps)!=30:
			b.text="Требуется лимит 30 к/с    ›"
		if key=="scale" and bool(graphics.values.adaptive_30) and int(graphics.values.fps)==30:
			b.text=str(entry[2][maxi(0,index)])+" (вне авто)    ›"
		b.disabled=graphics.calibrating
		if not graphics.forward and key in ["indirect","bloom"]:
			b.disabled=true
			b.text="Требуется Forward+"
	var active := "Свои настройки" if graphics.profile_index==-1 else "Профиль: "+str(graphics.NAMES[graphics.profile_index])
	if graphics.profile_index==3:
		active="Ультра · 100% 3D"
	var adaptive_status:String=graphics.adaptive_status_text()
	summary.text=active+"  ·  "+(adaptive_status if not adaptive_status.is_empty() else ("Без автоснижения разрешения." if graphics.profile_index==3 else "Нажми значение, чтобы изменить."))
	if graphics.storage_error:
		status_line.text="Не удалось сохранить графические настройки."
	auto_button.text="Отменить замер" if graphics.calibrating else "Автоподбор"
	_skin(auto_button,true)

func _label(word: String,x: float,y: float,w: float,h: float,font: int,dye: Color) -> Label:
	var label := Label.new()
	label.text=word
	card.add_child(label)
	label.position=Vector2(x,y)
	label.size=Vector2(w,h)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font)
	label.add_theme_color_override("font_color",dye)
	return label

func _button(word: String,x: float,y: float,w: float,h: float,font: int) -> Button:
	var btn := Button.new()
	btn.text=word
	card.add_child(btn)
	btn.position=Vector2(x,y)
	btn.size=Vector2(w,h)
	btn.focus_mode=Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size",font)
	_skin(btn,false)
	return btn

func _skin(btn: Button,active: bool) -> void:
	ATELIER.button(btn,active,14)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		graphics.close()
