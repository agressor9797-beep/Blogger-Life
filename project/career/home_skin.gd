extends RefCounted
## Low-cost presentation for in-world household menus; no gameplay state.

const INK := Color("fff4dd")
const MUTED := Color("c9b9e8")
const PLUM := Color("211e34")
const WELL := Color("2a2446")
const RAISED := Color("3b3257")
const EDGE := Color("7563aa")
const DARK := Color("211a37")
const MINT := Color("8df4dc")
const LAVENDER := Color("b18cf4")
const GOLD := Color("f6ce99")

static func surface(color:Color, edge:Color, radius:int, pad:float=0.0, border:int=1, shadow:int=0)->StyleBoxFlat:
 var s:=StyleBoxFlat.new()
 s.bg_color=color
 s.border_color=edge
 s.set_corner_radius_all(radius)
 s.set_border_width_all(border)
 for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
  s.set_content_margin(side,pad)
 s.shadow_color=Color("#100b20a8")
 s.shadow_size=shadow
 s.shadow_offset=Vector2(0,4)
 return s

static func label(copy:String, points:int, color:Color=INK)->Label:
 var l:=Label.new()
 l.text=copy
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.add_theme_color_override("font_color",color)
 l.add_theme_font_size_override("font_size",points)
 return l

static func header(parent:Container, icon:Texture2D, eyebrow:String, title:String, sub:String, accent:Color=GOLD):
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",14)
 parent.add_child(row)
 var crest:=TextureRect.new()
 crest.texture=icon
 crest.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 crest.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 crest.custom_minimum_size=Vector2(62,62)
 crest.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 crest.mouse_filter=Control.MOUSE_FILTER_IGNORE
 row.add_child(crest)
 var type:=VBoxContainer.new()
 type.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 type.add_theme_constant_override("separation",0)
 row.add_child(type)
 type.add_child(label(eyebrow,13,accent))
 type.add_child(label(title,32))
 var deck:=label(sub,16,MUTED)
 deck.clip_text=true
 type.add_child(deck)

static func rule(parent:Container, color:Color=EDGE):
 var line:=HSeparator.new()
 var tone:=StyleBoxLine.new()
 tone.color=Color(color,0.65)
 tone.thickness=1
 line.add_theme_stylebox_override("separator",tone)
 parent.add_child(line)

static func button(b:Button, style:String="raised", side:bool=false):
 var base:=WELL
 var glow:=EDGE
 var ink:=INK
 var over:=RAISED
 var down:=Color("48406d")
 match style:
  "primary":
   base=MINT;glow=Color("bef9e5");ink=DARK
   over=Color("b1fae8");down=Color("6fe0c6")
  "ghost":
   base=PLUM;glow=Color("604e83");ink=MUTED
  "tinted":
   base=Color("43385f");glow=LAVENDER
  "selected":
   base=Color("33364b");glow=MINT;ink=MINT
 b.focus_mode=Control.FOCUS_NONE
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 b.custom_minimum_size.y=50
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_size_override("font_size",18)
 b.add_theme_constant_override("h_separation",11)
 b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 if side:b.alignment=HORIZONTAL_ALIGNMENT_LEFT
 for state in ["normal","hover","pressed","hover_pressed","focus"]:
  var bg:=base if state=="normal" else (over if state in ["hover","focus"] else down)
  var box:=surface(bg,glow,15,12.0)
  box.content_margin_top=3.0
  box.content_margin_bottom=3.0
  b.add_theme_stylebox_override(state,box)
 for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
  b.add_theme_color_override(key,ink)

static func scroll(scroller:ScrollContainer):
 scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroller.get_v_scroll_bar().custom_minimum_size.x=11
 var bar:=scroller.get_v_scroll_bar()
 bar.add_theme_stylebox_override("scroll",surface(PLUM,PLUM,5,4.0,0))
 bar.add_theme_stylebox_override("scroll_focus",surface(PLUM,PLUM,5,4.0,0))
 for state in ["grabber","grabber_highlight","grabber_pressed"]:
  bar.add_theme_stylebox_override(state,surface(EDGE if state=="grabber" else LAVENDER,LAVENDER,6,3.0,0))

static func reveal(c:Control):
 c.modulate.a=0.0
 c.create_tween().tween_property(c,"modulate:a",1.0,0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static func confirmation(d:ConfirmationDialog):
 var theme:=Theme.new()
 theme.set_stylebox("panel","AcceptDialog",surface(PLUM,EDGE,19,15.0,1,6))
 theme.set_color("title_color","Window",INK)
 theme.set_color("title_outline_modulate","Window",PLUM)
 theme.set_font_size("title_font_size","Window",17)
 theme.set_color("font_color","Label",INK)
 theme.set_font_size("font_size","Label",17)
 d.theme=theme
 for b:Button in [d.get_ok_button(),d.get_cancel_button()]:
  var initial_focus:=b.focus_mode
  button(b,"primary" if b==d.get_ok_button() else "ghost")
  b.focus_mode=initial_focus
