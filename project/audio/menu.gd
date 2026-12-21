extends Control
## One modal for world, editor and title. Caller owns simulation pause and resumes
## only on resume_requested. Dialogs opened from here must return here, not to play.
signal resume_requested
signal save_requested
signal title_requested
signal graphics_requested
signal controls_requested
signal portable_reload_requested

const ATELIER := preload("res://ui57_system_theme.gd")
const PortableSavePanel := preload("res://audio/portable_save_panel.gd")
const MINT := ATELIER.MINT
const INK := ATELIER.INK
const PAPER := ATELIER.PAPER
const MUTED := ATELIER.MUTED
const LINE := ATELIER.EDGE
const PANEL := ATELIER.PANEL
const SECOND := ATELIER.SECOND
const PEACH := ATELIER.CORAL
const BOX_SIZE := Vector2(646, 546)
const CHANNELS := [
	["master", "Общая громкость"],
	["music", "Музыка"],
	["ambient", "Окружение"],
	["foley", "Действия и шаги"],
	["ui", "Интерфейс"],
]

var _director: Node
var _life: RefCounted
var _portable: PortableSavePanel
var _panel: Panel
var _body: VBoxContainer
var _home_focus: Control
var _footer: Label
var _context := "world"
var _page := "home"
var _entry := "home"
var _last_focus: WeakRef
var _armed := false
var _touch := Fingers.new()

# Physical touch does not depend on Android mouse emulation or on a pointer
# staying inside the original slider. A release must match its own press.
class Fingers extends RefCounted:
	var active := {}
	func clear() -> void:
		for weak in active.values():
			var n = weak.get_ref()
			if is_instance_valid(n) and n is Button:
				n.modulate = Color.WHITE
		active.clear()
	func slider_at(slider: HSlider, pos: Vector2) -> void:
		var local := slider.get_global_transform().affine_inverse() * pos
		var knob: Texture2D = slider.get_theme_icon("grabber")
		var half := float(knob.get_width()) * 0.5 if knob else 0.0
		var t := clampf((local.x - half) / maxf(1.0, slider.size.x - 2.0 * half), 0.0, 1.0)
		slider.value = lerpf(slider.min_value, slider.max_value, 1.0 - t if slider.is_layout_rtl() else t)
	func route(owner: Control, event: InputEvent) -> void:
		if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
			owner.get_viewport().set_input_as_handled()
			return
		if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
			return
		owner.get_viewport().set_input_as_handled()
		var id: int = event.index
		if event is InputEventScreenTouch and event.pressed and not event.canceled:
			if active.has(id):return
			for c in owner.find_children("*", "Control", true, false):
				if not c.is_visible_in_tree() or not (c is HSlider or c is Button):
					continue
				if c is Button and c.disabled:continue
				if not c.get_global_rect().has_point(event.position):continue
				for weak in active.values():
					if weak.get_ref() == c:return
				active[id] = weakref(c)
				c.grab_focus()
				if c is HSlider:slider_at(c, event.position)
				else:c.modulate = Color(0.82,0.89,0.86)
				return
		elif active.has(id):
			var c: Control = active[id].get_ref() as Control
			if event is InputEventScreenTouch:active.erase(id)
			if not is_instance_valid(c) or not c.is_visible_in_tree():return
			if c is HSlider:
				if event is InputEventScreenDrag or not event.canceled:slider_at(c,event.position)
			elif c is Button:
				var inside := c.get_global_rect().has_point(event.position)
				if event is InputEventScreenDrag:
					c.modulate = Color(0.82,0.89,0.86) if inside else Color.WHITE
				else:
					c.modulate = Color.WHITE
					if inside and not event.canceled and not c.disabled:
						c.pressed.emit()

static func skin(bg: Color, rim: Color, radius: int = 12, stroke: int = 1) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = rim
	st.set_border_width_all(stroke)
	st.set_corner_radius_all(radius)
	st.corner_detail = 6
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	return st

static func label(txt: String, px: int = 18, color: Color = PAPER) -> Label:
	var n := Label.new()
	n.text = txt
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.add_theme_font_size_override("font_size", px)
	n.add_theme_color_override("font_color", color)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return n

static func button(txt: String, primary: bool = false, tall: float = 51.0) -> Button:
	var n := Button.new()
	n.text = txt
	n.custom_minimum_size.y = tall
	n.add_theme_font_size_override("font_size", 21)
	n.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	ATELIER.button(n, primary, 16, true)
	return n

static func safe(rect_size: Vector2, screen_window: Window) -> Rect2:
	var fallback := Rect2(Vector2.ZERO, rect_size)
	if rect_size.x <= 0.0 or rect_size.y <= 0.0 or not OS.has_feature("mobile") or screen_window == null:
		return fallback
	var physical := Vector2(DisplayServer.screen_get_size(screen_window.current_screen))
	var insets := Rect2(DisplayServer.get_display_safe_area())
	if physical.x <= 0 or physical.y <= 0 or not insets.has_area():
		return fallback
	var ratio := rect_size / physical
	var mapped := Rect2(insets.position * ratio, insets.size * ratio)
	mapped = mapped.intersection(fallback)
	return mapped if mapped.has_area() else fallback

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var veil := ColorRect.new()
	veil.color = ATELIER.SCRIM
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = Panel.new()
	_panel.name = "Карточка"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", ATELIER.card())
	add_child(_panel)
	_panel.size = BOX_SIZE
	ATELIER.rule(_panel, Vector2(27,0), 64, true)
	ATELIER.rule(_panel, Vector2(27,BOX_SIZE.y - 39), BOX_SIZE.x - 54)
	_body = VBoxContainer.new()
	_body.name = "Раздел"
	_panel.add_child(_body)
	_body.position = Vector2(28, 17)
	_body.size = BOX_SIZE - Vector2(56, 39)
	_body.add_theme_constant_override("separation", 9)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if not is_instance_valid(_panel):
		return
	var area := safe(size, get_window())
	var k := minf(1.23, minf((area.size.y - 20.0) / BOX_SIZE.y, (area.size.x - 26.0) / BOX_SIZE.x))
	k = maxf(k, 0.01)
	_panel.scale = Vector2.ONE * k
	_panel.position = (area.get_center() - BOX_SIZE * k * 0.5).round()

func _input(event: InputEvent) -> void:
	# Keep native emulated touch here for TextEdit, its context menu and
	# Android's software keyboard; Fingers is for the other settings pages.
	if visible and _armed and _page != "transfer": _touch.route(self, event)

func setup(director: Node, life: RefCounted = null) -> void:
	_director = director
	_life = life

func portable_restart_failed() -> void:
	if is_instance_valid(_portable): _portable.restart_failed()


func present(context: String = "world", page: String = "home") -> void:
	if not is_node_ready():
		call_deferred("present", context, page)
		return
	if not visible:
		var old := get_viewport().gui_get_focus_owner()
		_last_focus = weakref(old) if old else null
	_context = context
	_entry = page if context == "title" else "home"
	visible = true
	_armed = true
	_rebuild(page)
	_layout()

func dismiss() -> void:
	_touch.clear()
	_armed = false
	if is_instance_valid(_portable):
		_body.remove_child(_portable)
		_portable.queue_free()
		_portable = null
	visible = false
	if _last_focus:
		var old: Control = _last_focus.get_ref() as Control
		if is_instance_valid(old) and old.is_visible_in_tree() and old.focus_mode != Control.FOCUS_NONE:
			old.grab_focus()
	_last_focus = null

func back() -> void:
	if not visible or not _armed:
		return
	if _page == _entry or _page == "home":
		_armed = false
		resume_requested.emit()
	elif _page == "transfer":
		if not is_instance_valid(_portable) or not _portable.back(): _rebuild("settings")
	elif _page == "audio":
		_rebuild("settings")
	else:
		_rebuild("home")

func set_status(txt: String) -> void:
	if is_instance_valid(_footer):
		_footer.text = txt

# Restrict D-pad, Tab and Shift-Tab to this modal rather than navigating
# into hidden gameplay controls below its CanvasLayer.
static func contain_focus(owner: Control) -> void:
	var nodes: Array[Control] = []
	for n in owner.find_children("*", "Control", true, false):
		if n.is_visible_in_tree() and n.focus_mode == Control.FOCUS_ALL:
			nodes.append(n as Control)
	for i in nodes.size():
		var current := nodes[i]
		var next := current.get_path_to(nodes[(i + 1) % nodes.size()])
		var prev := current.get_path_to(nodes[posmod(i - 1, nodes.size())])
		current.focus_next = next
		current.focus_previous = prev
		current.focus_neighbor_top = prev
		current.focus_neighbor_bottom = next
		current.focus_neighbor_left = prev
		current.focus_neighbor_right = next

func _primary(target: Control) -> void:
	if is_instance_valid(target) and is_visible_in_tree():
		target.grab_focus()

func _wire(btn: Button, cb: Callable) -> void:
	btn.pressed.connect(func() -> void:
		if visible and _armed:
			cb.call()
	)

func _deferred_transfer_back(origin: WeakRef) -> void:
	if not is_inside_tree() or not visible or not _armed or _page != "transfer": return
	var b := origin.get_ref() as Button
	if not is_instance_valid(b) or not b.is_inside_tree() or not b.is_visible_in_tree() or b.disabled: return
	back()

func _option(caption: String, event: Callable, strong: bool = false) -> Button:
	var b := button(caption, strong)
	_body.add_child(b)
	_wire(b, event)
	return b

func _rebuild(page: String) -> void:
	_touch.clear()
	_page = page
	_home_focus = null
	_footer = null
	_portable = null
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var eyebrow := HBoxContainer.new()
	_body.add_child(eyebrow)
	var brand := label("БЛОГЕР  /  АТЕЛЬЕ", 14, MINT)
	brand.size_flags_horizontal = SIZE_EXPAND_FILL
	eyebrow.add_child(brand)
	var mode := "ТИТУЛЬНЫЙ ЭКРАН" if _context == "title" else "РЕДАКТОР" if _context == "editor" else "КВАРТИРА"
	eyebrow.add_child(label(mode, 14, MUTED))
	var heading := HBoxContainer.new()
	_body.add_child(heading)
	var h := label("Меню", 38)
	h.add_theme_font_override("font", ATELIER.title_font(h.get_theme_font("font")))
	if page == "settings": h.text = "Настройки"
	elif page == "audio": h.text = "Звук"
	elif page == "transfer":
		h.text = "Перенос сохранения"
		h.add_theme_font_size_override("font_size", 33)
	h.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.add_child(h)
	var back_btn := button("Закрыть" if page == _entry and _context == "title" else "Назад", false, 44)
	back_btn.add_theme_font_size_override("font_size", 16)
	if page == "transfer":
		var origin: WeakRef = weakref(back_btn)
		back_btn.pressed.connect(func(): _deferred_transfer_back.call_deferred(origin))
	else:
		_wire(back_btn, back)
	heading.add_child(back_btn)
	back_btn.visible = page != "home"
	if not back_btn.visible:
		var quiet := label("Ⅱ   ПАУЗА", 15, PEACH)
		quiet.custom_minimum_size.x = 90
		quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		heading.add_child(quiet)
	var line := ColorRect.new()
	line.color = ATELIER.SOFT_EDGE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(line)
	match page:
		"settings":
			_body.add_child(label("Параметры игры", 17, MUTED))
			_home_focus = _option("Звук", func(): _rebuild("audio"), true)
			_option("Графика", func(): graphics_requested.emit())
			if _context == "world":
				_option("Управление", func(): controls_requested.emit())
			var transfer := _option("Перенос сохранения", func(): _rebuild("transfer"))
			transfer.name = "PortableTransferOption"
		"transfer":
			_portable = PortableSavePanel.new()
			_body.add_child(_portable)
			_portable.focus_requested.connect(func(target: Control):
				contain_focus(_body)
				call_deferred("_primary", target)
			)
			_portable.imported.connect(func():
				_armed = false
				back_btn.disabled = true
				portable_reload_requested.emit()
			)
			_portable.setup(_life)
			_home_focus = _portable.first_focus()
		"audio":
			for channel in CHANNELS:
				_slider(String(channel[0]), String(channel[1]))
		_:
			_home_focus = _option("Продолжить", back, true)
			_option("Настройки", func(): _rebuild("settings"))
			if _context == "world":
				_option("Сохранить", func(): save_requested.emit())
			_option("На главный экран", func(): title_requested.emit())
	var filler := Control.new()
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filler.size_flags_vertical = SIZE_EXPAND_FILL
	_body.add_child(filler)
	_footer = label("Громкость сохраняется автоматически." if _page == "audio" else "Игра на паузе." if _context != "title" else "Настройки можно изменить и во время игры.", 15, MUTED)
	_footer.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_body.add_child(_footer)
	_footer.visible = page != "transfer"
	contain_focus(_body)
	call_deferred("_primary", _home_focus if is_instance_valid(_home_focus) else back_btn)

func _slider(key: String, caption: String) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	_body.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var title := label(caption, 18)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(title)
	var number := label("", 17, MINT)
	row.add_child(number)
	var slider := HSlider.new()
	slider.name = key
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.custom_minimum_size = Vector2(0, 29)
	slider.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	slider.tooltip_text = caption
	ATELIER.slider(slider)
	slider.value = roundf(100.0 * float(_director.call("get_level", key))) if is_instance_valid(_director) and _director.has_method("get_level") else 100.0
	number.text = "%d %%" % int(slider.value)
	box.add_child(slider)
	if _home_focus == null: _home_focus = slider
	slider.value_changed.connect(func(value: float) -> void:
		number.text = "%d %%" % int(value)
		if is_instance_valid(_director) and _director.has_method("set_level"):
			_director.call("set_level", key, value * 0.01)
	)
