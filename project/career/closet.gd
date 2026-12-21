extends Control
signal dismissed
var game
var panel:PanelContainer
var category:OptionButton
var rows:VBoxContainer
var detail:Label
var status:Label
var base:Dictionary={}
var selected:Dictionary={}
var working:Dictionary={}
var grid:ScrollContainer
var categories:Array=[]
var x_offset=44.0

func setup(owner):
 game=owner
 mouse_filter=Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hide()
 resized.connect(_layout)
 panel=PanelContainer.new();add_child(panel)
 var box=StyleBoxFlat.new();box.bg_color=Color("142629f4");box.border_color=Color("5daa96")
 box.set_border_width_all(1);box.set_corner_radius_all(20)
 for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:box.set_content_margin(side,18.)
 panel.add_theme_stylebox_override("panel",box)
 var root=VBoxContainer.new();panel.add_child(root);root.add_theme_constant_override("separation",10)
 var title=Label.new();title.text="ГАРДЕРОБ  /  МОИ ВЕЩИ";title.add_theme_font_size_override("font_size",24);title.add_theme_color_override("font_color",Color("9bf0d3"));root.add_child(title)
 detail=Label.new();detail.text="Выбери вещь для примерки";root.add_child(detail)
 category=OptionButton.new();category.custom_minimum_size.y=43;category.add_theme_font_size_override("font_size",18);root.add_child(category);category.item_selected.connect(_render)
 grid=ScrollContainer.new();grid.size_flags_vertical=Control.SIZE_EXPAND_FILL;grid.custom_minimum_size=Vector2(350,160);grid.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;root.add_child(grid)
 rows=VBoxContainer.new();rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rows.add_theme_constant_override("separation",6);grid.add_child(rows)
 var edits=HBoxContainer.new();root.add_child(edits)
 _button(edits,"Цвет",_dye);_button(edits,"Снять",_remove)
 status=Label.new();status.add_theme_font_size_override("font_size",15);root.add_child(status)
 var row=HBoxContainer.new();root.add_child(row)
 _button(row,"Отмена",close_closet.bind(false));_button(row,"Сохранить образ",close_closet.bind(true))
 _layout()

func _layout():
 if not is_instance_valid(panel):return
 var g=game.roam.hud.gutter() if is_instance_valid(game.roam) else Vector2.ZERO
 panel.size=Vector2(426,maxf(410.,size.y-64.-g.y*2.))
 panel.position=Vector2(size.x-panel.size.x-22.-g.x,32.+g.y)

func _button(container:Control,text:String,callback:Callable)->Button:
 var b=Button.new();b.text=text;b.focus_mode=Control.FOCUS_NONE;b.custom_minimum_size.y=46
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_font_size_override("font_size",18)
 for mode in ["normal","hover","pressed"]:
  var box=StyleBoxFlat.new();box.bg_color=Color("274847") if mode=="normal" else Color("38665c")
  box.set_corner_radius_all(10);box.content_margin_left=10.;box.content_margin_right=10.
  b.add_theme_stylebox_override(mode,box)
 container.add_child(b);b.pressed.connect(callback);return b

func open_closet():
 if visible:return
 selected={}
 base=game.view()
 working=base.duplicate(true)
 categories=["Все вещи"]
 for q in game._clothes(true):
  if q.category not in categories:categories.append(q.category)
 category.clear()
 for entry in categories:category.add_item(entry)
 category.select(0)
 detail.text="Живая примерка в квартире"
 status.text="Вещи из магазина появляются здесь."
 show()
 _layout()
 _render(0)

func _render(index:int):
 for old in rows.get_children():
  rows.remove_child(old);old.queue_free()
 for q in game._clothes(true):
  if index>0 and categories[index]!=q.category:continue
  var active=working.get(q.slot)==q.value
  var b=_button(rows,("✓  " if active else "")+q.name,_try_on.bind(q))
  if q.texture:
   b.icon=q.texture;b.expand_icon=true;b.add_theme_constant_override("icon_max_width",52)

func _try_on(q:Dictionary):
 selected=q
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
 status.text="Примерка. Нажми «Сохранить образ», чтобы оставить."
 _render(category.selected)

func _remove():
 if selected.is_empty() or working.get(selected.slot)!=selected.value:return
 var slot:String=selected.slot
 if slot in ["vest","denims","foot"]:
  var basic:={"vest":2,"denims":2,"foot":0}
  working[slot]=0 if working[slot]==basic[slot] else basic[slot]
 else:working[slot]=type_convert(0,typeof(working[slot])) if not working[slot] is String else ""
 game.preview_appearance(working)
 status.text="Слой снят"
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

func close_closet(accept:bool):
 if not visible:return
 if accept and not game.save_wear():
  status.text="Сохранение не удалось. Попробуй ещё раз."
  return
 if not accept:game.preview_appearance(base)
 hide();dismissed.emit()
