extends Control
## Opening the mirror never changes One. Only the checked/accepted haircut is
## written into the career appearance. Preview dies when the panel closes.
signal dismissed
const Portrait=preload("res://career/mirror_portrait.gd")
const MirrorTheme=preload("res://career/home_skin.gd")
const DYES=["Родной оттенок","Чёрный графит","Тёмный каштан","Медный","Янтарный","Пшеничный","Жемчужный","Пыльная роза","Сливовый"]
const CHIPS=["795348","28232a","633e37","ab633f","db945e","e3bf92","dfd3d8","bc6b85","736092"]
const ROSE=Color("#eebbb7")
var game
var panel:PanelContainer
var photo:VBoxContainer
var portrait
var style_buttons:Array[Button]=[]
var dye_buttons:Array[Button]=[]
var color_name:Label
var status:Label
var accept:Button
var pick_style:=0
var pick_hue:=0

func setup(owner):
 game=owner
 name="MirrorSalon"
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_STOP
 hide()
 var veil:=ColorRect.new();veil.color=Color("#121624c7");veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel=PanelContainer.new();add_child(panel)
 panel.add_theme_stylebox_override("panel",MirrorTheme.surface(Color("#252330"),Color("#978789"),24,20.0,1,11))
 var shell:=VBoxContainer.new();shell.add_theme_constant_override("separation",10);panel.add_child(shell)
 shell.add_child(MirrorTheme.label("АТЕЛЬЕ   /   КВАРТИРА",13,ROSE))
 shell.add_child(MirrorTheme.label("У зеркала",32))
 var columns:=HBoxContainer.new();columns.add_theme_constant_override("separation",22)
 columns.size_flags_vertical=Control.SIZE_EXPAND_FILL;shell.add_child(columns)
 var left:=VBoxContainer.new();left.add_theme_constant_override("separation",6)
 left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;left.size_flags_stretch_ratio=.84;columns.add_child(left)
 var frame:=PanelContainer.new();frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
 frame.add_theme_stylebox_override("panel",MirrorTheme.surface(Color("#3a3541"),Color("#a9918e"),12,4.,1));left.add_child(frame)
 photo=VBoxContainer.new();frame.add_child(photo)
 var orbit:=HBoxContainer.new();orbit.alignment=BoxContainer.ALIGNMENT_CENTER;left.add_child(orbit)
 var prev=_button(orbit,"MirrorTurnLeft","‹",func():_turn(-1),"ghost");prev.tooltip_text="Повернуть влево";prev.accessibility_name=prev.tooltip_text
 prev.custom_minimum_size=Vector2(54,48);prev.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 var lbl:=MirrorTheme.label("Обзор",15,MirrorTheme.MUTED);lbl.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;lbl.custom_minimum_size.x=96;orbit.add_child(lbl)
 var nxt=_button(orbit,"MirrorTurnRight","›",func():_turn(1),"ghost");nxt.tooltip_text="Повернуть вправо";nxt.accessibility_name=nxt.tooltip_text
 nxt.custom_minimum_size=Vector2(54,48);nxt.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 var right:=VBoxContainer.new();right.size_flags_horizontal=Control.SIZE_EXPAND_FILL;right.add_theme_constant_override("separation",8);columns.add_child(right)
 right.add_child(MirrorTheme.label("Причёска",22))
 var styles:=GridContainer.new();styles.columns=3;styles.add_theme_constant_override("h_separation",6);styles.add_theme_constant_override("v_separation",6);right.add_child(styles)
 for i in game.stage.styles.NAMES.size():
  var b=_button(styles,"MirrorStyle%d"%i,game.stage.styles.NAMES[i],_choose_style.bind(i),"raised")
  b.custom_minimum_size=Vector2(95,46);b.toggle_mode=true;style_buttons.append(b)
 MirrorTheme.rule(right,Color("#655665"))
 right.add_child(MirrorTheme.label("Цвет волос",22))
 var colors:=GridContainer.new();colors.columns=5;colors.add_theme_constant_override("h_separation",8);colors.add_theme_constant_override("v_separation",6);right.add_child(colors)
 for i in game.stage.hairs.size():
  var b:=Button.new();b.name="MirrorHue%d"%i;b.custom_minimum_size=Vector2(49,44)
  b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.tooltip_text=DYES[i];b.accessibility_name=DYES[i]
  colors.add_child(b);b.pressed.connect(_choose_hue.bind(i));dye_buttons.append(b)
 color_name=MirrorTheme.label("",17,MirrorTheme.INK);right.add_child(color_name)
 status=MirrorTheme.label("",15,ROSE);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right.add_child(status)
 var spacer:=Control.new();spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL;right.add_child(spacer)
 var actions:=HBoxContainer.new();actions.add_theme_constant_override("separation",9);right.add_child(actions)
 _button(actions,"MirrorCancel","Отмена",cancel,"ghost")
 accept=_button(actions,"MirrorApply","Сохранить",apply_choice,"primary")
 resized.connect(_layout)
 _layout()

func _layout():
 if not is_instance_valid(panel):return
 var gutter:Vector2=game.roam.hud.gutter() if is_instance_valid(game.roam) else Vector2.ZERO
 var available:=size-2.*gutter-Vector2(34,28)
 panel.size=Vector2(minf(880.,available.x),minf(548.,available.y))
 panel.position=(size-panel.size)*.5

func _button(container:Container,id:String,copy:String,callback:Callable,kind:String)->Button:
 var b:=Button.new();b.name=id;b.text=copy;MirrorTheme.button(b,kind);b.focus_mode=Control.FOCUS_ALL
 container.add_child(b);b.pressed.connect(callback);return b

func open()->void:
 if visible or not game.is_created():return
 pick_style=int(game.stage.state.hair);pick_hue=int(game.stage.state.hue)
 show();_layout()
 portrait=Portrait.new();photo.add_child(portrait)
 if not portrait.setup_mirror(game.stage):
  status.text="Не удалось показать причёску. Закрой зеркало и попробуй снова."
  accept.disabled=true;return
 status.text="";_refresh()

func _choose_style(i:int):
 if visible and portrait and portrait.choose(i,pick_hue):
  pick_style=i;_refresh()
func _choose_hue(i:int):
 if visible and portrait and portrait.choose(pick_style,i):
  pick_hue=i;_refresh()
func _turn(step:int):
 if visible and portrait:portrait.turn(step)

func _refresh():
 for i in style_buttons.size():
  var b=style_buttons[i]
  MirrorTheme.button(b,"selected" if i==pick_style else "raised");b.focus_mode=Control.FOCUS_ALL
  b.set_pressed_no_signal(i==pick_style)
 for i in dye_buttons.size():
  var b=dye_buttons[i]
  var ink:=Color(CHIPS[i])
  for state in ["normal","hover","pressed","hover_pressed","focus"]:
   var chosen:bool=i==pick_hue
   var edge:Color=MirrorTheme.MINT if chosen else (MirrorTheme.INK if state!="normal" else Color("#81747e"))
   b.add_theme_stylebox_override(state,MirrorTheme.surface(ink,edge,15,2.,3 if chosen else 1))
   b.add_theme_color_override("font_color",Color("#291e25") if ink.get_luminance()>.47 else Color.WHITE)
  b.text="✓" if i==pick_hue else "";b.accessibility_name=DYES[i]+(" (выбран)" if i==pick_hue else "")
 color_name.text=DYES[pick_hue]
 status.text="";accept.disabled=false

func cancel()->void:
 if visible:_close()

func apply_choice()->void:
 if not visible or not portrait or not is_instance_valid(portrait.hair) or portrait.styles.current!=pick_style:return
 if game.stage.state.hair==pick_style and game.stage.state.hue==pick_hue:
  _close();return
 var profile:Dictionary=game.life.s.profile
 var had_key:=profile.has("appearance")
 var previous:Variant=profile.get("appearance",{})
 if not previous is Dictionary:
  status.text="Образ не сохранён. Проверь сохранение карьеры.";return
 var styled:Dictionary=previous.duplicate(true)
 styled.hair=pick_style;styled.hue=pick_hue
 profile.appearance=styled
 if not game.life.save_game():
  if had_key:profile.appearance=previous
  else:profile.erase("appearance")
  status.text="Не удалось сохранить. Освободи место и попробуй ещё раз.";return
 var stage=game.stage
 stage.state.hair=pick_style;stage.state.hue=pick_hue
 stage.styles.select(pick_style)
 stage.hair_motion.configure(stage.state,bool(stage.state.get("pinkcozy",false)) and not stage.kittydreams.is_active(stage) and not stage.towel_visible)
 stage.styles.material.set_shader_parameter("tint",Color(stage.hairs[pick_hue]))
 _close()

func _close():
 hide()
 if is_instance_valid(portrait):
  portrait.retire63();photo.remove_child(portrait);portrait.queue_free()
 portrait=null
 dismissed.emit()
