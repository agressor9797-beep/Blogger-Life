extends Control
## Illustrated record sleeve drawn once on show/resize. No process callback,
## video, texture dependencies or live 3D rendering needed for the title.
signal play_requested
signal settings_requested

const UI := preload("res://audio/menu.gd")
const ATELIER := preload("res://ui57_system_theme.gd")
const BOARD := Vector2(1180.0, 620.0)
var _art: Control
var _button: Button
var _settings: Button
var _profile: Label
var _entered := false
var _touch := UI.Fingers.new()

class Sleeve extends Control:
	const CHROME := preload("res://ui57_system_theme.gd")

	func _line(a: Vector2, b: Vector2, c: Color, w: float = 1.) -> void:
		draw_line(a, b, c, w, true)

	func _lozenge(p: Vector2, wide: float, tall: float, dye: Color) -> void:
		var diamond := PackedVector2Array([p+Vector2(-wide,0),p+Vector2(0,-tall),p+Vector2(wide,0),p+Vector2(0,tall)])
		draw_colored_polygon(diamond,dye)

	func _draw() -> void:
		# A camera aperture on a numbered contact sheet. All geometry is
		# static and redrawn by CanvasItem, with no simulation or shaders.
		draw_style_box(CHROME.card(CHROME.DEEP, 30), Rect2(694,74,443,454))
		draw_style_box(CHROME.plaque(CHROME.PANEL, CHROME.SOFT_EDGE, 19), Rect2(711,91,409,420))
		var center := Vector2(913,290)
		draw_circle(center+Vector2(0,5), 157, CHROME.INK, true, -1.0, true)
		draw_circle(center, 153, CHROME.SECOND, true, -1.0, true)
		draw_arc(center,152,0,TAU,104,CHROME.EDGE,2,true)
		draw_arc(center,137,0,TAU,96,CHROME.SOFT_EDGE,1,true)
		draw_arc(center,130,-2.69,-.39,68,CHROME.LAVENDER,2,true)
		draw_arc(center,130,.73,1.98,56,CHROME.MINT,2,true)
		draw_circle(center, 111, CHROME.DEEP, true, -1.0, true)
		for blade in 6:
			var a := PI/3. * blade
			var points := PackedVector2Array()
			points.append(center+Vector2.from_angle(a)*109.)
			points.append(center+Vector2.from_angle(a+.99)*109.)
			points.append(center+Vector2.from_angle(a+1.52)*62.)
			points.append(center+Vector2.from_angle(a+.47)*77.)
			draw_colored_polygon(points, Color("#625487") if blade%2 == 0 else Color("#514373"))
			_line(points[0],points[3],CHROME.EDGE,1)
		draw_circle(center,58,CHROME.DEEP,true,-1.0,true)
		draw_arc(center,52,0,TAU,64,CHROME.LAVENDER,1,true)
		# A quiet city window inside the lens, in the same three inks.
		draw_circle(center+Vector2(12,-10),20,CHROME.CORAL,true,-1.0,true)
		var skyline := PackedVector2Array()
		for q in [Vector2(-45,16),Vector2(-33,4),Vector2(-33,-9),Vector2(-22,-9),Vector2(-22,8),Vector2(-13,8),Vector2(-13,-3),Vector2(-1,-3),Vector2(-1,15),Vector2(10,15),Vector2(10,4),Vector2(22,4),Vector2(22,-6),Vector2(32,-6),Vector2(32,12),Vector2(44,17),Vector2(29,30),Vector2(-29,30)]:
			skyline.append(center+q)
		draw_colored_polygon(skyline,CHROME.EDGE)
		for i in 12:
			var a := TAU*float(i)/12.
			var d := Vector2.from_angle(a)
			_line(center+d*141.,center+d*146.,CHROME.LAVENDER if i%3==0 else CHROME.EDGE)
		draw_circle(Vector2(747,122),5,CHROME.MINT,true,-1.,true)
		draw_arc(Vector2(747,122),10,0,TAU,24,CHROME.EDGE,1,true)
		for i in 23:
			var h := 3. + absf(cos(i*.53)*sin(i*.28))*20.
			_line(Vector2(740+i*4.,483-h/2.),Vector2(740+i*4.,483+h/2.),CHROME.LAVENDER,1.5)
		_lozenge(Vector2(1072,129),7,13,CHROME.MINT)
		_lozenge(Vector2(1088,148),4,7,CHROME.LAVENDER)
		for y in [56., 565.]:
			_line(Vector2(40,y),Vector2(1138,y),CHROME.SOFT_EDGE)
		_lozenge(Vector2(62,34),7,10,CHROME.MINT)
		_line(Vector2(42,121),Vector2(42,184),CHROME.CORAL,3)

# The opaque sleeve covers the viewport. Only restore a flag we changed.
var _covered_viewport: Viewport

func _sync_cover() -> void:
	if is_visible_in_tree():
		var vp := get_viewport()
		if not vp.disable_3d:
			_covered_viewport = vp
			vp.disable_3d = true
	else:
		_restore_viewport()

func _restore_viewport() -> void:
	if is_instance_valid(_covered_viewport):
		_covered_viewport.disable_3d = false
	_covered_viewport = null

func _exit_tree() -> void:
	_restore_viewport()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	visibility_changed.connect(_sync_cover)
	var bg := ColorRect.new()
	bg.color = ATELIER.DEEP
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art = Sleeve.new()
	_art.name = "Обложка"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_art.size = BOARD
	_make_label("ДНЕВНИК АВТОРА", Vector2(78,17),Vector2(350,32),15, UI.MINT)
	_make_label("ЗВУКОВАЯ КОЛЛЕКЦИЯ   /   01",Vector2(774,17),Vector2(363,32),15,UI.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_make_label("СИМУЛЯТОР ЖИЗНИ",Vector2(62,115),Vector2(500,34),18,UI.PEACH)
	var wordmark := _make_label("Blogger Life",Vector2(55,146),Vector2(646,100),79,UI.PAPER)
	wordmark.add_theme_font_override("font", ATELIER.title_font(wordmark.get_theme_font("font")))
	_make_label("АТЕЛЬЕ",Vector2(62,243),Vector2(610,44),33,UI.MINT)
	_profile = _make_label("",Vector2(62,310),Vector2(583,54),21,UI.MUTED)
	_profile.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_button = UI.button("Начать игру",true,64)
	_art.add_child(_button)
	_button.position = Vector2(62,394)
	_button.size = Vector2(285,66)
	_button.add_theme_font_size_override("font_size",25)
	_button.pressed.connect(func() -> void:
		if visible and not _entered:
			_entered = true
			play_requested.emit()
	)
	_settings = UI.button("Настройки",false,64)
	_art.add_child(_settings)
	_settings.position = Vector2(361,394)
	_settings.size = Vector2(205,66)
	_settings.pressed.connect(func() -> void:
		if visible and not _entered:
			settings_requested.emit()
	)
	_make_label("Сторона А",Vector2(907,451),Vector2(158,36),17,Color("#e9dcb6"),HORIZONTAL_ALIGNMENT_RIGHT)
	_make_label("ЗАПИСЬ  01",Vector2(42,570),Vector2(310,36),15,UI.MUTED)
	_make_label("Домашняя студия",Vector2(818,570),Vector2(317,36),16,UI.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	resized.connect(_layout)
	_layout()

func _input(event: InputEvent) -> void:
	if visible and not _entered:_touch.route(self, event)

func _make_label(txt: String, xy: Vector2, wh: Vector2, px: int, tint: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var n: Label = UI.label(txt,px,tint)
	_art.add_child(n)
	n.position = xy
	n.size = wh
	n.horizontal_alignment = align
	return n

func _layout() -> void:
	if not is_instance_valid(_art): return
	var area: Rect2 = UI.safe(size,get_window())
	var k := maxf(0.01,minf(area.size.x/BOARD.x,area.size.y/BOARD.y))
	_art.scale = Vector2.ONE * k
	_art.position = (area.get_center()-BOARD*k*0.5).round()

func present(has_save: bool, player_name: String = "") -> void:
	if not is_node_ready():
		call_deferred("present",has_save,player_name)
		return
	_touch.clear()
	_entered = false
	_button.text = "Продолжить" if has_save else "Начать игру"
	var clean := player_name.strip_edges().replace("\n"," ").replace("\r"," ")
	_profile.text = ("С возвращением, %s." % clean if not clean.is_empty() else "Квартира ждёт твоего возвращения.") if has_save else "Создай свой образ и обустройся в квартире."
	visible = true
	UI.contain_focus(_art)
	_layout()
	_button.grab_focus()

func dismiss() -> void:
	_touch.clear()
	visible = false
