extends RefCounted
## Pure UI chrome. No gameplay, save, viewport, or input ownership.
const INK := Color("#211a37")
const DEEP := Color("#211e34")
const PANEL := Color("#2a2446")
const SECOND := Color("#3b3257")
const EDGE := Color("#7563aa")
const SOFT_EDGE := Color("#4b3e6e")
const PAPER := Color("#fff4dd")
const MUTED := Color("#c9b9e8")
const MINT := Color("#8df4dc")
const LAVENDER := Color("#b18cf4")
const CORAL := Color("#ffb49d")
const SCRIM := Color("#171225c5")

static func plaque(fill: Color, rim: Color, radius: int = 18, stroke: int = 1) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = rim
	st.set_border_width_all(stroke)
	st.set_corner_radius_all(radius)
	st.corner_detail = 8
	return st

static func card(fill: Color = PANEL, radius: int = 26) -> StyleBoxFlat:
	var st := plaque(fill, EDGE, radius, 1)
	st.shadow_color = Color("#1712258c")
	st.shadow_size = 12
	st.shadow_offset = Vector2(0, 5)
	return st

static func button(btn: Button, active: bool = false, radius: int = 15, lifted: bool = false) -> void:
	var fill := MINT if active else SECOND
	var rim := MINT if active else EDGE
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var color := fill
		if key == "hover":
			color = fill.lightened(.10)
		elif key == "pressed" or key == "hover_pressed":
			color = fill.darkened(.13)
		elif key == "disabled":
			color = DEEP
		var st := plaque(color, SOFT_EDGE if key == "disabled" else rim, radius)
		st.content_margin_left = 10
		st.content_margin_right = 10
		if lifted and (key == "normal" or key == "hover"):
			st.shadow_color = Color("#17122577")
			st.shadow_size = 3
			st.shadow_offset = Vector2(0, 2)
		btn.add_theme_stylebox_override(key, st)
		var font_key: String = "font_color" if key == "normal" else "font_" + key + "_color"
		btn.add_theme_color_override(font_key, MUTED.darkened(.18) if key == "disabled" else INK if active else PAPER)
	btn.add_theme_color_override("font_focus_color", INK if active else PAPER)
	btn.add_theme_stylebox_override("focus", plaque(Color.TRANSPARENT, LAVENDER if active else MINT, radius, 2))

static func slider(control: HSlider) -> void:
	var rail := plaque(DEEP, EDGE, 5)
	rail.content_margin_top = 4
	rail.content_margin_bottom = 4
	var fill := rail.duplicate() as StyleBoxFlat
	fill.bg_color = MINT
	fill.border_color = MINT
	var hover := fill.duplicate() as StyleBoxFlat
	hover.bg_color = MINT.lightened(.13)
	control.add_theme_stylebox_override("slider", rail)
	control.add_theme_stylebox_override("grabber_area", fill)
	control.add_theme_stylebox_override("grabber_area_highlight", hover)

static func field(control: LineEdit) -> void:
	var normal := plaque(DEEP, EDGE, 14)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	control.add_theme_stylebox_override("normal", normal)
	control.add_theme_stylebox_override("focus", plaque(Color.TRANSPARENT, MINT, 14, 2))
	control.add_theme_color_override("font_color", PAPER)
	control.add_theme_color_override("caret_color", MINT)
	control.add_theme_color_override("selection_color", EDGE)
	control.add_theme_color_override("font_selected_color", PAPER)

static func title_font(font: Font) -> FontVariation:
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = .75
	return bold

static func rule(parent: Control, pos: Vector2, width: float, accent: bool = false) -> void:
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = MINT if accent else SOFT_EDGE
	parent.add_child(line)
	line.position = pos
	line.size = Vector2(width, 2. if accent else 1.)
