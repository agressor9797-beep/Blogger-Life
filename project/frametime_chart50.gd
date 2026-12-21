extends Control

var samples := PackedInt32Array()

func set_samples(value: PackedInt32Array) -> void:
	samples = value
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color("151f26"))
	var font := ThemeDB.fallback_font
	const LEFT := 44.0
	const RIGHT := 10.0
	const TOP := 10.0
	const BOTTOM := 14.0
	var w := maxf(1.0, size.x - LEFT - RIGHT)
	var h := maxf(1.0, size.y - TOP - BOTTOM)
	var max_ms := 36.0
	for dur in samples:
		max_ms = maxf(max_ms, float(dur) * .001)
	var cap := minf(250.0, ceilf(max_ms / 10.0) * 10.0)
	for ms in [0.0, 16.67, 33.33, cap]:
		var y := TOP + h * (1.0 - float(ms) / cap)
		draw_line(Vector2(LEFT, y), Vector2(LEFT + w, y), Color("32434b"))
		draw_string(font, Vector2(5, y + 4), "%d" % roundi(ms), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("aac0c6"))
	if samples.size() < 2:
		draw_string(font, Vector2(LEFT + 10, TOP + h * .6), "Ожидаем кадры…", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("aac0c6"))
		return
	var points := PackedVector2Array()
	points.resize(samples.size())
	for i in samples.size():
		points[i] = Vector2(LEFT + float(i) / float(samples.size() - 1) * w, TOP + h * (1.0 - minf(float(samples[i]) * .001 / cap, 1.0)))
	draw_polyline(points, Color("8cf2c8"), 2.0, true)
