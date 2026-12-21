extends Control
## Illustrated record sleeve drawn once on show/resize. No process callback,
## video, texture dependencies or live 3D rendering needed for the title.
signal play_requested
signal settings_requested

const UI := preload("res://audio/menu.gd")
const BOARD := Vector2(1180.0, 620.0)
var _art: Control
var _button: Button
var _settings: Button
var _profile: Label
var _entered := false
var _touch := UI.Fingers.new()

class Sleeve extends Control:
	const CREAM := Color("#ead2a4")
	const TEAL := Color("#184047")
	const MINT := Color("#91e7cd")
	func _line(a: Vector2, b: Vector2, c: Color, w: float = 1.0) -> void:
		draw_line(a, b, c, w, true)
	func _draw() -> void:
		var s := Vector2(1180,620)
		# Offset album sleeve, with field tint and border printed into the cover.
		draw_rect(Rect2(716,82,404,438), Color("#0c2026"))
		draw_rect(Rect2(707,72,404,438), Color("#427469"))
		draw_rect(Rect2(717,82,384,418), Color("#356359"))
		draw_rect(Rect2(725,90,368,402), Color("#628176"), false, 1)
		var cen := Vector2(907,269)
		draw_circle(cen + Vector2(5,8),172,Color("#265249"),true,-1,true)
		draw_circle(cen,172,Color("#152e32"),true,-1,true)
		draw_arc(cen,170,0,TAU,208,Color("#809c8b"),1.4,true)
		for j in range(13):
			var r := 79.0 + j * 7.0
			draw_arc(cen,r,0,TAU,210,Color("#2b4648"),1,true)
			draw_arc(cen,r,-2.36,-1.30 + 0.02*j,64,Color("#50716c"),1,true)
			draw_arc(cen,r,0.65,1.53 + 0.016*j,64,Color("#385c5b"),1,true)
		draw_circle(cen,70,Color("#e2af86"),true,-1,true)
		# Small, original 3-colour silhouette of apartment rooftops over a sunset.
		draw_circle(cen + Vector2(16,-23),20,Color("#f9d795"),true,-1,true)
		var skyline := PackedVector2Array([
			cen+Vector2(-58,12),cen+Vector2(-54,-3),cen+Vector2(-42,-3),cen+Vector2(-42,6),
			cen+Vector2(-33,6),cen+Vector2(-33,-23),cen+Vector2(-19,-23),cen+Vector2(-19,1),
			cen+Vector2(-13,1),cen+Vector2(-13,-12),cen+Vector2(2,-12),cen+Vector2(2,7),
			cen+Vector2(12,7),cen+Vector2(12,-4),cen+Vector2(29,-4),cen+Vector2(29,9),
			cen+Vector2(36,9),cen+Vector2(36,-14),cen+Vector2(49,-14),cen+Vector2(49,4),
			cen+Vector2(57,4),cen+Vector2(60,12),cen+Vector2(53,24),cen+Vector2(-51,24)])
		draw_colored_polygon(skyline, Color("#6e7c71"))
		for i in range(3):
			var ext := 43.0-i*7.0
			_line(cen+Vector2(-ext,32+i*6),cen+Vector2(ext,32+i*6),Color("#997b66"),1.6)
		draw_circle(cen,4,Color("#1c393b"),true,-1,true)
		for i in range(24):
			var a := PI*(-1.0 + i/23.0)
			var dir := Vector2.from_angle(a)
			_line(cen+dir*180,cen+dir*(187 if i%4==0 else 183), Color("#90a79a"),1)
		for i in range(35):
			var h := 4.0 + absf(sin(i*0.49)*cos(i*0.18))*22.0
			_line(Vector2(752+i*4.2,470-h/2),Vector2(752+i*4.2,470+h/2),CREAM,1.4)
		# Fine stationery rules at top and bottom; corner shape works without an icon font.
		_line(Vector2(40,56),Vector2(s.x-40,56),Color("#375357"))
		_line(Vector2(40,s.y-56),Vector2(s.x-40,s.y-56),Color("#375357"))
		draw_circle(Vector2(59,34),7, MINT,true,-1,true)
		draw_circle(Vector2(59,34),2.5,TEAL,true,-1,true)
		_line(Vector2(42,126),Vector2(42,185), Color("#efa77f"),3)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var bg := ColorRect.new()
	bg.color = Color("#132b30")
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
	_make_label("Blogger Life",Vector2(55,146),Vector2(646,100),79,UI.PAPER)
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
