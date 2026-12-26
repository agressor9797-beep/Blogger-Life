extends Control
signal dismissed

const ClosetSkin=preload("res://career/home_skin.gd")
const CREST=preload("res://data/ui57/home/wardrobe.svg")

var game
var panel:PanelContainer
var category:OptionButton
var rows:VBoxContainer
var detail:Label
var status:Label
var count:Label
var base:Dictionary={}
var selected:Dictionary={}
var working:Dictionary={}
var grid:ScrollContainer
var categories:Array=[]
var restore_button:Button
var accept_button:Button
var has_fit:=false
var row_generation:=0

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
 var filters:=HBoxContainer.new();filters.add_theme_constant_override("separation",10);root.add_child(filters)
 category=OptionButton.new()
 ClosetSkin.button(category,"tinted",true)
 category.custom_minimum_size.y=48
 var popup:=category.get_popup()
 popup.add_theme_stylebox_override("panel",ClosetSkin.surface(ClosetSkin.PLUM,ClosetSkin.EDGE,13,9.0,1,9))
 popup.add_theme_stylebox_override("hover",ClosetSkin.surface(ClosetSkin.RAISED,ClosetSkin.RAISED,8,7.0,0))
 popup.add_theme_color_override("font_color",ClosetSkin.INK)
 popup.add_theme_color_override("font_hover_color",ClosetSkin.MINT)
 popup.add_theme_font_size_override("font_size",18)
 popup.add_theme_constant_override("v_separation",12)
 filters.add_child(category);category.item_selected.connect(_render)
 count=ClosetSkin.label("",14,ClosetSkin.MUTED);count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 count.custom_minimum_size.x=72.0;filters.add_child(count)
 grid=ScrollContainer.new();grid.size_flags_vertical=Control.SIZE_EXPAND_FILL;grid.custom_minimum_size=Vector2(350,112);ClosetSkin.scroll(grid);root.add_child(grid)
 rows=VBoxContainer.new();rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rows.add_theme_constant_override("separation",6);grid.add_child(rows)
 var fitting:=PanelContainer.new()
 fitting.add_theme_stylebox_override("panel",ClosetSkin.surface(ClosetSkin.WELL,Color("52436e"),16,9.0))
 root.add_child(fitting)
 var fitting_text:=VBoxContainer.new();fitting_text.add_theme_constant_override("separation",2);fitting.add_child(fitting_text)
 detail=ClosetSkin.label("Выбери вещь для примерки",17)
 detail.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 fitting_text.add_child(detail)
 status=ClosetSkin.label("",14,ClosetSkin.MUTED)
 status.clip_text=true
 status.custom_minimum_size.y=38.0
 fitting_text.add_child(status)
 var edits:=HBoxContainer.new();edits.add_theme_constant_override("separation",8);root.add_child(edits)
 _button(edits,"Цвет",_dye,"tinted");_button(edits,"Снять",_remove,"ghost")
 var footer:=HBoxContainer.new();footer.add_theme_constant_override("separation",8);root.add_child(footer)
 var cancel:=_button(footer,"Отмена",close_closet.bind(false),"ghost")
 cancel.size_flags_horizontal=Control.SIZE_FILL;cancel.custom_minimum_size.x=113.0
 accept_button=_button(footer,"Сохранить образ",close_closet.bind(true),"primary")
 accept_button.name="DressSelected"
 restore_button=_button(root,"Надеть прежний комплект",_restore_previous,"tinted")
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
 if "kittydreams" in game.life.s.wardrobe.get("owned",[]):game.stage.kittydreams.prefetch()
 if "pinkcozy" in game.life.s.wardrobe.get("owned",[]):game.stage.pinkcozy.prefetch()
 if "rehearsal62" in game.life.s.wardrobe.get("owned",[]):game.stage.rehearsal62.prefetch()
 selected={}
 has_fit=false
 base=game.view()
 working=base.duplicate(true)
 categories=["Все вещи"]
 for q in game._clothes(true):
  if q.category not in categories:categories.append(q.category)
 category.clear()
 for entry in categories:category.add_item(entry)
 category.select(0)
 detail.text="Выбери вещь для примерки"
 status.text="После душа можно выбрать вещь или надеть прежний комплект." if game.towel_mode() else "Вещи из магазина появляются здесь."
 restore_button.visible=game.towel_mode()
 accept_button.text="Надеть выбранное" if game.towel_mode() else "Сохранить образ"
 accept_button.disabled=game.towel_mode()
 show()
 _layout()
 _render(0)
 ClosetSkin.reveal(panel)

func _render(index:int):
 row_generation+=1
 for old in rows.get_children():
  rows.remove_child(old);old.queue_free()
 var visible_items:=0
 for q in game._clothes(true):
  if index>0 and categories[index]!=q.category:continue
  var active:bool=game.stage.panel.lookbook.equipped(working,q)
  var b:=_button(rows,("✓  " if active else "")+q.name,_queue_try_on.bind(q,row_generation),"selected" if active else "raised",true)
  b.custom_minimum_size.y=55
  if q.texture:
   b.icon=q.texture;b.expand_icon=true;b.add_theme_constant_override("icon_max_width",47)
  visible_items+=1
 count.text="%d шт."%visible_items

func _queue_try_on(q:Dictionary,generation:int):
 # Let the native mouse/touch release finish before replacing this row.
 _deferred_try_on.call_deferred(q,generation)

func _deferred_try_on(q:Dictionary,generation:int):
 if visible and is_inside_tree() and row_generation==generation:
  _try_on(q)

func _try_on(q:Dictionary):
 if q.get("id","") in ["kittydreams","pinkcozy","rehearsal62"] and q.id not in game.life.s.wardrobe.get("owned",[]):return
 selected=q
 has_fit=true
 if game.towel_mode():game.set_wardrobe_preview(true)
 accept_button.disabled=false
 var item:Dictionary=game.items[q.id]
 # The legacy helper clears mutually exclusive layers in the shared live state.
 game.stage.panel.lookbook.apply_item(game.stage.state,item)
 if q.slot=="satin_top":
  game.stage.state.vest=0;game.stage.state.rider=false
  game.stage.state.batch_top="";game.stage.state.batch_outer=""
 if q.slot=="satin_bottom":
  game.stage.state.denims=0;game.stage.state.belt=false
  game.stage.state.batch_bottom=""
  if game.stage.state.batch_top=="tennisdress":game.stage.state.batch_top=""
 game.stage.apply()
 working=game.view()
 detail.text=q.name+"  ·  "+q.category
 status.text="Примерка. Нажми «Надеть выбранное»." if game.towel_mode() else "Примерка. Нажми «Сохранить образ»,\nчтобы оставить."
 _render(category.selected)

func _remove():
 if selected.is_empty() or working.get(selected.slot)!=selected.value:return
 var slot:String=selected.slot
 if slot in ["vest","denims","foot"]:
  var basic:={"vest":2,"denims":2,"foot":0}
  working[slot]=0 if working[slot]==basic[slot] else basic[slot]
 else:working[slot]=type_convert(0,typeof(working[slot])) if not working[slot] is String else ""
 game.preview_appearance(working)
 status.text="Комплект снят. Возвращён прежний образ." if slot in ["kittydreams","pinkcozy","rehearsal62"] else "Слой снят"
 _render(category.selected)

func _dye():
 if selected.is_empty() or working.get(selected.slot)!=selected.value:return
 var slot:String=selected.slot
 var k:String={"vest":"color","denims":"trouser","foot":"trainer","rider":"leather","belt":"strap","hosiery":"hosiery_color","satin_top":"linen","satin_bottom":"linen"}.get(slot,slot+"_primary" if slot.begins_with("batch_") else "")
 if k.is_empty() or not working.has(k):
  status.text="У этой вещи один цвет."
  return
 working[k]=posmod(int(working[k])+1,3 if k=="hosiery_color" else game.stage.colors.size())
 game.preview_appearance(working)
 status.text="Выбран другой оттенок"

func _restore_previous() -> void:
 if not visible or not game.towel_mode():return
 game.set_wardrobe_preview(false)
 game.preview_appearance(base)
 if not game.save_wear(true):
  has_fit=false
  working=base.duplicate(true)
  selected={}
  accept_button.disabled=true
  _render(category.selected)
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
