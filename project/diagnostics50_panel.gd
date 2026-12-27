extends Control
const CHART := preload("res://frametime_chart50.gd")
const MODES := preload("res://diagnostic_modes50.gd")
var runner
var selected_mode := 0
var selected_scale := -1
var uncapped := false
var live_view := false
var menu: Panel
var compact: Panel
var overlay: Panel
var dim: ColorRect
var chart
var live_chart
var main_metrics: Label
var render_metrics: Label
var device_metrics_label: Label
var status_text: Label
var state_text: Label
var summary_text: Label
var details_text: Label
var live_text: Label
var mode_button: Button
var scale_button: Button
var cap_button: Button
var suite_button: Button
var room_lighting_button: Button
var lighting_comparison_button: Button
var pss_comparison_button: Button
var light87_comparison_button: Button
var save_button: Button
var share_button: Button
var copy_button: Button

func _ready() -> void:
	name="Diagnostics50Panel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	dim=ColorRect.new();add_child(dim);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color("07131692");dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu=_pane(Vector2(830,697))
	_label(menu,"Диагностика · "+runner.BUILD_REVISION,26,16,318,43,21)
	pss_comparison_button=_button(menu,"Рывки · 1 мин","DiagnosticsPssAB",340,17,150,44,false)
	pss_comparison_button.pressed.connect(func():runner.benchmark_pss(uncapped))
	light87_comparison_button=_button(menu,"Свет 86/87","DiagnosticsLight87AB",500,17,161,44,true)
	light87_comparison_button.pressed.connect(runner.benchmark_light87)
	var close := _button(menu,"Закрыть","DiagnosticsClose",672,17,133,44,false)
	close.pressed.connect(runner.close)
	main_metrics = _label(menu,"",27,61,770,30,19)
	render_metrics = _label(menu,"",27,91,770,29,16,Color("bfd8d5"))
	device_metrics_label = _label(menu,"",27,119,770,29,15,Color("bfd8d5"))
	_label(menu,"Интервалы между отрисовками, мс · не замер дисплея",27,150,700,25,15,Color("aac6c1"))
	chart=CHART.new();menu.add_child(chart);chart.position=Vector2(27,178);chart.size=Vector2(776,105);chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mode_button=_button(menu,"","DiagnosticsScenario",27,294,370,43,false)
	mode_button.pressed.connect(func(): selected_mode=(selected_mode+1)%MODES.NAMES.size(); refresh())
	scale_button=_button(menu,"","DiagnosticsScale",408,294,160,43,false)
	scale_button.pressed.connect(func(): selected_scale=wrapi(selected_scale+1,-1,runner.SCALES.size()); refresh())
	cap_button=_button(menu,"","DiagnosticsCap",579,294,224,43,false)
	cap_button.pressed.connect(func():uncapped=not uncapped; refresh())
	details_text=_label(menu,"",27,339,776,52,15,Color("b8d2cf"),true)
	var baseline := _button(menu,"Тест 60 с","DiagnosticsStart",27,399,216,49,true)
	baseline.pressed.connect(func():runner.benchmark_selected(selected_mode,-1.0 if selected_scale<0 else runner.SCALES[selected_scale],uncapped))
	suite_button = _button(menu,"Все режимы и масштабы","DiagnosticsSuite",254,399,338,49,false)
	suite_button.pressed.connect(func():runner.benchmark_suite(uncapped,_native_suite()))
	var live := _button(menu,"Поверх игры","DiagnosticsLive",603,399,200,49,false)
	live.pressed.connect(runner.show_live)
	room_lighting_button=_button(menu,"","DiagnosticsLightingPath",27,454,338,43,false)
	room_lighting_button.pressed.connect(runner.toggle_room_lighting)
	lighting_comparison_button=_button(menu,"Сравнить свет №50 и №51 · 1 мин","DiagnosticsLightingAB",376,454,427,43,true)
	lighting_comparison_button.pressed.connect(func():runner.benchmark_room_lighting(uncapped))
	var overhead := _button(menu,"60/55/50% · панели","DiagnosticsScaleOverhead",27,505,294,43,true)
	overhead.pressed.connect(func():runner.benchmark_scale_overhead(uncapped))
	var fixed := _button(menu,"50% · 60 с","DiagnosticsFixed63",330,505,119,43,false)
	fixed.pressed.connect(func():runner.benchmark_governor(false))
	var native := _button(menu,"100% · 60 с","DiagnosticsNative86",458,505,149,43,true)
	native.pressed.connect(runner.benchmark_native)
	var adapt := _button(menu,"Авто 3D · 60 с","DiagnosticsAdaptive63",616,505,187,43,false)
	adapt.pressed.connect(func():runner.benchmark_governor(true))
	summary_text=_label(menu,"",27,555,776,30,16)
	status_text=_label(menu,"",27,584,776,35,15,Color("b8e4d8"),true)
	save_button=_button(menu,"Сохранить JSON","DiagnosticsExport",27,629,253,45,false)
	save_button.pressed.connect(runner.export_latest)
	share_button=_button(menu,"Поделиться файлом","DiagnosticsShare",290,629,254,45,false)
	share_button.pressed.connect(runner.share_latest)
	copy_button=_button(menu,"Скопировать JSON","DiagnosticsCopy",553,629,250,45,false)
	copy_button.pressed.connect(runner.copy_latest)
	compact=_pane(Vector2(873,74))
	state_text=_label(compact,"",18,6,638,59,20,Color("e9faf3"),true)
	var stop := _button(compact,"Остановить","DiagnosticsCancel",677,12,180,49,false)
	stop.pressed.connect(func():runner.cancel())
	overlay=_pane(Vector2(407,185))
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	live_text=_label(overlay,"",13,7,386,98,15,Color("e9faf3"),true)
	live_chart=CHART.new();overlay.add_child(live_chart);live_chart.position=Vector2(12,107);live_chart.size=Vector2(383,67);live_chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	_layout();hide()

func _layout() -> void:
	if not is_instance_valid(menu):return
	var room := runner.roam.hud.gutter() as Vector2
	var factor := minf(1.0, minf((size.x - 42.0 - 2*room.x) / menu.size.x,(size.y - 20.0 - 2*room.y) / menu.size.y))
	menu.scale=Vector2.ONE*factor; menu.position=(size-menu.size*factor)*.5
	var f := minf(1.0,(size.x - 42.0 - 2*room.x)/compact.size.x)
	compact.scale=Vector2.ONE*f;compact.position=Vector2((size.x-compact.size.x*f)*.5, 14.0+room.y)
	overlay.position=Vector2(16.0+room.x,96.0+room.y)

func open_menu() -> void:
	live_view=false
	mouse_filter=Control.MOUSE_FILTER_STOP
	dim.show();menu.show();compact.hide();overlay.hide();show()
	runner.load_most_recent_report()
	refresh()

func open_running() -> void:
	live_view=false
	mouse_filter=Control.MOUSE_FILTER_STOP
	dim.hide();menu.hide();compact.show();overlay.hide();show()
	refresh()

func open_live() -> void:
	live_view=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	dim.hide();menu.hide();compact.hide();overlay.show();show()
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if (not visible and not runner.active()) or live_view or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if runner.active():runner.cancel()
		else:runner.close()

func refresh() -> void:
	if not visible or not is_instance_valid(menu): return
	if compact.visible:
		var f: String = _n(runner.current_fps)
		state_text.text=runner.elapsed_label()+(" · "+f+" к/с" if f!="н/д" else "")
		return
	var render: Dictionary = runner.latest
	var stat: Dictionary = runner.live_summary
	var enough: bool = bool(stat.get("one_percent_low_reliable", false))
	var fps := "Сейчас %s к/с   ·   Сред. %s к/с   ·   1%% low %s%s" % [_n(runner.current_fps), _n(stat.get("average_fps")), _n(stat.get("one_percent_low_fps")), "*" if not enough and stat.get("sample_count",0)>0 else ""]
	var pss: Variant = render.get("ram_pss_kib")
	var memory := "н/д" if pss == null else "%.1f МиБ" % (float(pss) / 1024.0)
	var cpu := _ms(render.get("cpu_render_ms"))
	var gpu := _ms(render.get("gpu_render_ms"))
	var calls: String = _i(render.get("visible_draw_calls"))
	var primitives := _i(render.get("visible_primitives"))
	if live_view:
		live_text.text="%s\nРендер: CPU %s / GPU %s · PSS (снимок) %s\n3D: %s вызовов / %s примитивов" % [fps,cpu,gpu,memory,calls,primitives]
		live_chart.set_samples(runner.recent)
		return
	main_metrics.text=fps
	render_metrics.text="Рендер: CPU %s · GPU %s   │   PSS (снимок): %s   │   3D: %s выз. · %s прим." % [cpu,gpu,memory,calls,primitives]
	var config: Dictionary = runner._configuration(float(runner.roam.get_viewport().scaling_3d_scale))
	var dims := "н/д" if config.render_width_px == null else "%d×%d" % [int(config.render_width_px),int(config.render_height_px)]
	device_metrics_label.text="%s · %s · 3D %s · %s · предел %s к/с" % [str(config.renderer) if config.renderer!=null else "Рендер недоступен",str(config.driver) if config.driver!=null else "н/д",dims,config.preset,"нет" if config.fps_cap==0 else str(config.fps_cap)]
	chart.set_samples(runner.recent)
	mode_button.text=MODES.NAMES[selected_mode]+"  ›"
	scale_button.text="3D: профиль  ›" if selected_scale<0 else "3D  %d%%  ›" % roundi(float(runner.SCALES[selected_scale])*100.0)
	suite_button.text="Все режимы · 100%" if _native_suite() else "Все режимы и масштабы"
	var can_change: bool = runner.can_switch_room_lighting() and not runner.active()
	room_lighting_button.disabled=not can_change
	lighting_comparison_button.disabled=not can_change
	pss_comparison_button.disabled=not can_change
	light87_comparison_button.visible=bool(runner.can_switch_light87())
	light87_comparison_button.disabled=runner.active()
	room_lighting_button.text="Свет: новый №51  ›" if runner.optimized_room_lighting() else "Свет: эталон №50  ›"
	cap_button.text="Без лимита  ✓" if uncapped else "Лимит профиля  ›"
	details_text.text=MODES.DESCRIPTIONS[selected_mode] if not uncapped else "Без лимита: игра запрашивает отключение VSync и убирает свой предел FPS. Система телефона может оставить ограничение."
	var has_file: bool = not runner.report_path.is_empty()
	save_button.disabled=not has_file;copy_button.disabled=not has_file
	share_button.disabled=not has_file or OS.get_name()!="Android"
	var out: Dictionary = runner.report
	var cases: Array = out.get("cases",[])
	if cases.is_empty(): summary_text.text="* При менее 100 кадров 1% low нестабилен. «н/д» — метрика не предоставлена."
	else:
		var done := 0
		for c in cases:
			if c.get("status","")=="complete":done+=1
		var heading := "Прервано" if out.get("status")=="cancelled" else "Последний отчёт"
		var final: Dictionary = cases[0].get("stats",{})
		summary_text.text="%s · %d/%d годных замеров · первый: %s к/с, 1%% low %s" % [heading,done,int(out.get("case_count_requested",cases.size())),_n(final.get("average_fps")),_n(final.get("one_percent_low_fps"))]
	status_text.text=runner.last_error if not runner.last_error.is_empty() else (runner.report_path.get_file() if has_file else "Игра ничего не отправляет сама.")

func _native_suite() -> bool:
	# On fixed native Ultra, the default "3D: профиль" suite is native-only.
	# Explicit diagnostic lower scales remain available through other menus.
	return selected_scale==0 or (selected_scale<0 and runner._room_has_ultra())

func _n(v: Variant) -> String:
	return "н/д" if v==null else "%.1f" % float(v)
func _ms(v: Variant) -> String:
	return "н/д" if v==null else "%.1f мс" % float(v)
func _i(v: Variant) -> String:
	return "н/д" if v==null else str(int(v))

func _pane(dimensions: Vector2) -> Panel:
	var p:=Panel.new();add_child(p);p.size=dimensions
	p.add_theme_stylebox_override("panel",_style(Color("172b30f9"),Color("5b9b8c"),19))
	return p

func _label(parent: Control,word: String,x: float,y: float,w: float,h: float,font: int,ink := Color("f0f8f6"),wrap := false) -> Label:
	var l := Label.new();parent.add_child(l);l.position=Vector2(x,y);l.size=Vector2(w,h);l.text=word
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color",ink);l.add_theme_font_size_override("font_size",font)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

func _button(parent: Control,word: String,key: String,x: float,y: float,w: float,h: float,action: bool) -> Button:
	var b:=Button.new();parent.add_child(b);b.name=key;b.text=word;b.position=Vector2(x,y);b.size=Vector2(w,h)
	b.focus_mode=Control.FOCUS_NONE;b.add_theme_font_size_override("font_size",18)
	var bg:=Color("8de5c6") if action else Color("264340")
	var fg:=Color("15382c") if action else Color("edf7f4")
	for s in ["normal","hover","pressed","disabled"]:
		var shade:=bg if s=="normal" else (bg.lightened(.10) if s=="hover" else bg.darkened(.16))
		b.add_theme_stylebox_override(s,_style(shade,Color("69a697"),11))
	b.add_theme_color_override("font_color",fg);b.add_theme_color_override("font_hover_color",fg)
	b.add_theme_color_override("font_pressed_color",fg);b.add_theme_color_override("font_disabled_color",Color("9bada8"))
	return b

func _style(bg: Color,stroke: Color,radius: int) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new();box.bg_color=bg;box.border_color=stroke
	box.set_border_width_all(1);box.set_corner_radius_all(radius)
	return box
