extends RefCounted

## Drawing and placement only. The HUD still owns input, buttons and signals.
## All controls are laid out in the existing 1280 × 720 landscape design space.
## Nine-slice-like capsule drawing keeps the bevels and ends crisp at any width.

const PLATE := preload("res://data/ui57/chrome/indigo.svg")
const GROOVE := preload("res://data/ui57/chrome/trough.svg")
const CORAL := preload("res://data/ui57/chrome/melon.svg")
const MINT := preload("res://data/ui57/chrome/mint.svg")
const ICE := preload("res://data/ui57/chrome/hygiene.svg")
const STICK := preload("res://data/ui57/chrome/stick.svg")
const THUMB := preload("res://data/ui57/chrome/thumb.svg")
const ART_IDS := ["weather_day","weather_night","energy","croissant","wallet","audience","settings","phone","computer","fridge","bed","closet","notification","hygiene","mirror"]
const INK := Color("#fff4dd")
const SOFT := Color("#eee5fa")
const ACCENT := Color("#8df4dc")
const CONTACT := {"Компьютер":"computer", "Холодильник":"fridge", "Кровать":"bed", "Гардероб":"closet", "Туалет":"hygiene", "Душ":"hygiene","Зеркало":"mirror"}

var clock_text := ""
var day_index := 1
var period := ""
var cash := 0
var satiety := 0
var energy := 0
var hygiene := 90
var subscribers := 0
var activity := ""
var icons: Dictionary = {}
var regular: Font
var bold: FontVariation
var shadow: StyleBoxFlat

func _init() -> void:
 regular = ThemeDB.fallback_font
 bold = FontVariation.new()
 bold.base_font = regular
 bold.variation_embolden = .75
 for id in ART_IDS:
  var path := "res://data/ui57/%s.svg" % id
  if ResourceLoader.exists(path):
   icons[id] = load(path)
 shadow = StyleBoxFlat.new()
 shadow.bg_color = Color("#17122588")
 shadow.set_corner_radius_all(64)
 shadow.shadow_color = Color("#17102457")
 shadow.shadow_size = 3
 shadow.shadow_offset = Vector2(0, 2)

func snapshot(clock_value: String, day_value: int, period_value: String, cash_value: int, satiety_value: int, energy_value: int, sub_value: int, activity_value: String, hygiene_value: int = 90) -> bool:
 hygiene_value = clampi(hygiene_value,0,100)
 if clock_value == clock_text and day_value == day_index and period_value == period and cash_value == cash and satiety_value == satiety and energy_value == energy and sub_value == subscribers and activity_value == activity and hygiene_value == hygiene:
  return false
 clock_text = clock_value
 day_index = day_value
 period = period_value
 cash = cash_value
 satiety = satiety_value
 energy = energy_value
 hygiene = hygiene_value
 subscribers = sub_value
 activity = activity_value
 return true

func attach(h) -> void:
 for label in [h.title, h.hint, h.stats]:
  label.hide()
 # Keep the actual Buttons: keyboard shortcuts, multi-touch ownership and
 # emulation rules continue through the existing input path, not through art.
 for button in [h.phone_button, h.game_menu_button, h.action_button]:
  button.self_modulate = Color(1,1,1,0)
  for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
   button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
  button.add_theme_font_size_override("font_size", 12)
  button.mouse_entered.connect(h.queue_redraw)
  button.mouse_exited.connect(h.queue_redraw)
  button.button_down.connect(h.queue_redraw)
  button.button_up.connect(h.queue_redraw)
 h.game_menu_button.tooltip_text = "Меню игры  ·  Esc" if h.desktop else "Меню игры"
 h.phone_button.tooltip_text = "Смартфон  ·  P" if h.desktop else "Смартфон"
 h.career_toast.self_modulate = Color(1,1,1,0)

func layout(h, gutter: Vector2) -> void:
 var right: float = h.size.x - gutter.x - 20.
 var bottom: float = h.size.y - gutter.y - 20.
 var top := gutter.y + 17.
 h.game_menu_button.size = Vector2(56,56)
 h.game_menu_button.position = Vector2(right - 56., top)
 h.phone_button.size = Vector2(94,94)
 h.phone_button.position = Vector2(right - 94., bottom - 94.)
 layout_context(h)

func layout_context(h) -> void:
 # Keep the existing baseline and gap from the phone; give longer Russian
 # labels room for their actual glyph widths plus the icon and edge padding.
 var caption: String = ("E   " if h.desktop else "") + h.action_button.text
 var text_width := bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
 var length := maxf(171.,ceilf(text_width)+73.)
 var phone_pos: Vector2 = h.phone_button.position
 h.action_button.size = Vector2(length,54)
 h.action_button.position = Vector2(phone_pos.x - 12. - length, phone_pos.y + 17.)

func _pill(h, rect: Rect2, texture: Texture2D, tint := Color.WHITE) -> void:
 if rect.size.x <= 0. or rect.size.y <= 0.:
  return
 var tex := texture.get_size()
 var end := minf(rect.size.x * .5, rect.size.y * .5)
 var src_cap := tex.y * .5
 var dest := Rect2(rect.position, Vector2(end, rect.size.y))
 h.draw_texture_rect_region(texture, dest, Rect2(0, 0, src_cap, tex.y), tint)
 var mid := rect.size.x - 2. * end
 if mid > .1:
  h.draw_texture_rect_region(texture, Rect2(rect.position.x+end,rect.position.y,mid,rect.size.y), Rect2(src_cap,0,tex.x-2.*src_cap,tex.y), tint)
 dest.position.x = rect.end.x - end
 h.draw_texture_rect_region(texture, dest, Rect2(tex.x-src_cap,0,src_cap,tex.y), tint)

func _plate(h, r: Rect2, tint := Color.WHITE) -> void:
 h.draw_style_box(shadow, r.grow(-1.))
 _pill(h,r,PLATE,tint)

func _icon(h, key: String, rect: Rect2) -> void:
 var tex: Texture2D = icons.get(key)
 if tex != null:
  h.draw_texture_rect(tex,rect,false)

func _text(h, text: String, x: float, y: float, width: float, px: int, font: Font, tint: Color, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> void:
 h.draw_string(font, Vector2(roundf(x),roundf(y)), text, alignment, width, px, tint)

func _number(value: int) -> String:
 var source := str(absi(value))
 var result := ""
 for i in source.length():
  if i and (source.length() - i) % 3 == 0:
   result += " "
  result += source[i]
 return ("−" if value < 0 else "") + result

func _need(h, at: Vector2, value: int, symbol: String, fill: Texture2D) -> void:
 var r := Rect2(at,Vector2(224,36))
 _plate(h,r)
 _icon(h,symbol,Rect2(at + Vector2(5,-1),Vector2(38,38)))
 var track := Rect2(at + Vector2(48,10),Vector2(134,16))
 _pill(h,track,GROOVE)
 var filled := track.grow(-1)
 filled.size.x = filled.size.x * clampf(float(value) / 100.,0.,1.)
 _pill(h,filled,fill)
 # A good night can fill the meter; keep the third digit readable.
 var full:=value>=100
 _text(h,str(value),at.x+(182. if full else 184.),at.y+25,36. if full else 31.,17 if full else 18,bold,INK,HORIZONTAL_ALIGNMENT_CENTER)

func hygiene_rect(gutter: Vector2) -> Rect2:
 # Same width as the other two needs, one third of the width is enough
 # for the ice meter because both its Russian name and value are shown.
 return Rect2(gutter + Vector2(25,190),Vector2(224,32))

func _hygiene_meter(h, r: Rect2) -> void:
 _plate(h,r)
 var at := r.position
 _icon(h,"hygiene",Rect2(at + Vector2(5,-1),Vector2(34,34)))
 _text(h,"Гигиена",at.x+39,at.y+21,69,15,bold,SOFT)
 var track := Rect2(at + Vector2(111,11),Vector2(72,10))
 _pill(h,track,GROOVE)
 var filled := track.grow(-1.)
 filled.size.x = filled.size.x * float(hygiene) / 100.
 _pill(h,filled,ICE)
 _text(h,str(hygiene),at.x+185,at.y+22,32,17,bold,INK,HORIZONTAL_ALIGNMENT_CENTER)

func _counter(h, right: float, top: float, symbol: String, value: String, minimum: float) -> float:
 var w := maxf(minimum, 62. + ceilf(bold.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x))
 var r := Rect2(right - w,top,w,52)
 _plate(h,r)
 _icon(h,symbol,Rect2(r.position+Vector2(8,5),Vector2(44,42)))
 _text(h,value,r.position.x+53,top+35,w-61.,25,bold,INK)
 return r.position.x - 8.

func _button_tint(h, button: Button, key: String) -> Color:
 if button.button_pressed or key in h.buttons_held.values():
  return Color(.85,.87,.96)
 if button.is_hovered():
  return Color(1.05,1.05,1.08)
 return Color.WHITE

func paint(h) -> void:
 var g: Vector2 = h.gutter()
 var origin := g + Vector2(23,17)
 var clock_plate := Rect2(origin,Vector2(246,76))
 _plate(h,clock_plate)
 _icon(h, "weather_night" if period=="Ночь" else "weather_day", Rect2(origin+Vector2(5,2),Vector2(75,72)))
 _text(h,clock_text,origin.x+86,origin.y+40,148,34,bold,INK)
 _text(h,"День %d · %s" % [day_index, period],origin.x+87,origin.y+63,151,17,regular,SOFT)
 _need(h,origin+Vector2(2,89),satiety,"croissant",CORAL)
 _need(h,origin+Vector2(2,131),energy,"energy",MINT)
 var hygiene_plate := hygiene_rect(g)
 _hygiene_meter(h,hygiene_plate)
 if not activity.is_empty():
  var w := minf(380.,maxf(170.,48.+regular.get_string_size(activity,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x))
  var a := Rect2(Vector2(hygiene_plate.position.x,hygiene_plate.end.y+8.),Vector2(w,34))
  _plate(h,a)
  h.draw_circle(a.position+Vector2(19,17),4.,ACCENT,true,-1.,true)
  _text(h,activity,a.position.x+32,a.position.y+23,w-40.,17,regular,SOFT)

 var gear: Rect2 = h.game_menu_button.get_rect()
 _plate(h,gear,_button_tint(h,h.game_menu_button,"menu"))
 _icon(h,"settings",gear.grow(-7.))
 var balance_right := _counter(h,gear.position.x-9,gear.position.y+2,"audience",_number(subscribers),90.)
 _counter(h,balance_right,gear.position.y+2,"wallet",_number(cash)+" ₽",124.)

 if h.desktop and h.move_id<0:
  var tip:=Rect2(g.x+23.,h.size.y-g.y-60.,276.,39.)
  _plate(h,tip)
  _text(h,"WASD",tip.position.x+14.,tip.position.y+26.,60.,17,bold,ACCENT)
  _text(h,"Ходьба",tip.position.x+80.,tip.position.y+26.,80.,16,regular,INK)
  _text(h,"P",tip.position.x+155.,tip.position.y+26.,16.,17,bold,ACCENT)
  _text(h,"Телефон",tip.position.x+177.,tip.position.y+26.,90.,16,regular,INK)
 else:
  var c: Vector2 = h.anchor if h.move_id >= 0 else h.stick_center()
  var radius: float = h.touch_radius
  h.draw_texture_rect(STICK,Rect2(c-Vector2.ONE*radius,Vector2.ONE*radius*2.),false)
  var t: Vector2 = c + h.knob * (radius-17.)
  h.draw_texture_rect(THUMB,Rect2(t-Vector2.ONE*29,Vector2.ONE*58),false)

 var phone: Rect2 = h.phone_button.get_rect()
 _plate(h,phone,_button_tint(h,h.phone_button,"phone"))
 _icon(h,"phone",phone.grow(-4.))
 if h.career_toast.visible or h.career_unread_messages>0:
  var dot := Vector2(phone.end.x-11.,phone.position.y+10.)
  h.draw_circle(dot+Vector2(0,1.5),8.,Color("#392337"),true,-1.,true)
  h.draw_circle(dot,7.,Color("#fa6873"),true,-1.,true)
  h.draw_circle(dot-Vector2(2,2),2.,Color("#ffb3a5"),true,-1.,true)
 if h.career_toast.visible:
  _notice(h,h.career_toast.text.strip_edges(),g)
 if h.action_button.visible:
  var r: Rect2 = h.action_button.get_rect()
  _plate(h,r,_button_tint(h,h.action_button,"desk"))
  var caption: String = ("E   " if h.desktop else "") + h.action_button.text
  _icon(h,str(CONTACT.get(h.action_button.text,"computer")),Rect2(r.position+Vector2(6,4),Vector2(46,46)))
  _text(h,caption,r.position.x+55,r.position.y+34,r.size.x-64,17,bold,INK)

func _notice(h, message: String, g: Vector2) -> void:
 if message.is_empty():return
 var available := maxf(250.,minf(610.,h.size.x-2.*g.x-470.))
 var width := minf(available,maxf(195.,60.+regular.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x))
 var copy_width := width-66.
 var lines := PackedStringArray([""])
 for word in message.split(" ",false):
  var index := lines.size()-1
  var candidate := word if lines[index].is_empty() else lines[index]+" "+word
  if not lines[index].is_empty() and regular.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x > copy_width:
   lines.append(word)
  else:
   lines[index] = candidate
 var height := maxf(46.,18.+21.*lines.size())
 var r := Rect2(Vector2((h.size.x-width)*.5,h.size.y-g.y-21.-height),Vector2(width,height))
 _plate(h,r)
 _icon(h,"notification",Rect2(Vector2(r.position.x+8,r.get_center().y-18),Vector2(36,36)))
 for i in lines.size():
  _text(h,lines[i],r.position.x+51,r.get_center().y+6.+(i-(lines.size()-1)*.5)*21.,copy_width,17,regular,SOFT)
