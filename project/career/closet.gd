extends Control
signal dismissed

const ClosetSkin=preload("res://career/home_skin.gd")
const CREST=preload("res://data/ui57/home/wardrobe.svg")

var game
var panel:PanelContainer
var rows:VBoxContainer
var detail:Label
var status:Label
var base:Dictionary={}
var working:Dictionary={}
var grid:ScrollContainer
var restore_button:Button
var accept_button:Button
var has_fit:=false
var dyes:Array[Button]=[]
var ivory_button:Button

func setup(owner):
 game=owner
 mouse_filter=Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hide()
 resized.connect(_layout)
 panel=PanelContainer.new();add_child(panel)
 panel.add_theme_stylebox_override("panel",ClosetSkin.surface(ClosetSkin.PLUM,ClosetSkin.EDGE,27,19.0,1,14))
 var root:=VBoxContainer.new();panel.add_child(root);root.add_theme_constant_override("separation",9)
 ClosetSkin.header(root,CREST,"АТЕЛЬЕ  /  МОИ ВЕЩИ","Гардероб","Примерка на персонаже",ClosetSkin.LAVENDER)
 ClosetSkin.rule(root)
 root.add_child(ClosetSkin.label("Мои комплекты",19,ClosetSkin.INK))
 root.add_child(ClosetSkin.label("Выбери образ и примерь его",16,ClosetSkin.MUTED))
 grid=ScrollContainer.new();grid.size_flags_vertical=Control.SIZE_EXPAND_FILL;grid.custom_minimum_size=Vector2(350,112);ClosetSkin.scroll(grid);root.add_child(grid)
 rows=VBoxContainer.new();rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rows.add_theme_constant_override("separation",6);grid.add_child(rows)
 rows.add_child(ClosetSkin.label("Aster  ·  Спортивный топ и шорты",16,ClosetSkin.MUTED))
 for i in 4:
  var choice=_button(rows,game.stage.aster.NAMES[i],_dye.bind(i))
  choice.name="AsterDye"+str(i)
  dyes.append(choice)
  var chips=HBoxContainer.new()
  chips.mouse_filter=Control.MOUSE_FILTER_IGNORE
  chips.add_theme_constant_override("separation",0)
  choice.add_child(chips)
  chips.position=Vector2(18,14)
  for j in 3:
   var chip=ColorRect.new()
   chip.custom_minimum_size=Vector2(14,26)
   chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
   chip.color=Color(game.stage.aster.COLORS[i][j])
   chips.add_child(chip)
 ivory_button=_button(rows,"Айвори  ·  Худи и велосипедки",_choose_ivory)
 ivory_button.name="IvoryOutfit"
 ivory_button.hide()
 var fitting:=PanelContainer.new()
 fitting.add_theme_stylebox_override("panel",ClosetSkin.surface(ClosetSkin.WELL,Color("52436e"),16,9.0))
 root.add_child(fitting)
 var fitting_text:=VBoxContainer.new();fitting_text.add_theme_constant_override("separation",2);fitting.add_child(fitting_text)
 detail=ClosetSkin.label("Aster  ·  Спортивный топ и шорты",17)
 detail.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 fitting_text.add_child(detail)
 status=ClosetSkin.label("",14,ClosetSkin.MUTED)
 status.clip_text=true
 status.custom_minimum_size.y=38.0
 fitting_text.add_child(status)
 var footer:=HBoxContainer.new();footer.add_theme_constant_override("separation",8);root.add_child(footer)
 var cancel:=_button(footer,"Отмена",close_closet.bind(false),"ghost")
 cancel.size_flags_horizontal=Control.SIZE_FILL;cancel.custom_minimum_size.x=113.0
 accept_button=_button(footer,"Сохранить образ",close_closet.bind(true),"primary")
 accept_button.name="DressSelected"
 restore_button=_button(root,"Вернуть прежний образ",_restore_previous,"tinted")
 restore_button.name="RestorePreviousOutfit"
 restore_button.hide()
 _layout()

func _layout():
 if not is_instance_valid(panel):return
 var g:Vector2=game.roam.hud.gutter() if is_instance_valid(game.roam) else Vector2.ZERO
 panel.size=Vector2(minf(453.0, maxf(380.0,size.x-maxf(2.0*g.x+30.0,34.0))),maxf(410.0,size.y-52.0-2.0*g.y))
 panel.position=Vector2(size.x-panel.size.x-22.0-g.x,26.0+g.y)

func _button(container:Control,text:String,callback:Callable,style:String="raised",side:bool=false)->Button:
 var b:=Button.new();b.text=text
 ClosetSkin.button(b,style,side)
 container.add_child(b);b.pressed.connect(callback)
 return b

func open_closet():
 if visible:return
 has_fit=false
 base=game.view()
 working=base.duplicate(true)
 _update_detail()
 status.text="Выбери комплект или верни прежний образ." if game.towel_mode() else "Примерь любой купленный комплект."
 restore_button.visible=game.towel_mode()
 accept_button.text="Надеть выбранное" if game.towel_mode() else "Сохранить образ"
 accept_button.disabled=game.towel_mode()
 show()
 _layout()
 _render()
 ClosetSkin.reveal(panel)

func _render():
 for i in dyes.size():
  var active:bool=working.get("outfit","aster")=="aster" and i==working.aster_color and (not game.towel_mode() or has_fit)
  ClosetSkin.button(dyes[i],"selected" if active else "raised")
  dyes[i].custom_minimum_size.y=54
  dyes[i].text=("✓  " if active else "")+game.stage.aster.NAMES[i]
 ivory_button.visible=game.owns_clothes("ivory") and game.stage.ivory.ready
 var active:bool=working.get("outfit","aster")=="ivory" and (not game.towel_mode() or has_fit)
 ClosetSkin.button(ivory_button,"selected" if active else "raised")
 ivory_button.custom_minimum_size.y=54
 ivory_button.text=("✓  " if active else "")+"Айвори  ·  Худи и велосипедки"

func _update_detail():
 detail.text="Айвори  ·  Худи и велосипедки" if working.get("outfit","aster")=="ivory" else "Aster  ·  "+game.stage.aster.NAMES[working.aster_color]

func _choose_ivory():
 if not game.owns_clothes("ivory") or not game.stage.ivory.ready:return
 has_fit=true
 if game.towel_mode():game.set_wardrobe_preview(true)
 accept_button.disabled=false
 working.outfit="ivory"
 game.preview_appearance(working)
 _update_detail()
 status.text="Нажми «Надеть выбранное»." if game.towel_mode() else "Сохрани образ, чтобы оставить комплект."
 _render()

func _dye(shade:int):
 has_fit=true
 if game.towel_mode():game.set_wardrobe_preview(true)
 accept_button.disabled=false
 working.outfit="aster"
 working.aster_color=shade
 game.preview_appearance(working)
 _update_detail()
 status.text="Нажми «Надеть выбранное»." if game.towel_mode() else "Сохрани образ, чтобы оставить этот цвет."
 _render()

func _restore_previous() -> void:
 if not visible or not game.towel_mode():return
 game.set_wardrobe_preview(false)
 game.preview_appearance(base)
 if not game.save_wear(true):
  has_fit=false
  working=base.duplicate(true)
  _update_detail()
  accept_button.disabled=true
  _render()
  status.text="Комплект не сохранён. Попробуй ещё раз."
  return
 hide();dismissed.emit()

func close_closet(accept:bool):
 if not visible:return
 if accept:
  if game.towel_mode() and not has_fit:return
  if not game.save_wear(game.towel_mode()):
   status.text="Сохранение не удалось. Попробуй ещё раз."
   return
 else:
  game.set_wardrobe_preview(false)
  game.preview_appearance(base)
 hide();dismissed.emit()
