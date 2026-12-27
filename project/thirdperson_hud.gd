extends Control
signal orbit(delta:Vector2)
signal zoom(delta:float)
signal attention(point:Vector2)
var attention_tap=preload("res://attention_tap.gd").new()
signal leave
signal interact
signal toggle_daylight
signal open_graphics
signal open_diagnostics
signal open_phone
signal open_game_menu
signal controls_closed
var desktop:=preload("res://desktop92.gd").enabled()
var career_mode=false
var has_game_menu=false
var game_menu_button:Button
var phone_button=Button.new()
var career_unread_messages:=0
var stats=Label.new()
var career_toast=Label.new()
var action_caption=""
var stick=Vector2.ZERO
var move_id=-1
var view_id=-1
var buttons_held={}
var anchor=Vector2.ZERO
var mouse_view=false
var exit_button=Button.new()
var light_button=Button.new()
var action_button=Button.new()
var title=Label.new()
var hint=Label.new()
var assist=Label.new()
var bean=Color("82ebc9")
var panel_ink=Color("112429e5")
var touch_radius=66.
var faded=0.
var action_near=false
var desk_is_lit=false
var desk_initialized=false
var graphics_button=Button.new()
var diagnostics_button=Button.new()
var modal_input=false
var bed_pause_only:=false
var evening=false
var _period54:=0
var profile = preload("res://touch_profile53.gd").new()
var controls_button := Button.new()
var controls_panel: Control
var knob := Vector2.ZERO
var last_view := Vector2.ZERO
var mouse_view_button := 0
var title_box: StyleBoxFlat
var hud_skin57: RefCounted


func style(bg:Color,line:Color,width:int=1)->StyleBoxFlat:
 var s=StyleBoxFlat.new()
 s.bg_color=bg;s.border_color=line;s.set_border_width_all(width)
 s.set_corner_radius_all(16);s.content_margin_left=15;s.content_margin_right=15
 return s

func badge(b:Button,caption:String,active=false):
 add_child(b);b.text=caption;b.focus_mode=Control.FOCUS_NONE;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 b.add_theme_font_size_override("font_size",19)
 b.add_theme_color_override("font_color",Color("122922") if active else Color("f1f8f6"))
 b.add_theme_color_override("font_hover_color",Color("122922") if active else Color.WHITE)
 b.add_theme_color_override("font_pressed_color",Color("132a23") if active else Color.WHITE)
 b.add_theme_stylebox_override("normal",style(bean if active else panel_ink,Color("65a895")))
 b.add_theme_stylebox_override("hover",style(Color("a1f4d8") if active else Color("25403e"),bean))
 b.add_theme_stylebox_override("pressed",style(Color("68cdad") if active else Color("27433e"),bean,2))

func tag(l:Label,sz:int,color:Color):
 add_child(l);l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.add_theme_color_override("font_color",color);l.add_theme_font_size_override("font_size",sz)
 l.add_theme_constant_override("outline_size",3);l.add_theme_color_override("font_outline_color",Color("132226ca"))
func _ready():
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
 profile.load_profile()
 title_box=style(Color("102226cf"),Color("526e67a0"))
 badge(controls_button,"Управление")
 controls_button.name="TouchControls"
 controls_button.pressed.connect(open_controls)
 badge(exit_button,"В редактор")
 badge(light_button,"Включить вечер")
 badge(graphics_button,"Графика")
 graphics_button.name="GraphicsSettings";graphics_button.hide()
 badge(diagnostics_button,"Диагностика")
 diagnostics_button.name="Diagnostics50";diagnostics_button.hide()
 badge(action_button,"Включить свет",true)
 exit_button.name="ExitApartment";action_button.name="DeskAction";light_button.name="TimeOfDay"
 exit_button.pressed.connect(func():leave.emit())
 light_button.pressed.connect(func():toggle_daylight.emit())
 graphics_button.pressed.connect(func():open_graphics.emit())
 diagnostics_button.pressed.connect(func():open_diagnostics.emit())
 action_button.pressed.connect(func():interact.emit())
 action_button.hide()
 tag(title,21,Color("eff9f7"));title.text="АТЕЛЬЕ  /  КВАРТИРА"
 tag(hint,16,Color("cbe4de"));hint.text="День  ·  Свободное движение"
 tag(assist,15,Color("e3f3ee"));assist.text="Обзор: тяни справа" if DisplayServer.is_touchscreen_available() else "WASD · Мышь — обзор"
 resized.connect(layout)
 layout()
func enable_career(menu_enabled:bool=false):
 career_mode=true
 has_game_menu=menu_enabled
 if has_game_menu:
  controls_button.hide();graphics_button.hide()
  game_menu_button=Button.new();badge(game_menu_button,"☰  Меню")
  game_menu_button.name="GameMenu"
  game_menu_button.pressed.connect(func():open_game_menu.emit())
 exit_button.hide();light_button.hide() # retain explicit diagnostics opt-in
 badge(phone_button,"Смартфон",true);phone_button.name="CareerPhone"
 phone_button.pressed.connect(func():open_phone.emit())
 tag(stats,17,Color("f1f8f6"))
 tag(career_toast,16,Color("b8f5e1"));career_toast.hide()
 career_toast.add_theme_stylebox_override("normal",style(Color("102226ec"),Color("526e67")))
 stats.add_theme_stylebox_override("normal",style(Color("102226e5"),Color("526e67")))
 title.text="АТЕЛЬЕ  /  БУДНИ БЛОГЕРА"
 assist.hide()
 if has_game_menu:
  hud_skin57=preload("res://career/hud57_skin.gd").new()
  hud_skin57.attach(self)
 layout()
func career_context(caption:String):
 var changed: bool = action_caption != caption
 action_caption=caption
 action_button.visible=caption!=""
 action_button.text=caption
 if hud_skin57!=null and changed:
  action_button.tooltip_text=caption
  hud_skin57.layout_context(self)
  queue_redraw()
func career_messages(unread:int):
 unread=maxi(0,unread)
 if career_unread_messages==unread:return
 career_unread_messages=unread
 if hud_skin57!=null:queue_redraw()
func career_notice(message:String):
 career_toast.text="  "+message.substr(0,100)+"  "
 career_toast.visible=not message.is_empty()
 if hud_skin57!=null:queue_redraw()
func career_status(line:String,clock_line:String):
 stats.text=line
 hint.text=clock_line
func career_snapshot(clock_text:String,day_index:int,period:String,cash:int,satiety:int,energy:int,subscribers:int,activity:String,hygiene:int=90):
 if hud_skin57!=null and hud_skin57.snapshot(clock_text,day_index,period,cash,satiety,energy,subscribers,activity,hygiene):queue_redraw()

# Drawing and touch hit testing use the same inset in one frame.
var _inset_frame:=-1
var _inset_size:=Vector2.ZERO
var _inset:=Vector2.ZERO
func gutter()->Vector2:
 if OS.get_name()!="Android":return Vector2.ZERO
 var frame:=Engine.get_process_frames()
 if frame!=_inset_frame or size!=_inset_size:
  _inset_frame=frame
  _inset_size=size
  _inset=_read_gutter()
 return _inset
func _read_gutter()->Vector2:
 # The project expands the design viewport on wider displays. Map native
 # cutout insets to canvas coordinates (fullscreen, landscape).
 var safe=DisplayServer.get_display_safe_area()
 var full=DisplayServer.screen_get_size()
 if OS.get_name()=="Android" and full.x>0 and full.y>0 and safe.size.x>0:
  var left=float(maxi(safe.position.x,full.x-safe.end.x))*size.x/full.x
  var margin=float(maxi(safe.position.y,full.y-safe.end.y))*size.y/full.y
  return Vector2(clampf(left,0.,size.x*.16),clampf(margin,0.,size.y*.12))
 return Vector2.ZERO
func stick_center()->Vector2:
 var g:=gutter()
 return Vector2(114.,size.y-104.)+Vector2(g.x,-g.y)
func layout():
 var g=gutter()
 exit_button.size=Vector2(146,56);exit_button.position=Vector2(size.x-166-g.x,16+g.y)
 graphics_button.size=Vector2(140,56);graphics_button.position=Vector2(size.x-532-g.x,16+g.y)
 diagnostics_button.size=Vector2(161,56);diagnostics_button.position=Vector2(size.x-707-g.x,16+g.y)
 light_button.size=Vector2(202,56);light_button.position=Vector2(size.x-380-g.x,16+g.y)
 action_button.size=Vector2(223,60);action_button.position=Vector2(size.x-249-g.x,size.y-112-g.y)
 controls_button.size=Vector2(172,50);controls_button.position=Vector2(23,93)+g
 title.position=Vector2(28,16)+g;hint.position=Vector2(28,47)+g
 assist.size=Vector2(210,30);assist.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 assist.position=Vector2(size.x-238-g.x,size.y-46-g.y)
 if career_mode:
  graphics_button.position.x=size.x-322-g.x
  phone_button.size=Vector2(146,56);phone_button.position=Vector2(size.x-166-g.x,16+g.y)
  stats.position=Vector2(23,88 if has_game_menu else 155)+g
  career_toast.position=stats.position+Vector2(0,39)
  if has_game_menu and is_instance_valid(game_menu_button):
   game_menu_button.size=Vector2(140,56);game_menu_button.position=Vector2(size.x-322-g.x,16+g.y)
 if hud_skin57!=null:hud_skin57.layout(self,g)
 queue_redraw()
func _draw():
 if not is_inside_tree():return
 if hud_skin57!=null:
  hud_skin57.paint(self)
  return
 var g=gutter()
 draw_style_box(title_box,Rect2(16+g.x,12+g.y,310,70))
 if desktop and move_id<0:return
 var c=anchor if move_id>=0 else stick_center()
 draw_circle(c,touch_radius,Color("10242699"),true,-1.,true)
 draw_arc(c,touch_radius,0.,TAU,64,Color("a8dccebc"),2.,true)
 draw_circle(c+knob*(touch_radius-17.),24.,Color("b0efdbb8"),true,-1.,true)
 draw_arc(c+knob*(touch_radius-17.),24.,0.,TAU,40,Color("e0fff3aa"),1.5,true)
func set_desk(near:bool,lit:bool):
 if career_mode:return
 if desk_initialized and near==action_near and lit==desk_is_lit:return
 desk_initialized=true;desk_is_lit=lit
 action_button.visible=near
 action_button.text="Выключить свет" if lit else "Включить свет"
 hint.text=("Рабочий стол  ·  Свет включён" if lit else "Рабочий стол  ·  Свет выключен") if near else ["День","Закат","Вечер"][_period54]+"  ·  Свободное движение"
 action_near=near
func set_daylight(is_evening:bool):
 set_period54(2 if is_evening else 0)

func set_period54(period: int):
 _period54=clampi(period,0,2)
 evening=_period54==2
 light_button.text=["Включить закат","Включить вечер","Включить день"][_period54]
 if not action_near and not career_mode:hint.text=["День","Закат","Вечер"][_period54]+"  ·  Свободное движение"
func clear_input():
 attention_tap.cancel()
 move_id=-1;view_id=-1;mouse_view=false;mouse_view_button=0
 buttons_held.clear();stick=Vector2.ZERO;knob=Vector2.ZERO;last_view=Vector2.ZERO
 if controls_open():controls_panel.owned.clear()
 queue_redraw()
func available_button(p:Vector2)->String:
 if controls_button.visible and controls_button.get_global_rect().has_point(p):return "controls"
 if exit_button.visible and exit_button.get_global_rect().has_point(p):return "exit"
 if light_button.visible and light_button.get_global_rect().has_point(p):return "time"
 if graphics_button.visible and graphics_button.get_global_rect().has_point(p):return "graphics"
 if diagnostics_button.visible and diagnostics_button.get_global_rect().has_point(p):return "diagnostics"
 if is_instance_valid(game_menu_button) and game_menu_button.visible and game_menu_button.get_global_rect().has_point(p):return "menu"
 if career_mode and phone_button.get_global_rect().has_point(p):return "phone"
 if action_button.visible and action_button.get_global_rect().has_point(p):return "desk"
 return ""
func controls_open()->bool:
 return is_instance_valid(controls_panel) and controls_panel.visible

func open_controls():
 if controls_open() or modal_input:return
 clear_input()
 controls_panel=preload("res://touch_panel53.gd").new()
 controls_panel.name="TouchSettings";controls_panel.profile=profile
 controls_panel.done.connect(close_controls)
 add_child(controls_panel)

func _save_controls():
 if profile.save_profile()!=OK:push_warning("Не удалось сохранить настройки управления.")

func close_controls():
 if not controls_open():return
 clear_input()
 _save_controls()
 controls_panel.hide();controls_panel.queue_free();controls_panel=null
 controls_closed.emit()

func _notification(what):
 if not is_node_ready():return
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_VISIBILITY_CHANGED]:
  clear_input()
  if controls_open():
   _save_controls()

func _can_move(p:Vector2)->bool:
 if profile.floating:return p.x<size.x*.48 and p.y>size.y*.37
 return p.distance_squared_to(stick_center())<=pow(touch_radius*1.50,2.)

func _set_stick(p:Vector2):
 var d=p-anchor
 knob=(d/touch_radius).limit_length(1.)
 stick=profile.analog(d,touch_radius)
 queue_redraw()

func _release_move():
 move_id=-1;stick=Vector2.ZERO;knob=Vector2.ZERO;queue_redraw()

func _button_action(which:String):
 match which:
  "controls":open_controls()
  "exit":leave.emit()
  "time":toggle_daylight.emit()
  "graphics":open_graphics.emit()
  "diagnostics":open_diagnostics.emit()
  "desk":interact.emit()
  "phone":open_phone.emit()
  "menu":open_game_menu.emit()

# Bedding locks normal touch/camera/context input, but the same real menu
# hitbox must remain accessible while the animation or sleep is running.
func _bed_pause_input(e:InputEvent):
 if not is_instance_valid(game_menu_button) or not game_menu_button.is_visible_in_tree():return
 var vp:=get_viewport()
 if e is InputEventScreenTouch:
  var over_menu:=game_menu_button.get_global_rect().has_point(e.position)
  if e.pressed and not e.canceled:
   if over_menu:buttons_held[e.index]="menu"
  elif buttons_held.erase(e.index) and not e.canceled and over_menu:
   open_game_menu.emit()
  vp.set_input_as_handled()
 elif e is InputEventScreenDrag:
  if not game_menu_button.get_global_rect().has_point(e.position):buttons_held.erase(e.index)
  vp.set_input_as_handled()
 elif e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:
  vp.set_input_as_handled()
 elif e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
  vp.set_input_as_handled()
  open_game_menu.emit()

func _input(e):
 if not is_visible_in_tree() or is_queued_for_deletion():return
 var vp=get_viewport()
 if controls_open():
  if e is InputEventScreenTouch or e is InputEventScreenDrag:
   vp.set_input_as_handled()
   controls_panel.handle_touch(e)
  elif e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:
   vp.set_input_as_handled()
  elif e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
   vp.set_input_as_handled();close_controls()
  return
 if bed_pause_only:
  _bed_pause_input(e)
  return
 if modal_input:return
 if e is InputEventScreenTouch:
  var id:int=e.index
  var p:Vector2=e.position
  if e.pressed and not e.canceled:
   attention_tap.cancel()
   if move_id<0 and view_id<0 and buttons_held.is_empty() and available_button(p)=="" and not _can_move(p):
    attention_tap.begin(id,p)
   # Only a fresh DOWN assigns a role. Presses from additional fingers never
   # capture an occupied role or inherit it when another finger lifts.
   if id!=move_id and id!=view_id and not buttons_held.has(id):
    var label=available_button(p)
    if label!="":
     buttons_held[id]=label
     if hud_skin57!=null:queue_redraw()
    elif move_id<0 and _can_move(p):
     move_id=id;anchor=p if profile.floating else stick_center();_set_stick(p)
    elif view_id<0 and p.x>=size.x*.48:
     view_id=id;last_view=p
  else:
   if attention_tap.finish(id,p) and not e.canceled and available_button(p)=="":attention.emit(p)
   if id==move_id:_release_move()
   elif id==view_id:view_id=-1;last_view=Vector2.ZERO
   elif buttons_held.has(id):
    var which:String=buttons_held[id];buttons_held.erase(id)
    if hud_skin57!=null:queue_redraw()
    if not e.canceled and which==available_button(p):_button_action(which)
  vp.set_input_as_handled()
 elif e is InputEventScreenDrag:
  attention_tap.moved(e.index,e.position)
  if e.index==move_id:
   _set_stick(e.position)
  elif e.index==view_id:
   # Absolute positions of this exact finger, in stretched viewport units.
   # Drag.relative can contain another event's delta after coalescing/re-entry.
   var d:Vector2=e.position-last_view
   last_view=e.position
   if d!=Vector2.ZERO:orbit.emit(d*profile.look_sensitivity)
  elif buttons_held.has(e.index) and available_button(e.position)!=buttons_held[e.index]:
   buttons_held.erase(e.index)
   if hud_skin57!=null:queue_redraw()
  vp.set_input_as_handled()
 elif e is InputEventMouse:
  if e.device==InputEvent.DEVICE_ID_EMULATION:
   vp.set_input_as_handled();return
  if e is InputEventMouseButton:
   if e.button_index==MOUSE_BUTTON_LEFT:
    if e.pressed and available_button(e.position)=="" and (desktop or not _can_move(e.position)):
     attention_tap.begin(attention_tap.MOUSE,e.position)
    elif not e.pressed and attention_tap.finish(attention_tap.MOUSE,e.position) and available_button(e.position)=="":
     attention.emit(e.position)
   if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
    if not e.pressed and mouse_view and e.button_index==mouse_view_button:
     mouse_view=false;mouse_view_button=0;vp.set_input_as_handled()
    elif e.pressed and not mouse_view and (desktop or e.position.x>=size.x*.48) and available_button(e.position)=="":
     mouse_view=true;mouse_view_button=e.button_index;vp.set_input_as_handled()
   elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    zoom.emit(-.23 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .23);vp.set_input_as_handled()
  elif e is InputEventMouseMotion:
   attention_tap.moved(attention_tap.MOUSE,e.position)
   if mouse_view:orbit.emit(e.relative*profile.look_sensitivity);vp.set_input_as_handled()
 elif e is InputEventKey and e.pressed and not e.echo:
  var key=e.physical_keycode if desktop and e.physical_keycode!=0 else e.keycode
  if desktop and (e.ctrl_pressed or e.alt_pressed or e.meta_pressed):return
  if e.keycode==KEY_ESCAPE:
   vp.set_input_as_handled()
   if has_game_menu:open_game_menu.emit()
   else:leave.emit()
  elif key==KEY_E:vp.set_input_as_handled();interact.emit()
  elif key==KEY_P and career_mode:vp.set_input_as_handled();open_phone.emit()
  elif key==KEY_T and not career_mode:vp.set_input_as_handled();toggle_daylight.emit()
