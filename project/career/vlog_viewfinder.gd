extends Control
## Lightweight illustration of the framing choice, not a second camera,
## screen texture, replay or capture of the player's hardware.
const FRAME:=Vector2(324,126)
const MINT:=Color("#a1f4dd")
const WINDOW:=Color("#6f628b")
var focus_id:=""
var _surface:StyleBoxFlat

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 custom_minimum_size=Vector2(195,126)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _surface=StyleBoxFlat.new()
 _surface.bg_color=Color("#1a142c")
 _surface.border_color=Color("#584974")
 _surface.set_border_width_all(1)
 _surface.set_corner_radius_all(14)
 resized.connect(queue_redraw)

func _draw() -> void:
 if not is_instance_valid(_surface):return
 draw_style_box(_surface,Rect2(Vector2.ZERO,size))
 var scale_factor:=minf((size.x-8.)/FRAME.x,(size.y-8.)/FRAME.y)
 if scale_factor<=0.:return
 draw_set_transform((size-FRAME*scale_factor)*.5,0.,Vector2.ONE*scale_factor)
 draw_rect(Rect2(15,13,294,100),Color("#28203e"))
 draw_rect(Rect2(15,87,294,26),Color("#42324f"))
 # Sunrise skyline through the room window, on one canvas with the subjects.
 draw_rect(Rect2(40,22,93,59),Color("#9370a4"))
 draw_rect(Rect2(43,25,87,52),Color("#e4a893"))
 draw_rect(Rect2(43,51,87,26),Color("#bc87ab"))
 draw_circle(Vector2(111,44),10.,Color("#ffddad"),true,-1.,true)
 for ledge in [Vector2(51,67),Vector2(65,62),Vector2(83,68),Vector2(96,61),Vector2(110,65),Vector2(122,59)]:
  draw_rect(Rect2(ledge,Vector2(8,77.-ledge.y)),Color("#86658d"))
 draw_line(Vector2(86,24),Vector2(86,77),WINDOW,3.,true)
 draw_line(Vector2(42,49),Vector2(130,49),WINDOW,2.,true)
 # A tiny studio desk: monitor, timeline, lamp and chair.
 var desk_tone:=1.0 if focus_id!="presenter" else .62
 draw_rect(Rect2(49,87,130,7),Color("#bb8069").darkened(1.-desk_tone))
 draw_line(Vector2(56,94),Vector2(56,108),Color("#956865").darkened(1.-desk_tone),4.)
 draw_line(Vector2(169,94),Vector2(169,108),Color("#956865").darkened(1.-desk_tone),4.)
 draw_rect(Rect2(90,60,54,23),Color("#21162f"))
 draw_rect(Rect2(93,62,48,18),Color("#68599b").darkened(1.-desk_tone))
 draw_line(Vector2(96,72),Vector2(134,72),Color("#95ddc7").darkened(1.-desk_tone),2.)
 draw_line(Vector2(96,75),Vector2(123,75),Color("#ec99cb").darkened(1.-desk_tone),2.)
 draw_line(Vector2(117,81),Vector2(117,86),Color("#21162f"),4.)
 draw_line(Vector2(151,86),Vector2(158,69),Color("#c59773").darkened(1.-desk_tone),2.,true)
 draw_colored_polygon(PackedVector2Array([Vector2(154,65),Vector2(165,65),Vector2(169,74),Vector2(150,74)]),Color("#f8c986").darkened(1.-desk_tone))
 draw_rect(Rect2(76,98,27,6),Color("#739995").darkened(1.-desk_tone))
 # One is deliberately a graphic silhouette, not a 3D likeness or video.
 var figure_tone:=1.0 if focus_id!="desk" else .59
 var hair:=Color("#5e3753").darkened(1.-figure_tone)
 var skin:=Color("#dfa793").darkened(1.-figure_tone)
 draw_circle(Vector2(231,52),18.,hair,true,-1.,true)
 draw_rect(Rect2(214,49,34,32),hair)
 draw_circle(Vector2(231,54),13.,skin,true,-1.,true)
 draw_rect(Rect2(226,62,10,13),skin)
 draw_colored_polygon(PackedVector2Array([Vector2(205,109),Vector2(208,88),Vector2(218,78),Vector2(227,74),Vector2(237,74),Vector2(248,79),Vector2(255,87),Vector2(260,109)]),Color("#a984cc").darkened(1.-figure_tone))
 draw_colored_polygon(PackedVector2Array([Vector2(217,51),Vector2(218,42),Vector2(230,37),Vector2(243,45),Vector2(244,49),Vector2(230,44),Vector2(225,50)]),hair)
 draw_arc(Vector2(232,57),5.,.28,1.9,8,Color("#a95a74").darkened(1.-figure_tone),1.2,true)
 # Safe-frame corners + subject focus. These never receive pointer events.
 _corners(Rect2(17,15,290,96),Color("#e1cfee"),11.)
 match focus_id:
  "desk":_corners(Rect2(46,57,132,44),MINT,10.)
  "presenter":_corners(Rect2(199,28,66,79),MINT,10.)
  _:
   draw_line(Vector2(155,62),Vector2(168,62),Color("#bfadd9"),1.,true)
   draw_line(Vector2(161,56),Vector2(161,69),Color("#bfadd9"),1.,true)

func _corners(r:Rect2,ink:Color,length:float) -> void:
 for sign_x in [-1,1]:
  for sign_y in [-1,1]:
   var corner:=Vector2(r.position.x if sign_x==1 else r.end.x,r.position.y if sign_y==1 else r.end.y)
   draw_line(corner,corner+Vector2(sign_x*length,0),ink,2.,true)
   draw_line(corner,corner+Vector2(0,sign_y*length),ink,2.,true)
