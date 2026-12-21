extends Control
## Career desk: presentation only. The shared Life/Channel own time and money.
signal closed
signal food_requested
signal action_played(kind: String, minutes: int)
signal state_changed

const BG := Color("#211a36")
const PANEL := Color("#28203d")
const TILE := Color("#352a50")
const LINE := Color("#5e4d7f")
const LIGHT := Color("#fff4e5")
const MUTED := Color("#d6c9eb")
const SOFT := Color("#ede3fb")
const MINT := Color("#8df4dc")
const INK := Color("#191934")
const GOLD := Color("#ffdbab")
const ERROR := Color("#ffb0ac")
const SOCIAL_VIEW := preload("res://career/social_platforms_view57.gd")
const SOCIAL_NAMES := {"kadr":"Кадр","efir":"Эфир"}
const NAMES := {"home":"Обзор","create":"Видеостудия","jobs":"Биржа монтажа","stats":"Аналитика","gear":"Мой компьютер"}
const ART := {
 "home":preload("res://data/ui57/desktop/home.svg"),
 "create":preload("res://data/ui57/desktop/clapper.svg"),
 "jobs":preload("res://data/ui57/desktop/scissors.svg"),
 "stats":preload("res://data/ui57/desktop/analytics.svg"),
 "views":preload("res://data/ui57/desktop/views.svg"),
 "gear":preload("res://data/ui57/computer.svg"),
 "food":preload("res://data/ui57/croissant.svg"),
 "cash":preload("res://data/ui57/wallet.svg"),
 "audience":preload("res://data/ui57/audience.svg"),
 "energy":preload("res://data/ui57/energy.svg"),
 "settings":preload("res://data/ui57/settings.svg"),
 "notification":preload("res://data/ui57/notification.svg"),
}
const HERO := preload("res://data/ui57/desktop/studio-banner.svg")
const HERO_PLATE := preload("res://data/ui57/desktop/hero-plate.svg")
const MINT_PLATE := preload("res://data/ui57/desktop/mint-button.svg")
const STEP_ORDER := ["prepare","record","edit","publish"]
const CAPTURE_GEAR := preload("res://career/capture_gear.gd")
const VLOG_VIEWFINDER := preload("res://career/vlog_viewfinder.gd")
const STEPS := {"prepare":"Подготовка","record":"Съёмка","edit":"Монтаж","publish":"Публикация"}
var life
var channel
var _page := "home"
var _mode := ""
var _topic := ""
var _idea := ""
var _effort := 1
var _job_id := ""
var _stats_page := 0
var _channel_text := ""
var _notice := ""
var _bad := false
var _dirty_form := false
var _since := 0.0
var _key := ""
var _generation := 0
var _frame: PanelContainer
var _backdrop: ColorRect
var _main: VBoxContainer
var _rail: VBoxContainer
var _clock: Label
var _balance: Label
var _headline: FontVariation
var _display: FontVariation
var _msg: Label
var _progress: ProgressBar
var _work_label: Label
var _capture_conditions: Label
var _capture_bonuses: Label
var _scroll: ScrollContainer
var _rail_scroll: ScrollContainer
var _swipe: Node
var _tween: Tween
var _social_view := SOCIAL_VIEW.new()
var _social_peek := Callable()
var _social_apply := Callable()
var _social_key := ""
var _social_icons := {}

func setup_social(peek:Callable,apply:Callable) -> void:
	_social_peek=peek
	_social_apply=apply

func _social_icon(id:String) -> Texture2D:
	if not _social_icons.has(id):
		var path:="res://data/ui57/social/"+id+".svg"
		_social_icons[id]=load(path) if ResourceLoader.exists(path) else null
	return _social_icons[id]

class CoverArt extends Control:
	var tint := Color("#4c8280")
	var variant := 0
	var badge := ""
	func _draw() -> void:
		var s := size
		var p := Color("#142e35")
		var paper := Color("#f4e3bf")
		var ink := Color("#21373a")
		draw_rect(Rect2(Vector2.ZERO,s),tint.darkened(.62))
		draw_rect(Rect2(Vector2(0,0),Vector2(s.x,s.y*.23)),tint.lightened(.27))
		draw_line(Vector2(0,1),Vector2(s.x,1),tint.lightened(.4),1.0,true)
		var block := Rect2(Vector2(0,0), Vector2(s.x*0.83,s.y))
		draw_rect(block,tint)
		var rays:=PackedVector2Array([Vector2(s.x*.39,0),Vector2(s.x*.83,0),Vector2(s.x*.83,s.y),Vector2(s.x*.67,s.y)])
		draw_colored_polygon(rays,tint.lightened(.17))
		draw_line(Vector2(s.x*.83,0),Vector2(s.x*.83,s.y),tint.lightened(.32),1.0,true)
		var k := minf(s.x/2.1,s.y)
		var o := Vector2(s.x*0.42,s.y*0.51)
		if variant%3 == 0:
			# Filmed window: staggered panes, cobalt hills, sun.
			draw_rect(Rect2(o-Vector2(k*0.51,k*0.38),Vector2(k*1.04,k*0.76)), paper)
			draw_rect(Rect2(o-Vector2(k*0.43,k*0.31),Vector2(k*0.88,k*0.62)),tint.darkened(0.34))
			draw_circle(o+Vector2(k*0.19,-k*0.15), k*0.092, Color("#ffd891"),true,-1,true)
			draw_colored_polygon(PackedVector2Array([o+Vector2(-k*.43,k*.15),o+Vector2(-k*.13,-k*.08),o+Vector2(k*.14,k*.16),o+Vector2(k*.39,-k*.02),o+Vector2(k*.45,k*.10),o+Vector2(k*.45,k*.31),o+Vector2(-k*.43,k*.31)]),ink)
		elif variant%3 == 1:
			# Editorial sound waves, all bars composed within their own panel.
			var heights := [0.20,0.38,0.55,0.30,0.67,0.84,0.57,0.28,0.46,0.65,0.32]
			for i in range(heights.size()):
				var h:float=float(heights[i])*k*.82
				draw_rect(Rect2(o.x-k*.56+i*k*.105,o.y-h*.5,k*.05,h),paper if i<7 else p)
		else:
			# Film slate with graphical perforations.
			draw_rect(Rect2(o-Vector2(k*.51,k*.30),Vector2(k*1.02,k*.61)),ink)
			draw_rect(Rect2(o-Vector2(k*.51,k*.29),Vector2(k*1.02,k*.16)),paper)
			for i in range(5):
				var x:=o.x-k*.50+i*k*.21
				draw_colored_polygon(PackedVector2Array([Vector2(x,o.y-k*.29),Vector2(x+k*.12,o.y-k*.29),Vector2(x+k*.02,o.y-k*.13),Vector2(x-k*.07,o.y-k*.13)]),tint.darkened(.22))
			draw_line(o+Vector2(-k*.34,k*.06),o+Vector2(k*.30,k*.06),paper,2,true)
			draw_line(o+Vector2(-k*.34,k*.18),o+Vector2(k*.08,k*.18),paper,2,true)
		var x := s.x*0.91
		for i in range(3):
			draw_line(Vector2(x-3,s.y*.33+i*7),Vector2(x+3,s.y*.33+i*7),paper.darkened(.12),1.2,true)

func _ready() -> void:
	_headline=FontVariation.new()
	_headline.base_font=ThemeDB.fallback_font
	_headline.variation_embolden=.59
	_display=FontVariation.new()
	_display.base_font=ThemeDB.fallback_font
	_display.variation_embolden=.91
	_display.variation_transform=Transform2D(Vector2(1,0),Vector2(-.12,1),Vector2.ZERO)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()
	set_process(false)

func setup(p_life,p_channel) -> void:
	life=p_life
	channel=p_channel

func open_page(which: String="home", room_entry: bool=false) -> void:
	if life==null or channel==null: return
	_page=which if NAMES.has(which) or (_social_peek.is_valid() and SOCIAL_NAMES.has(which)) else "home"
	_notice=""; _bad=false; _mode=""; _job_id=""
	show(); set_process(true)
	_build_shell()
	_content()
	if is_instance_valid(_tween): _tween.kill()
	# After using the physical desk, leave the first weight shift visible
	# behind the panel. The modal and its actions still open immediately.
	_frame.modulate.a=0.09 if room_entry else 0.15
	_tween=create_tween()
	if room_entry:
		_backdrop.modulate.a=0.0
		_tween.tween_interval(0.75)
		_tween.tween_property(_frame,"modulate:a",1.0,0.86).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.parallel().tween_property(_backdrop,"modulate:a",1.0,0.86).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	else:
		_tween.tween_property(_frame,"modulate:a",1.0,0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func close_panel() -> void:
	if not visible: return
	if is_instance_valid(_tween): _tween.kill()
	_flush_form()
	hide();set_process(false)
	closed.emit()

func _input(e:InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _mode!="" or _job_id!="":
			_mode="";_job_id="";_content()
		else: close_panel()

func _free_children(n:Node) -> void:
	for c in n.get_children():
		n.remove_child(c); c.queue_free()

func _box(fill:Color,radius:int=13,border:Color=Color.TRANSPARENT,px:int=0,pad:int=0) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=fill
	b.set_corner_radius_all(radius)
	b.set_border_width_all(px)
	b.border_color=border
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: b.set_content_margin(side,pad)
	return b

func _gloss(texture:Texture2D,slice:float,pad:float) -> StyleBoxTexture:
	var box:=StyleBoxTexture.new()
	box.texture=texture
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		box.set_texture_margin(side,slice)
		box.set_content_margin(side,pad)
	return box

func _art(p:Control,key:String,minimum:Vector2) -> TextureRect:
	var result:=TextureRect.new()
	result.texture=ART.get(key)
	result.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size=minimum
	result.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(result)
	return result

func _bold(n:Label) -> Label:
	n.add_theme_font_override("font",_headline)
	return n

func _caption(p:Control,text:String,tone:Color=MINT) -> Label:
	return _bold(_txt(p,text,13,tone))

func _chip(p:Control,label:String,tone:Color=LIGHT) -> Label:
	var back:=PanelContainer.new()
	var fill:=Color("#342a4d")
	back.add_theme_stylebox_override("panel",_box(fill,14,LINE,1,7))
	p.add_child(back)
	return _bold(_txt(back,label,15,tone,false))

func _txt(p:Control,t:String,sz:int=19,tone:Color=LIGHT,wrap:bool=true) -> Label:
	var n:=Label.new(); n.text=t; n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.add_theme_font_size_override("font_size",sz)
	n.add_theme_color_override("font_color",tone)
	if wrap: n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	p.add_child(n)
	return n

func _row(p:Control,gap:int=10) -> HBoxContainer:
	var n:=HBoxContainer.new();n.add_theme_constant_override("separation",gap);p.add_child(n);return n

func _col(p:Control,gap:int=6) -> VBoxContainer:
	var n:=VBoxContainer.new();n.add_theme_constant_override("separation",gap);p.add_child(n);return n

func _card(p:Control,fill:Color=TILE,pad:int=14) -> VBoxContainer:
	var k:=PanelContainer.new()
	var style:=_box(fill,17,LINE,1,pad)
	style.shadow_color=Color("#130d244d")
	style.shadow_offset=Vector2(0,2);style.shadow_size=3
	k.add_theme_stylebox_override("panel",style)
	k.size_flags_horizontal=Control.SIZE_EXPAND_FILL;p.add_child(k)
	return _col(k,7)

func _button(p:Control,t:String,cb:Callable,active:bool=false,narrow:bool=false) -> Button:
	var n:=Button.new();n.text=t;n.clip_text=true
	n.custom_minimum_size=Vector2(70 if narrow else 108,44)
	n.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	n.add_theme_font_size_override("font_size",17)
	n.add_theme_font_override("font",_headline)
	n.add_theme_color_override("font_color",INK if active else LIGHT)
	n.add_theme_color_override("font_hover_color",INK if active else LIGHT)
	n.add_theme_color_override("font_pressed_color",INK)
	n.add_theme_color_override("font_focus_color",INK if active else LIGHT)
	n.add_theme_stylebox_override("normal",_gloss(MINT_PLATE,18,8) if active else _box(TILE,15,LINE,1,9))
	n.add_theme_stylebox_override("hover",_box(MINT.lightened(.11) if active else TILE.lightened(.105),15,LINE,0 if active else 1,9))
	n.add_theme_stylebox_override("pressed",_box(MINT.darkened(.11),15,LINE,0,9))
	n.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,15,MINT,2))
	n.pressed.connect(cb);p.add_child(n);return n

func _entry(p:Control,prompt:String,current:String,maxlen:int,changed:Callable) -> LineEdit:
	var f:=LineEdit.new()
	f.placeholder_text=prompt;f.text=current;f.max_length=maxlen
	f.virtual_keyboard_enabled=true
	f.custom_minimum_size=Vector2(100,48);f.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	f.add_theme_font_size_override("font_size",19)
	f.add_theme_color_override("font_color",LIGHT)
	f.add_theme_color_override("font_placeholder_color",MUTED)
	f.add_theme_color_override("caret_color",MINT)
	f.add_theme_color_override("selection_color",Color("#765ab7"))
	f.add_theme_color_override("font_selected_color",LIGHT)
	f.add_theme_stylebox_override("normal",_box(BG,10,LINE,1,10))
	f.add_theme_stylebox_override("focus",_box(BG,10,MINT,2,10))
	f.text_changed.connect(changed);p.add_child(f);return f

func _build_shell() -> void:
	_free_children(self)
	_backdrop=ColorRect.new();_backdrop.color=Color("#110b268e");_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(_backdrop)
	_frame=PanelContainer.new();_frame.name="BloggerStudio";add_child(_frame)
	_frame.anchor_left=.027;_frame.anchor_right=.973;_frame.anchor_top=.03;_frame.anchor_bottom=.97
	var frame_style:=_box(Color("#211b37"),26,Color("#8b70b6"),2,14)
	frame_style.shadow_color=Color("#13092399");frame_style.shadow_size=9;frame_style.shadow_offset=Vector2(0,5)
	_frame.add_theme_stylebox_override("panel",frame_style)
	var all:=_col(_frame,11)
	var top:=_row(all,9)
	_art(top,"create",Vector2(43,43))
	var title:=_txt(top,"Blogger Studio",27,LIGHT,false)
	title.add_theme_font_override("font",_display)
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var time_panel:=PanelContainer.new()
	time_panel.add_theme_stylebox_override("panel",_box(Color("#2e2448"),22,LINE,1,8))
	top.add_child(time_panel)
	_clock=_bold(_txt(time_panel,"",16,SOFT,false))
	_clock.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var balance_panel:=PanelContainer.new()
	balance_panel.add_theme_stylebox_override("panel",_box(Color("#393053"),24,Color("#755e9a"),1,5))
	top.add_child(balance_panel)
	var money:=_row(balance_panel,3)
	_art(money,"cash",Vector2(33,31))
	_balance=_bold(_txt(money,"",19,GOLD,false))
	_balance.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var exit:=_button(top,"Закрыть ПК",close_panel,false,true)
	exit.name="CloseStudio";exit.tooltip_text="Закрыть компьютер"
	exit.size_flags_horizontal=Control.SIZE_SHRINK_END;exit.custom_minimum_size.x=117
	exit.add_theme_font_size_override("font_size",15)
	var h:=_row(all,12);h.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var rail_panel:=PanelContainer.new()
	rail_panel.custom_minimum_size.x=clampf(get_viewport_rect().size.x*.16,144,224)
	rail_panel.add_theme_stylebox_override("panel",_box(Color("#231b39"),19,Color("#3a3057"),1,8))
	h.add_child(rail_panel)
	var left_scroller:=ScrollContainer.new()
	_rail_scroll=left_scroller
	left_scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	left_scroller.follow_focus=true;rail_panel.add_child(left_scroller)
	_style_scroll(left_scroller)
	_rail=_col(left_scroller,6);_rail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var paper:=PanelContainer.new()
	paper.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	paper.size_flags_vertical=Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel",_box(Color("#241d3c"),20,Color("#42345f"),1,12))
	h.add_child(paper)
	var column:=_col(paper,7)
	_scroll=ScrollContainer.new()
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;_scroll.follow_focus=true;column.add_child(_scroll)
	_style_scroll(_scroll)
	_main=_col(_scroll,11);_main.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_swipe=preload("res://career/device_swipe.gd").new()
	_frame.add_child(_swipe)
	_swipe.setup(self,_frame,_scroll,left_scroller,_efir_chat_scroll)
	_msg=_bold(_txt(column,"",16,MINT))
	_msg.add_theme_stylebox_override("normal",_box(Color("#3a2f58"),14,LINE,1,8))
	_top_values()

func _style_scroll(scroll:ScrollContainer) -> void:
	var bar:=scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll",_box(Color("#181329"),5,LINE.darkened(.22),1,4))
	bar.add_theme_stylebox_override("grabber",_box(Color("#876eaf"),5))
	bar.add_theme_stylebox_override("grabber_highlight",_box(Color("#a58bc7"),5))
	bar.add_theme_stylebox_override("grabber_pressed",_box(MINT,5))

func _navigate(id:String) -> void:
	if id in ["iskra","lenta"]:id="home"
	_flush_form();_mode="";_job_id="";_notice="";_bad=false;_page=id;_content()

func _leftnav() -> void:
	var position:=_rail_scroll.scroll_vertical
	_free_children(_rail)
	_caption(_rail,"РАБОЧИЙ СТОЛ",MUTED)
	for id in NAMES:
		var b:=_button(_rail,String(NAMES[id]),_navigate.bind(id),_page==id,true)
		b.custom_minimum_size=Vector2(80,48)
		b.icon=ART.get(id)
		b.expand_icon=true
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width",27)
		b.add_theme_constant_override("h_separation",5)
		b.add_theme_font_size_override("font_size",16 if get_viewport_rect().size.x>=1000 else 13)
		b.tooltip_text=String(NAMES[id])
	var d:=HSeparator.new();d.add_theme_stylebox_override("separator",_box(Color("#594773"),1));_rail.add_child(d)
	_caption(_rail,"ПРИЛОЖЕНИЯ",MUTED)
	var fd:=_button(_rail,"Доставка еды",_open_food,false,true)
	fd.custom_minimum_size=Vector2(80,45)
	fd.icon=ART["food"];fd.expand_icon=true;fd.alignment=HORIZONTAL_ALIGNMENT_LEFT
	fd.add_theme_constant_override("icon_max_width",26)
	fd.add_theme_constant_override("h_separation",5)
	fd.add_theme_font_size_override("font_size",16 if get_viewport_rect().size.x>=1000 else 13)

	if _social_peek.is_valid():
		_caption(_rail,"СОЦСЕТИ",MUTED)
		for id in SOCIAL_NAMES:
			var nav:=_button(_rail,String(SOCIAL_NAMES[id]),_navigate.bind(id),_page==id,true)
			nav.name="SocialDesktop_"+id
			nav.custom_minimum_size=Vector2(80,48)
			nav.icon=_social_icon(id)
			nav.expand_icon=true
			nav.alignment=HORIZONTAL_ALIGNMENT_LEFT
			nav.add_theme_constant_override("icon_max_width",27)
	_rail_scroll.set_deferred("scroll_vertical",position)


func _open_food() -> void:
	_flush_form()
	food_requested.emit()

func _top_values() -> void:
	if is_instance_valid(_clock):
		_clock.text="День %d  ·  %s" % [life.day(),life.clock_text()]
	if is_instance_valid(_balance):
		_balance.text=_num(int(life.s.get("cash",0)))+" ₽  "

func _num(n:int) -> String:
	var raw:=str(n);var out:=""
	for i in range(raw.length()):
		if i>0 and (raw.length()-i)%3==0: out+=" "
		out+=raw[i]
	return out

func _heading(kicker:String,title:String,tagline:String="") -> void:
	var head:=_card(_main,Color("#3a2e57"),10)
	var row:=_row(head,10)
	_art(row,_page,Vector2(52,52))
	var copy:=_col(row,2);copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_caption(copy,kicker.to_upper())
	var title_label:=_txt(copy,title,29,LIGHT)
	title_label.add_theme_font_override("font",_display)
	if not tagline.is_empty():_txt(copy,tagline,16,MUTED)

func _summary_key(s:Dictionary) -> String:
	var w:Dictionary=s.get("work",{});var d:Dictionary=s.get("draft",{})
	return "%s/%s/%s/%d/%s" % [w.get("start","-"),w.get("kind",""),d.get("stage",""),(s.get("publications",[]) as Array).size(),s.get("name","")]

func _process(delta:float) -> void:
	_since+=delta
	if _since<.45: return
	_since=0
	if not visible or channel==null: return
	var s:Dictionary=life.s.get("career",{})
	_top_values()
	if SOCIAL_NAMES.has(_page) and _social_peek.is_valid():
		var focus:=get_viewport().gui_get_focus_owner()
		var editing:=focus is LineEdit and is_ancestor_of(focus)
		if int(_swipe.get("_finger"))<0 and (_page=="efir" or not editing):
			var social_data:Dictionary=_social_peek.call(_page)
			if _social_refresh_key(social_data)!=_social_key:
				if not _update_stream_view(social_data) and not editing:_content(false)
		return
	if _key!=_summary_key(s):
		_notice=""; _bad=false
		_content();return
	_work_progress(s.get("work",{}))
	_refresh_capture()
	# Keep live analytics fresh without ever replacing an active text field.
	if _page=="stats":
		var v:=int(s.get("views",0))
		if get_meta("shown_views",-1)!=v: _content(false)

func _content(reset_scroll:bool=true) -> void:
	if not is_instance_valid(_main): return
	_swipe.invalidate_taps()
	_generation+=1
	var old_scroll:=_scroll.scroll_vertical
	_free_children(_main); _leftnav()
	_progress=null;_work_label=null
	_capture_conditions=null;_capture_bonuses=null
	var s:Dictionary=life.s.career if SOCIAL_NAMES.has(_page) else channel.summary()
	_key=_summary_key(s);_top_values()
	_msg.text=_notice
	_msg.modulate=ERROR if _bad else Color.WHITE
	_msg.visible=not _notice.is_empty()
	match _page:
		"create": _studio(s)
		"jobs": _jobs(s)
		"stats": _analytics(s)
		"gear": _equipment()
		"kadr","efir": _render_social(_page)
		_: _home(s)
	_scroll.set_deferred("scroll_vertical",0 if reset_scroll else old_scroll)

func _social_refresh_key(data:Dictionary) -> String:
	return "%s/%s" % [data.get("refresh_key",""),data.get("channel_subscribers","")]

func _render_social(platform:String) -> void:
	if not _social_peek.is_valid():return
	var data:Dictionary=_social_peek.call(platform)
	_social_key=_social_refresh_key(data)
	if platform=="kadr" and str(data.get("channel_name","")).is_empty():
		var account:=_card(_main,Color("#3a2e57"),10)
		_bold(_txt(account,"Назови канал в Кадре",21))
		_txt(account,"Имя увидят зрители влогов и выпусков из Видеостудии.",15,MUTED)
		var input:=_entry(account,"Название канала",_channel_text,36,func(value:String):_channel_text=value)
		input.name="SocialChannelName"
		input.text_submitted.connect(func(value:String):_social_action("name_channel",value,platform))
		_button(account,"Создать канал",func():_social_action("name_channel",input.text,platform),true)
	_social_view.build(_main,platform,data,_social_action.bind(platform),false)

func _social_action(kind:String,value:Variant,platform:String) -> void:
	if _page!=platform or not visible or not _social_apply.is_valid():return
	var r:Dictionary=_social_apply.call(platform,kind,value)
	var updated:=false
	if bool(r.get("ok",false)) and _page=="efir":
		updated=_update_stream_view(_social_peek.call(_page))
	_result(r,bool(r.get("ok",false)) and not updated)
	if bool(r.get("ok",false)) and not bool(r.get("saved",true)):
		_bad=true
		_msg.modulate=ERROR

func _update_stream_view(data:Dictionary) -> bool:
	if _page!="efir" or not _social_view.has_method("refresh_live") or not _social_view.refresh_live(_page,data):return false
	_social_key=_social_refresh_key(data)
	return true

func _efir_chat_scroll() -> ScrollContainer:
	if _page!="efir" or not is_instance_valid(_main):return null
	return _main.find_child("SocialEfirChatScroll",true,false) as ScrollContainer

func has_visible_webcam() -> bool:
	if _page!="efir" or not is_visible_in_tree() or not _social_view.has_method("visible_webcam"):return false
	var image:Control=_social_view.visible_webcam()
	return is_instance_valid(image) and image.is_visible_in_tree() and _scroll.get_global_rect().intersects(image.get_global_rect())

func _home(s:Dictionary) -> void:
	var account:=String(s.get("name",""))
	var hero:=PanelContainer.new()
	hero.name="StudioHero"
	var skin:=_gloss(HERO_PLATE,25,17)
	hero.add_theme_stylebox_override("panel",skin)
	hero.custom_minimum_size.y=202
	_main.add_child(hero)
	var band:=_row(hero,6)
	var words:=_col(band,5)
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	_caption(words,"ВАШ КАНАЛ" if not account.is_empty() else "ЛИЧНЫЙ КАБИНЕТ")
	var name_label:=_txt(words,"Твой первый канал" if account.is_empty() else account,36 if get_viewport_rect().size.x>=1000 else 27)
	name_label.add_theme_font_override("font",_display)
	var d:Dictionary=s.get("draft",{})
	_txt(words,"Придумай название и начни снимать." if account.is_empty() else ("Следом: %s." % STEPS.get(d.get("stage",""),"работа") if not d.is_empty() else "Сними то, что хочется показать."),17,SOFT)
	var new_vlog:bool=not account.is_empty() and d.is_empty() and _social_peek.is_valid() and not life.is_busy()
	var cta:=_button(words,"Создать канал" if account.is_empty() else ("Снять влог в Кадре" if new_vlog else "Открыть видеостудию"),_navigate.bind("kadr" if new_vlog else "create"),true)
	cta.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	cta.custom_minimum_size.x=182 if account.is_empty() else 220
	var visual:=TextureRect.new()
	visual.texture=HERO;visual.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;visual.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	visual.custom_minimum_size=Vector2(clampf(get_viewport_rect().size.x*.31,132.,418.),140.)
	visual.mouse_filter=Control.MOUSE_FILTER_IGNORE;band.add_child(visual)
	_work(s)
	var stat:=_row(_main,9)
	_metric(stat,"Подписчики",_num(int(s.get("subscribers",0))),"audience")
	_metric(stat,"Ролики",str((s.get("publications",[]) as Array).size()),"create")
	_metric(stat,"Просмотры",_num(int(s.get("views",0))),"views")
	var c:=_card(_main,Color("#392c55"),12)
	var row:=_row(c,10)
	_art(row,"jobs",Vector2(65,65))
	var copy:=_col(row,3);copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_bold(_txt(copy,"Биржа монтажа",22))
	_txt(copy,"Зарабатывай на монтаже чужих роликов.",17,MUTED)
	var jobs:=_button(row,"Посмотреть заказы",_navigate.bind("jobs"),false)
	jobs.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	jobs.size_flags_horizontal=Control.SIZE_SHRINK_END
	jobs.custom_minimum_size.x=190

func _metric(p:Control,caption:String,value:String,key:String="stats") -> void:
	var c:=_card(p,TILE,10)
	var r:=_row(c,7)
	_art(r,key,Vector2(43,47))
	var words:=_col(r,1)
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_bold(_txt(words,value,25,LIGHT))
	_txt(words,caption,15,MUTED)

func _create_account() -> void:
	_result(channel.create_channel(_channel_text),true)

func _result(r:Dictionary,rebuild:bool=true) -> bool:
	var ok:=bool(r.get("ok",false));_notice=String(r.get("message","Готово." if ok else "Не удалось выполнить действие."));_bad=not ok
	if ok: state_changed.emit()
	if rebuild: _content(false)
	else:
		_msg.text=_notice;_msg.modulate=ERROR if _bad else Color.WHITE;_msg.show()
	return ok

func _active_work(s:Dictionary) -> bool:
	return not (s.get("work",{}) as Dictionary).is_empty()

func _work(s:Dictionary) -> void:
	var w:Dictionary=s.get("work",{})
	if w.is_empty(): return
	var c:=_card(_main,Color("#3d315d"),12)
	var row:=_row(c,9)
	_art(row,"energy",Vector2(40,40))
	var text:=_col(row,3)
	_caption(text,"В РАБОТЕ")
	_bold(_txt(text,String(w.get("label","Выполняется заказ")),21))
	_progress=ProgressBar.new();_progress.custom_minimum_size.y=8;_progress.show_percentage=false;_progress.max_value=100
	_progress.add_theme_stylebox_override("background",_box(BG,4))
	_progress.add_theme_stylebox_override("fill",_box(MINT,4))
	c.add_child(_progress)
	_work_label=_txt(c,"",17,MUTED)
	_work_progress(w)

func _work_progress(w:Dictionary) -> void:
	if w.is_empty() or not is_instance_valid(_progress): return
	var at:=int(life.s.get("minute",0));var start:=int(w.get("start",at));var end:=int(w.get("end",at))
	_progress.value=clampf(100.0*(at-start)/maxi(1,end-start),0.0,100.0)
	_work_label.text="Осталось: %d игр. мин.  ·  До %02d:%02d" % [maxi(0,end-at),(end%1440)/60,end%60]
	if w.get("kind","")=="job" and w.has("deadline"):
		_work_label.text+="  ·  Сдать до "+life.format_clock(int(w.deadline))

func _studio(s:Dictionary) -> void:
	var d:Dictionary=s.get("draft",{})
	_heading("Творческая мастерская","Видеостудия")
	if String(s.get("name","")).is_empty():
		var c:=_card(_main);_bold(_txt(c,"Название вашего канала",23))
		_txt(c,"Его зрители увидят рядом с каждым роликом.",17,MUTED)
		var editor:=_entry(c,"Например: Тихий кадр",_channel_text,36,func(v:String): _channel_text=v)
		editor.text_submitted.connect(func(_v:String):_create_account())
		_button(c,"Открыть канал",_create_account,true)
		return
	if _active_work(s):
		_work(s)
		var work:Dictionary=s.get("work",{})
		if d.get("topic","")=="vlog" and work.get("kind","")=="record" and channel.VLOG_FOCUS_NAMES.has(work.get("vlog_focus","")):
			_vlog_viewfinder(str(work.vlog_focus),true)
		_txt(_main,"Пока идёт работа, можно посмотреть аналитику и баланс. Повторный запуск заказа не требуется.",17,MUTED);return
	if d.is_empty():
		_new_draft()
		return
	if String(d.get("stage",""))=="publish": _publish_ui(d);return
	_production(d)

func _new_draft() -> void:
	if _topic=="":
		_txt(_main,"01 / Выберите тематику",22)
		_txt(_main,"Интерес аудитории меняется. У каждой темы свой набор идей.",17,MUTED)
		for each in channel.topics():
			var d:Dictionary=each
			var c:=_card(_main)
			var r:=_row(c);var a:=_bold(_txt(r,String(d.get("name","")),21));a.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			_txt(r,"Интерес %d / 100" % int(d.get("interest",0)),16,MINT,false)
			var audience_hint := String(d.get("audience_hint",""))
			if not audience_hint.is_empty():
				_txt(c,audience_hint,16,MUTED)
			_button(c,"Посмотреть идеи",_choose_topic.bind(String(d.get("id",""))))
	else:
		var topic_name:=_topic
		for e in channel.topics():
			if String(e.id)==_topic: topic_name=String(e.name)
		_txt(_main,"02 / Выберите идею",22)
		_txt(_main,"Тематика: %s" % topic_name,17,MUTED)
		for each in channel.ideas(_topic):
			var d:Dictionary=each
			var c:=_card(_main)
			if d.has("viewer_request"):
				_caption(c,"ИДЕЯ ОТ ЗРИТЕЛЯ")
			_txt(c,String(d.get("name","")),21)
			if not String(d.get("description","")).is_empty(): _txt(c,String(d.description),17,MUTED)
			_button(c,"Взять в работу",_begin_draft.bind(String(d.get("id",""))))
		_button(_main,"Назад к темам",_choose_topic.bind(""))

func _choose_topic(id:String) -> void:
	_topic=id;_notice="";_content()

func _begin_draft(id:String) -> void:
	var r:Dictionary=channel.start_video(_topic,id)
	if bool(r.get("ok",false)): _topic="";_effort=1;_mode=""
	_result(r,false);_content()

func _stage_strip(p:Control,stage:String) -> void:
	var current:=STEP_ORDER.find(stage)
	var r:=_row(p,5)
	for i in STEP_ORDER.size():
		var selection:=i==current
		var complete:=current>i
		var lane:=_card(r,Color("#4c3a6e") if selection else BG,6)
		_caption(lane,("✓" if complete else "0"+str(i+1)),MINT if selection or complete else MUTED)
		_bold(_txt(lane,STEPS[STEP_ORDER[i]],15,LIGHT if selection else SOFT))

func _timing_bar(p:Control,title:String,value:float,selected:bool) -> void:
	var r:=_row(p,7)
	r.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var l:=_txt(r,title,14,MINT if selected else MUTED,false)
	l.custom_minimum_size.x=77 if not title.is_empty() else 0; l.visible=not title.is_empty()
	var meter:=ProgressBar.new()
	meter.max_value=1.0;meter.value=clampf(value,0.0,1.0)
	meter.show_percentage=false;meter.custom_minimum_size=Vector2(18,9)
	meter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	meter.add_theme_stylebox_override("background",_box(Color("#221935"),5))
	meter.add_theme_stylebox_override("fill",_box(MINT if selected else Color("#a080d3"),5))
	r.add_child(meter)

func _capture_card(p:Control) -> void:
	var model:Dictionary=channel.record_setup()
	if model.is_empty(): return
	var box:=_card(p,Color("#302647"),10)
	box.get_parent().name="RecordFraming"
	_caption(box,"ПЛАН КАДРА")
	var choices:=_row(box,6)
	for id in CAPTURE_GEAR.FRAME_NAMES:
		var b:=_button(choices,str(CAPTURE_GEAR.FRAME_NAMES[id]),_choose_framing.bind(str(id)),id==model.framing,true)
		b.name="Frame_"+id
		b.disabled=not CAPTURE_GEAR.unlocked(id,life.s.gear)
		b.tooltip_text="Нужен штатив из «Техники»" if b.disabled else str(CAPTURE_GEAR.FRAME_HELP[id])
		b.add_theme_stylebox_override("disabled",_box(BG,15,LINE.darkened(.21),1,8))
		b.add_theme_color_override("font_disabled_color",Color("#cec0df"))
	_txt(box,str(CAPTURE_GEAR.FRAME_HELP[model.framing]),15,SOFT)
	if not CAPTURE_GEAR.unlocked("full",life.s.gear):
		_txt(box,"В полный рост — после покупки штатива в «Технике».",15,GOLD)
	_capture_conditions=_txt(box,"",15,MUTED)
	_capture_conditions.name="CaptureLightReadout"
	_capture_bonuses=_txt(box,"",15,MINT)
	_capture_bonuses.name="CaptureGearReadout"
	_refresh_capture()

func _quality_delta(n:float) -> String:
	return ("%s%.1f"%["+" if n>=0 else "−",absf(n)]).replace(".",",")

func _refresh_capture() -> void:
	if not is_instance_valid(_capture_conditions) or not is_instance_valid(_capture_bonuses):
		return
	var model:Dictionary=channel.record_setup()
	if model.is_empty(): return
	var darkness:float=float(model.darkness)
	_capture_conditions.text=("Естественный свет: слабый" if model.low_light>=.5 else "Естественный свет: сумерки" if model.low_light>=.12 else "Естественный свет: хороший")
	if darkness>=.05:
		_capture_conditions.text+=" · влияние на качество %s"%_quality_delta(-darkness)
	_capture_bonuses.text="К качеству: техника %s · голос %s · подсветка %s · кадр %s"%[
		_quality_delta(float(model.equipment_bonus)),_quality_delta(float(model.microphone_bonus)),
		_quality_delta(float(model.lamp_bonus)),_quality_delta(float(model.framing_bonus))]

func _choose_framing(id:String) -> void:
	var r:Dictionary=channel.set_record_framing(id)
	if not bool(r.get("ok",false)):
		_result(r,false);return
	_notice=""; _bad=false
	_content(false)

func _vlog_viewfinder(selected:String,locked:bool=false) -> void:
	var panel:=_card(_main,Color("#392b54"),10)
	panel.get_parent().name="VlogViewfinder"
	_caption(panel,"ВИДОИСКАТЕЛЬ · ВЛОГ")
	var row:=_row(panel,11)
	var preview:=VLOG_VIEWFINDER.new()
	preview.name="VlogFocusPreview"
	preview.focus_id=selected
	row.add_child(preview)
	var text:=_col(row,5)
	text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text.custom_minimum_size.x=204.
	if locked:
		_bold(_txt(text,"Акцент выбран",19,SOFT))
		_txt(text,str(channel.VLOG_FOCUS_NAMES[selected]),17,MINT)
		_txt(text,"Кадр сохранится в выпуске.",15,MUTED)
		return
	var prompt:={ "desk":"Показать детали рабочего места. Зрители смогут обсудить их после публикации.", "presenter":"Сделать акцент на One и её истории. Зрители смогут отреагировать после публикации."}
	var desk:=_button(text,str(channel.VLOG_FOCUS_NAMES.desk),_select_vlog_focus.bind("desk"),selected=="desk",true)
	desk.name="VlogFocusDesk"
	var presenter:=_button(text,str(channel.VLOG_FOCUS_NAMES.presenter),_select_vlog_focus.bind("presenter"),selected=="presenter",true)
	presenter.name="VlogFocusPresenter"
	_txt(text,str(prompt.get(selected,"Выбери акцент для влога или начни съёмку как обычно.")),15,SOFT)
	if not selected.is_empty():
		var reset:=_button(text,"Без акцента",_select_vlog_focus.bind(""),false,true)
		reset.name="VlogFocusReset"
		reset.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		reset.custom_minimum_size=Vector2(136,36)

func _select_vlog_focus(id:String) -> void:
	var result:Dictionary=channel.set_vlog_focus(id)
	if not bool(result.get("ok",false)):
		_result(result,false)
		return
	_notice=""; _bad=false
	_content(false)

func _production(d:Dictionary) -> void:
	var stage:=String(d.get("stage","prepare"))
	var c:=_card(_main,Color("#41315d"),11)
	_caption(c,String(d.get("topic_name","")).to_upper())
	_bold(_txt(c,String(d.get("idea_name","Ролик")),24))
	_stage_strip(c,stage)
	var description:={ "prepare":"Соберите материал, продумайте план и найдите удачную подачу.", "record":"Камера, микрофон и свет влияют на исходную запись.", "edit":"Соберите сюжет и обработайте звук. Скорость зависит от комплектующих и навыка монтажа."}
	_txt(c,String(description.get(stage,"")),16,MUTED)
	if stage=="record":
		if d.get("topic","")=="vlog":_vlog_viewfinder(str(d.get("vlog_focus","")))
		_capture_card(_main)
	var workbench:=_card(_main,Color("#302647"),9)
	_caption(workbench,"МОНТАЖНЫЙ СТОЛ" if stage=="edit" else "ПЛАН РАБОТЫ")
	var panel:=_row(workbench,9)
	var art:=_art(panel,"create",Vector2(62,63));art.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var timing:=_col(panel,5);timing.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var minutes:=int(channel.stage_minutes(stage,_effort))
	var high:=maxi(1,int(channel.stage_minutes(stage,2)))
	for i in range(3):
		var length:=int(channel.stage_minutes(stage,i))
		_timing_bar(timing,["Быстро","Обычно","Тщательно"][i],float(length)/high,_effort==i)
	var r:=_row(_main,6)
	for i in range(3): _button(r,["Быстро","Обычно","Тщательно"][i],_set_effort.bind(i),_effort==i,true)
	_txt(_main,["Меньше времени на этап; качество работы ниже.","Сбалансированный темп работы.","Больше времени на проработку; результат качественнее."][_effort],16,MUTED)
	_txt(_main,"Продолжительность: %d игр. мин.  ·  Энергия сейчас: %d / 100" % [minutes,roundi(float(life.s.get("energy",0)))],17,MUTED)
	_button(_main,{"prepare":"Начать подготовку","record":"Начать съёмку","edit":"Начать монтаж"}.get(stage,"Начать"),_start_stage.bind(stage),true)

func _set_effort(n:int) -> void:
	_effort=n;_notice="";_content(false)

func _start_stage(stage:String) -> void:
	var r:Dictionary=channel.start_stage(stage,_effort)
	if bool(r.get("ok",false)):
		var w:Dictionary=channel.summary().get("work",{})
		action_played.emit(stage,maxi(0,int(w.get("end",0))-int(w.get("start",0))))
	_result(r,false);_content()

func _publish_form(d:Dictionary) -> Dictionary:
	var p:Dictionary=life.s.get("profile",{})
	var key:=str(d.get("id",str(d.get("idea",""))))
	var f:Dictionary=p.get("desktop_video_form",{})
	if str(f.get("key",""))!=key:
		var cs:Array=channel.covers()
		f={"key":key,"title":"","cover":str(cs[0].get("id","")) if cs.size()>0 else ""}
		p["desktop_video_form"]=f
	return f

func _flush_form() -> void:
	if _dirty_form and life!=null:
		life.save_game()
		_dirty_form=false

func _update_title(s:String) -> void:
	_publish_form(channel.summary().get("draft",{}))["title"]=s
	_dirty_form=true

func _set_cover(id:String) -> void:
	_publish_form(channel.summary().get("draft",{}))["cover"]=id
	_dirty_form=true; _flush_form();_content(false)

func _cover(p:Control,info:Dictionary,variant:int,min_height:float=74) -> void:
	var a:=CoverArt.new()
	a.tint=Color.from_string(str(info.get("color","538480")),Color("#6c529a"));a.variant=variant; a.badge=str(info.get("name",""))
	a.custom_minimum_size=Vector2(45,min_height)
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_child(a)

func _publish_ui(d:Dictionary) -> void:
	var f:=_publish_form(d);var covers:Array=channel.covers()
	var form:=_card(_main,Color("#41315d"),12)
	_caption(form,"ОФОРМЛЕНИЕ ПУБЛИКАЦИИ")
	_bold(_txt(form,"Название и обложка",23))
	_stage_strip(form,"publish")
	_txt(form,"Монтаж готов. Осталось оформить ролик «%s»." % d.get("idea_name",""),17,MUTED)
	_entry(form,"Как назвать ролик?",str(f.get("title","")),64,_update_title)
	var row:=_row(_main,7)
	for i in range(covers.size()):
		# For more than three designs wrap into a fresh row, never shrink touch targets.
		if i>0 and i%3==0: row=_row(_main,7)
		var info:Dictionary=covers[i]
		var id:=str(info.get("id",""));var selected:=id==str(f.get("cover",""))
		var card:=_card(row,Color("#454069") if selected else TILE,7)
		_cover(card,info,i)
		_bold(_txt(card,str(info.get("name","")),17))
		_button(card,"Выбрано" if selected else "Выбрать",_set_cover.bind(id),selected,true)
	_button(_main,"Опубликовать ролик",_publish,true)

func _publish() -> void:
	var d:Dictionary=channel.summary().get("draft",{})
	if d.is_empty(): return
	var f:=_publish_form(d)
	var r:Dictionary=channel.publish(str(f.get("title","")),str(f.get("cover","")))
	if r.get("ok",false):
		(life.s.profile as Dictionary).erase("desktop_video_form")
		_dirty_form=true;_flush_form()
		_page="stats";_topic=""
	_result(r,false);_content()

func _jobs(s:Dictionary) -> void:
	_heading("Монтаж на заказ","Биржа монтажа","Обычные заказы можно брать в течение дня. Срочные платят больше, но занимают время до сдачи. Пропускать их можно без штрафа.")
	if _active_work(s): _work(s);return
	var jobs:Array=channel.jobs()
	var live:Dictionary={}
	if not _job_id.is_empty():
		for e in jobs:
			if str(e.get("id",""))==_job_id and (e.get("rush",false) or (e.get("available",false) and not e.get("done",false))):
				var widget:=_job_offer(e,true)
				if not widget.is_empty():_track_rush({e.id:widget})
				return
		_job_id=""
	for e in jobs:
		var widget:=_job_offer(e,false)
		if not widget.is_empty():live[e.id]=widget
	if not live.is_empty():_track_rush(live)
	if jobs.is_empty(): _txt(_main,"На сегодня заказов нет. Проверьте предложения на следующий игровой день.",17,MUTED)

func _job_offer(d:Dictionary,review:bool) -> Dictionary:
	var urgent:bool=d.get("rush",false)
	var c:=_card(_main,Color("#433360") if review or urgent else TILE)
	var row:=_row(c,9)
	_art(row,"jobs",Vector2(52,52))
	var copy:=_col(row,3);copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var badge:="ПОДТВЕРЖДЕНИЕ ЗАКАЗА" if review else "КОНТРАКТ НА МОНТАЖ"
	if urgent:badge="СРОЧНЫЙ ЗАКАЗ · ПОВЫШЕННАЯ ОПЛАТА"
	_caption(copy,badge,GOLD if review or urgent else MINT)
	_bold(_txt(copy,str(d.get("name","Заказ")),22))
	_txt(c,str(d.get("description","")),17,MUTED)
	var price:=_txt(c,_job_price(d),18,MINT)
	if urgent:
		var timing:=_txt(c,"",16,GOLD)
		var status:=_txt(c,"",16,MUTED)
		var h:=_row(c,8)
		var button:Button
		if review:
			_button(h,"Назад",_choose_job.bind(""))
			button=_button(h,"Начать заказ",_start_job.bind(str(d.id)),true)
		else:
			button=_button(h,"Условия срочного заказа",_choose_job.bind(str(d.id)))
		var widget:={"price":price,"timing":timing,"status":status,"button":button,"review":review}
		_update_rush_widget(d,widget)
		return widget
	if d.has("energy_cost"): _txt(c,"Расход энергии: %d" % int(d.energy_cost),16,MUTED)
	if review:
		_txt(c,"Начав заказ, вы займёте рабочий стол. Игровое время будет идти быстрее.",17,MUTED)
		var h:=_row(c,8)
		_button(h,"Назад",_choose_job.bind(""))
		_button(h,"Начать заказ",_start_job.bind(str(d.get("id",""))),true)
	elif d.get("done",false): _txt(c,"Заказ уже сдан",17,MUTED)
	elif not d.get("available",false): _txt(c,"Пока недоступно: проверьте требуемый уровень монтажа.",17,MUTED)
	else: _button(c,"Условия заказа",_choose_job.bind(str(d.get("id",""))))
	return {}

func _job_price(d:Dictionary) -> String:
	return "%s ₽   ·   %d игр. мин.   ·   Монтаж: ур. %d" % [_num(int(d.get("pay",0))),int(d.get("minutes",0)),int(d.get("level",1))]

func _update_rush_widget(d:Dictionary,w:Dictionary) -> void:
	w.price.text=_job_price(d)
	var due:String=life.format_clock(int(d.deadline))
	var finish:String=life.format_clock(int(d.finish_at))
	w.timing.text="Сдать до %s   ·   Расход энергии: ≈ %d" % [due,int(d.energy_cost)]
	match str(d.status):
		"open":
			w.status.text="Свой ролик подождёт до %s: это время займёт заказ." % finish if w.review else "Если начать сейчас, монтаж закончится к %s." % finish
		"upcoming":w.status.text="Можно взять с %s." % life.format_clock(int(d.opens_at))
		"expired":w.status.text="Срок прошёл. Штрафа нет."
		"late":w.status.text="До срока уже не успеть. Штрафа за пропуск нет."
		"level":w.status.text="Нужен уровень монтажа %d." % int(d.level)
		"busy":w.status.text="Сначала закончи текущее действие."
		"done":w.status.text="Заказ уже сдан."
	w.button.disabled=not d.available

func _track_rush(live:Dictionary) -> void:
	# The timer is owned by this page. Keep visible quotes live without
	# rebuilding controls/scroll position on every minute or affecting other tabs.
	var timer:=Timer.new()
	_main.add_child(timer)
	var day:int=life.day()
	timer.timeout.connect(func():
		if not visible or _page!="jobs":return
		if life.day()!=day:
			_content(false)
			return
		for d in channel.jobs():
			if live.has(d.id):_update_rush_widget(d,live[d.id]))
	timer.start(.50)

func _choose_job(id:String) -> void:
	_job_id=id;_notice="";_content()

func _start_job(id:String) -> void:
	var r:Dictionary=channel.start_job(id)
	if r.get("ok",false):
		_job_id=""
		var w:Dictionary=channel.summary().get("work",{})
		action_played.emit("job",maxi(0,int(w.get("end",0))-int(w.get("start",0))))
	_result(r,false);_content()

func _channel_identity(info: Dictionary) -> void:
	var card := _card(_main,Color("#3b2d57"),12)
	card.name="ChannelIdentity"
	var lead := _row(card,8)
	_art(lead,"audience",Vector2(42,44))
	var words := _col(lead,2)
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_caption(words,"ХАРАКТЕР КАНАЛА")
	var label := String(info.get("name",""))
	var used := int(info.get("sample",0))
	if label.is_empty():
		label="Тематика ещё складывается" if used<2 else "Разные темы"
	_bold(_txt(words,label,23))
	if used==0:
		_txt(card,"Серии возвращают зрителей, а новые и трендовые темы приводят других. Начните с любой темы.",17,MUTED)
		return
	var history: Array = info.get("topics",[])
	var title := "Последние выпуски: " + " · ".join(history)
	if int(info.get("count",0))>0:
		title="Ведущая тема: %d из %d недавних выпусков. " % [int(info.count),used] + title
	_txt(card,title,16,MUTED)
	var latest: Dictionary = info.get("latest",{})
	if not bool(latest.get("tracked",false)):
		_txt(card,"Разделение аудитории появится со следующего выпуска.",16,MUTED)
		return
	_caption(card,"ЗРИТЕЛИ ПОСЛЕДНЕГО ВЫПУСКА",MUTED)
	var cohorts := _row(card,7)
	_metric(cohorts,"Новые зрители",_num(int(latest.get("new",0))),"views")
	_metric(cohorts,"Вернулись",_num(int(latest.get("returning",0))),"audience")
	_txt(card,String(latest.get("reason","")),17,MINT)

func _live_audience(info: Dictionary, available: bool) -> void:
	var card := _card(_main,Color("#42315f"),13)
	card.name="LiveAudienceCard"
	var heading := _row(card,9)
	_art(heading,"notification",Vector2(40,40))
	var words := _col(heading,2)
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_caption(words,"КОММЕНТАРИИ ЗРИТЕЛЕЙ")
	_bold(_txt(words,"Что заметили зрители",22))
	var posts: Array=info.get("posts",[])
	if posts.is_empty():
		_txt(card,"Именные комментарии появятся, когда новые ролики соберут отклики.",17,MUTED)
		return
	var requests: Array=info.get("requests",[])
	if not requests.is_empty():
		var proposal: Dictionary=requests[0]
		var callout := _card(card,Color("#503e6b"),11)
		_caption(callout,"ПРОСЬБА ОТ ЗРИТЕЛЯ",GOLD)
		_bold(_txt(callout,String(proposal.get("name","")),21))
		_txt(callout,"%s: «%s»"%[proposal.get("author",""),proposal.get("ask","")],16,SOFT)
		var accept := _button(callout,"Снять по просьбе",_accept_viewer_request.bind(String(proposal.get("id",""))),true)
		accept.name="ViewerRequest"
		accept.disabled=not available
		if not available:
			_txt(callout,"Закончите текущую работу и опубликуйте открытый черновик, если он есть.",15,MUTED)
	for item in posts:
		var post: Dictionary=item
		var bubble := _card(card,TILE,10)
		var name_row := _row(bubble,6)
		var by := _bold(_txt(name_row,String(post.get("author","")),17,MINT))
		by.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_txt(bubble,"К ролику «%s»"%String(post.get("video_title","")),15,MUTED)
		_txt(bubble,String(post.get("text","")),17,SOFT)

func _accept_viewer_request(id: String) -> void:
	var result: Dictionary=channel.start_viewer_request(id)
	if bool(result.get("ok",false)):
		_page="create"; _mode=""; _topic=""; _effort=1
	_result(result,false)
	_content()

func _analytics(s:Dictionary) -> void:
	set_meta("shown_views",int(s.get("views",0)))
	_heading("Канал / статистика",str(s.get("name","")) if str(s.get("name",""))!="" else "Аналитика", "Опубликованные ролики продолжают собирать просмотры с течением игрового времени.")
	var r:=_row(_main,7)
	_metric(r,"Просмотры",_num(int(s.get("views",0))),"views")
	_metric(r,"Подписчики",_num(int(s.get("subscribers",0))),"audience")
	_metric(r,"Доход",_num(int(s.get("income",0)))+" ₽","cash")
	var res:=_row(_main,7)
	_metric(res,"Отметки «Нравится»",_num(int(s.get("likes",0))))
	_metric(res,"Комментарии",_num(int(s.get("comments",0))))
	_channel_identity(s.get("audience",{}))
	_live_audience(s.get("live_audience",{}), (s.get("draft",{}) as Dictionary).is_empty() and not life.is_busy())
	var vids:Array=s.get("publications",[])
	var analytics:=_card(_main,Color("#3b2d57"),12)
	_caption(analytics,"ОХВАТ КАНАЛА")
	_bold(_txt(analytics,"Просмотры по роликам",21))
	if vids.is_empty():
		_txt(analytics,"Здесь появятся данные после первой публикации.",17,MUTED)
	else:
		var high:=1
		var count:=mini(5,vids.size())
		for i in count: high=maxi(high,int(vids[i].get("views",0)))
		for i in count:
			var video:Dictionary=vids[i]
			var rr:=_row(analytics,7)
			var title:=_txt(rr,str(video.get("title","Без названия")),15,SOFT,false)
			title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			title.custom_minimum_size.x=110;title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var track:=_row(rr,1);track.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			_timing_bar(track,"",float(video.get("views",0))/high,i==0)
			var views:=_bold(_txt(rr,_num(int(video.get("views",0))),16,MINT,false))
			views.custom_minimum_size.x=40;views.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var skills:=_card(_main);_bold(_txt(skills,"Навыки автора",21))
	for e in channel.skill_info():
		var rr:=_row(skills,10)
		var v:=_txt(rr,"%s · ур. %d" % [str(e.get("name","")),int(e.get("level",1))],18);v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_txt(rr,"%d / %d опыта" % [int(e.get("xp",0)),int(e.get("next",1))],16,MINT,false)
	_bold(_txt(_main,"Библиотека роликов · %d" % vids.size(),22))
	if vids.is_empty(): _txt(_main,"После публикации здесь появится ролик с его обложкой и результатами.",17,MUTED);return
	var covers:Array=channel.covers()
	_stats_page=clampi(_stats_page,0,maxi(0,ceili(vids.size()/6.0)-1))
	for j in range(_stats_page*6,mini(vids.size(),(_stats_page+1)*6)):
		var e:Dictionary=vids[j]
		var c:=_card(_main);var row:=_row(c,10);var arr:=_col(row);arr.custom_minimum_size.x=96
		var art:Dictionary={};var which:=0
		for i in range(covers.size()):
			if str(covers[i].get("id",""))==str(e.get("cover","")): art=covers[i];which=i;break
		_cover(arr,art,which,54)
		var desc:=_col(row);desc.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_txt(desc,str(e.get("title","Без названия")),21)
		var time:=int(e.get("published_at",0))
		_txt(desc,"%s   ·   День %d, %02d:%02d" % [str(e.get("topic_name","")),1+int(time/1440),(time%1440)/60,time%60],16,MUTED)
		_txt(c,"%s просмотров   ·   %s лайков   ·   %s комментариев" % [_num(int(e.get("views",0))),_num(int(e.get("likes",0))),_num(int(e.get("comments",0)))],17)
		_txt(c,"Подписчики: +%s   ·   Доход: %s ₽" % [_num(int(e.get("subscribers",0))),_num(int(e.get("income",0)))],16,MINT)

		var samples:Array=e.get("comment_samples",[])
		if not samples.is_empty(): _txt(c,"Последний комментарий: «%s»" % str(samples.back()),16,MUTED)
	if vids.size()>6:
		var pager:=_row(_main,8)
		if _stats_page>0: _button(pager,"Новее",_show_stats_page.bind(_stats_page-1))
		if (_stats_page+1)*6<vids.size(): _button(pager,"Старее",_show_stats_page.bind(_stats_page+1))

func _show_stats_page(which:int) -> void:
	_stats_page=which
	_content(false)

func _equipment() -> void:
	_heading("Система / оборудование","Мой компьютер","Здесь показана установленная техника. Покупки и улучшения доступны в магазине электроники на смартфоне.")
	for key in life.GEAR:
		var spec:Dictionary=life.GEAR[key]
		var tier:=int(life.s.get("gear",{}).get(key,0));var tier_txt:=""
		var names:Variant=spec.get("tiers",[])
		if names is Array and names.size()>tier:
			var part:Variant=names[tier]
			tier_txt=str(part.get("name","")) if part is Dictionary else str(part)
		var c:=_card(_main,TILE,10)
		var r:=_row(c,8)
		_art(r,"gear" if key in ["cpu","gpu","ram"] else "settings",Vector2(38,38))
		var a:=_bold(_txt(r,str(spec.get("name",key)),20));a.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		a.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var tag:="Не установлен" if tier==0 else "Установлен"
		_chip(r,tag if key=="tripod" else "Ур. %d" % (tier+1),GOLD if key=="tripod" and tier==0 else MINT)
		if tier_txt!="": _txt(c,tier_txt,17,MUTED)
		_txt(c,str(spec.get("effect","")),16,MUTED)
