extends Control
## Solid, readable overlay. Ordinary Godot buttons are usable by both touch and mouse.
const GRID := [
	["fps","Частота кадров",["30 к/с","60 к/с"]],
	["scale","Фиксированное 3D",["50%","55%","60%","65%","70%","80%","85%","95%","100%","110%"]],
	["adaptive_30","Адаптивное 3D в квартире",["Выкл.","Авто 50–65% · 30 к/с"]],
	["shadows","Тени",["Выкл.","Обычные","Дальние","Расширенные"]],
	["textures","Детали текстур",["Мягкие","Стандарт","Чёткие"]],
	["lighting","Освещение",["Два источника","Мягкое","Полное"]],
	["aa","Сглаживание",["Выкл.","MSAA 2×","MSAA 4×"]],
	["detail","Дальность деталей",["Ближняя","Средняя","Дальняя","Максимум"]],
	["diagnostics_enabled","Диагностика Android",["Выкл. полностью","Доступна в квартире"]],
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

func _show_option(key:String)->bool:
	return key!="diagnostics_enabled" or not is_instance_valid(graphics.stage.get("career_game"))

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	dim.color=Color("091518ba")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.size=Vector2(706,626)
	card.add_theme_stylebox_override("panel",_box(Color("172a2ffb"),Color("548779"),22,1))
	_label("Графика",29,22,400,40,29,Color("f2fbf6"))
	close_button=_button("Готово",553,20,124,47,19)
	close_button.name="GraphicsDone"
	close_button.pressed.connect(graphics.close)
	for i in 4:
		var b := _button(graphics.NAMES[i],29+164*i,80,155,48,20)
		b.name="GraphicsPreset"+str(i)
		b.pressed.connect(_preset.bind(i))
		preset_buttons.append(b)
	summary=_label("",29,139,648,43,17,Color("c0d8ce"))
	var line:=ColorRect.new();line.color=Color("52766caa");card.add_child(line);line.position=Vector2(29,190);line.size=Vector2(648,1)
	for i in GRID.size():
		var entry: Array = GRID[i]
		if not _show_option(entry[0]):continue
		var y: float = 192+39*i
		_label(entry[1],31,y,341,41,20,Color("ecf2ed"))
		var p := _button("",377,y+2,300,37,18)
		p.name="GraphicsOption_"+entry[0]
		p.pressed.connect(_cycle.bind(entry[0]))
		value_buttons[entry[0]]=p
	status_line=_label("",29,544,648,28,17,Color("c9e6d9"))
	auto_button=_button("Автоподбор",29,574,211,43,19)
	auto_button.name="GraphicsAutoTune"
	auto_button.pressed.connect(_auto)
	_label("Замер в квартире, до 20 секунд.",260,574,417,43,17,Color("a8c8bc"))
	resized.connect(_layout)
	graphics.changed.connect(refresh)
	graphics.calibration_status.connect(func(msg: String):status_line.text=msg)
	_layout()
	refresh()

func _layout() -> void:
	var scale_fit := minf(1.,minf((size.x-36.)/706.,(size.y-24.)/626.))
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
		if key=="adaptive_30" and bool(graphics.values.adaptive_30) and int(graphics.values.fps)!=30:
			b.text="Неактивно при 60 к/с    ›"
		if key=="scale" and bool(graphics.values.adaptive_30) and int(graphics.values.fps)==30:
			b.text=str(entry[2][maxi(0,index)])+" (вне авто)    ›"
		b.disabled=graphics.calibrating
	var active := "Свои настройки" if graphics.profile_index==-1 else "Профиль: "+str(graphics.NAMES[graphics.profile_index])
	var adaptive_status:String=graphics.adaptive_status_text()
	summary.text=active+"  ·  "+(adaptive_status if not adaptive_status.is_empty() else "Нажми значение, чтобы изменить.")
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
	var ink := Color("102b23") if active else Color("eefaf4")
	for part in ["normal","hover","pressed"]:
		var panel_color := Color("8cddbf") if active else Color("25413f")
		if part=="hover":panel_color=panel_color.lightened(.11)
		if part=="pressed":panel_color=panel_color.darkened(.16)
		btn.add_theme_stylebox_override(part,_box(panel_color,Color("72ab99"),12,1))
		btn.add_theme_color_override("font_"+part+"_color",ink)
	btn.add_theme_color_override("font_color",ink)
	btn.add_theme_stylebox_override("disabled",_box(Color("273737"),Color("62817b"),12,1))
	btn.add_theme_color_override("font_disabled_color",Color("9fb5ac"))

func _box(fill: Color,border: Color,r: int,w: int) -> StyleBoxFlat:
	var st:=StyleBoxFlat.new()
	st.bg_color=fill
	st.border_color=border
	st.set_border_width_all(w)
	st.set_corner_radius_all(r)
	return st

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		graphics.close()
