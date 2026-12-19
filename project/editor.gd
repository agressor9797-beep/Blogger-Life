extends CanvasLayer
var stage
var apartment
var state
var page=4
var category=0
var root=Control.new()
var pane=Control.new()
var mint=Color("78f5cf")
var ink=Color("11232c")
var paper=Color("eff2f8")
var muted=Color("b1baca")
var save_btn
var notice=0.
var drag=false
var touches={}
var bold=FontVariation.new()
var morph_tab={1:0,3:0}
var previous=[]
var future=[]
var baseline={}
var history_buttons=[]
var comparing=false
var initial_name=""
var changing_slider=false
var checkpoint_pending=false

func build(scene):
 stage=scene
 state=stage.state
 baseline=state.duplicate()
 bold.base_font=ThemeDB.fallback_font
 bold.variation_embolden=.65
 add_child(root)
 root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(pane)
 pane.position.x=675
 get_viewport().size_changed.connect(resize)
 resize()
 label(root,"Blogger",52,9,119,42,27,paper,true)
 label(root,"Life",166,9,70,42,27,mint,true)
 button(root,"Квартира",478,14,159,45,true,19).pressed.connect(enter_home)
 var mark=Polygon2D.new()
 root.add_child(mark)
 mark.polygon=PackedVector2Array([Vector2(18,16),Vector2(43,30),Vector2(18,44)])
 mark.color=mint
 for i in 4:
  var b=button(root,["↶","↷","−","+"][i], [106,160,511,565][i],661,47,45,false,26)
  b.pressed.connect(camera_action.bind(i))
 for i in 2:
  var btn=button(root,["Отмена","Повтор"][i],215+i*96,661,91,45,false,17)
  btn.pressed.connect(step_history.bind(i==1))
  history_buttons.append(btn)
 var compare=button(root,"До / после",407,661,99,45,false,16)
 compare.button_down.connect(preview.bind(true))
 compare.button_up.connect(preview.bind(false))
 update_history()
 refresh()

func preview(on):
 if comparing==on:return
 comparing=on
 # Swap the rendering inputs only. The live dictionary is always saved.
 stage.state=baseline if on else state
 stage.apply()
 stage.state=state

func update_history():
 for i in 2:
  var enabled=not (previous if i==0 else future).is_empty()
  history_buttons[i].disabled=not enabled
  history_buttons[i].add_theme_stylebox_override("disabled",box(Color("1d2835"),15,Color("3c4b5a"),1))
  history_buttons[i].add_theme_color_override("font_disabled_color",Color("8391a1"))

func checkpoint():
 preview(false)
 if previous.is_empty() or previous.back()!=state:
  previous.append(state.duplicate())
  if previous.size()>48:previous.pop_front()
 future.clear()
 update_history()

func step_history(redo):
 var source=future if redo else previous
 if source.is_empty():return
 preview(false)
 var dest=previous if redo else future
 dest.append(state.duplicate())
 state.merge(source.pop_back(),true)
 update_history()
 commit()

func commit():
 stage.apply()
 persist()
 refresh()

func preset(key):
 var m=stage.morphs
 var values=m.defaults.duplicate()
 if key=="random":
  for k in m.defaults:
   values[k]=clampi(m.defaults[k]+randi_range(-28,28),5,95)
 elif key!="base":values.merge(m.PRESETS[key],true)
 if not values.keys().any(func(k):return values[k]!=state[k]):return
 checkpoint()
 state.merge(values,true)
 commit()

func presets(y):
 var keys=["base"]+stage.morphs.PRESETS.keys()+["random"]
 var titles=["One","Мягкий","Спортивный","Утончённый","Случайный"]
 var widths=[64,92,134,133,122]
 var x=24
 for i in keys.size():
  button(pane,titles[i],x,y,widths[i]-4,42,false,16).pressed.connect(preset.bind(keys[i]))
  x+=widths[i]

func show_morphs(index):
 morph_tab[page]=index
 refresh()

func resize():
 var size=get_viewport().get_visible_rect().size
 root.position=Vector2((size.x-1280.)*.5,(size.y-720.)*.5)
func box(col,r=14,border=Color.TRANSPARENT,width=0):
 var s=StyleBoxFlat.new()
 s.bg_color=col
 s.set_corner_radius_all(r)
 s.border_color=border
 s.set_border_width_all(width)
 return s
func place(parent,c,x,y,w,h):
 parent.add_child(c)
 c.position=Vector2(x,y)
 c.size=Vector2(w,h)
 return c
func label(parent,text,x,y,w,h,sz=20,col=paper,strong=false):
 var l=Label.new()
 l.text=text
 l.add_theme_color_override("font_color",col)
 l.add_theme_font_size_override("font_size",sz)
 if strong:l.add_theme_font_override("font",bold)
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return place(parent,l,x,y,w,h)
func button(parent,text,x,y,w,h,on=false,sz=18):
 var b=Button.new()
 b.text=text
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",sz)
 for mode in ["normal","hover","pressed"]:
  var col=mint if on else Color("344051") if mode!="normal" else Color("243141")
  b.add_theme_stylebox_override(mode,box(col,15,Color("3c4b5a") if !on else mint,1))
  b.add_theme_color_override("font"+("" if mode=="normal" else "_"+mode)+"_color",ink if on else paper)
 return place(parent,b,x,y,w,h)
func camera_action(i):
 if i<2:stage.angle+=(-1 if i==0 else 1)*PI*.25
 else:zoom(1.25 if i==2 else .8)
func zoom(f):
 stage.target=clamp(stage.target*f,.39,2.14)
 stage.aim=clamp(stage.aim,min(.86,stage.target*.45),max(.86,1.725-stage.target*.45))
func _unhandled_input(e):
 if not root.visible:return
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT:drag=e.pressed
  elif e.pressed and e.button_index in [4,5]:zoom(.88 if e.button_index==4 else 1.14)
 if e is InputEventMouseMotion and drag:
  stage.angle+=e.relative.x*.009
  if stage.target<1.6:stage.aim=clamp(stage.aim+e.relative.y*.0015,.2,1.55)
 if e is InputEventMagnifyGesture:zoom(1./e.factor)
func _input(e):
 if not root.visible:return
 if e is InputEventMouseButton and !e.pressed:drag=false
 if e is InputEventScreenTouch:
  if e.pressed and e.position.x<pane.get_global_rect().position.x:touches[e.index]=e.position
  else:touches.erase(e.index)
 if e is InputEventScreenDrag and e.index in touches:
  if touches.size()==2:
   var pts=touches.values()
   var before=pts[0].distance_to(pts[1])
   touches[e.index]=e.position
   pts=touches.values()
   zoom(before/max(1.,pts[0].distance_to(pts[1])))
  else:touches[e.index]=e.position
func persist():
 if stage.shot!="":return
 var file=FileAccess.open("user://one-look.json",FileAccess.WRITE)
 if file:file.store_string(JSON.stringify(state))
 return file!=null
func save():
 save_btn.text="Образ сохранён" if persist() else "Ошибка сохранения"
 notice=1.6
func _process(dt):
 if notice>0:
  notice-=dt
  if notice<=0:save_btn.text="Сохранить образ"
func choose(k,v):
 if state[k]==v:return
 checkpoint()
 state[k]=v
 if k=="vest" and v in [3,4]:state.rider=false
 if k=="rider" and v and state.vest in [3,4]:state.vest=1
 if k=="top":state.color=[0,0,1,0,1,8][v]
 commit()
func navigate(i,group=false):
 if group:category=i
 else:page=i
 stage.target=[1.91,.52,.94,1.91,1.91][page]
 stage.aim=[.865,1.51,1.394,.865,.865][page]
 refresh()
func palette(k,arr,title,y):
 label(pane,title,26,y,540,28,20,muted)
 for i in arr.size():
  var b=button(pane,"",29+i*49,y+39,43,43)
  for mode in ["normal","hover","pressed"]:
   b.add_theme_stylebox_override(mode,box(Color(arr[i]),24,mint if i==state[k] else Color("607080"),3 if i==state[k] else 1))
  b.pressed.connect(choose.bind(k,i))
func slider(k,title,y,reset=false):
 label(pane,title,27,y,440,27,19)
 var value=label(pane,str(state[k]),470 if reset else 527,y,42,27,18,mint)
 if reset:
  button(pane,"↺",514,y+4,52,44,false,23).pressed.connect(choose.bind(k,stage.morphs.defaults[k]))
 var s=HSlider.new()
 s.value=state[k]
 for mode in ["grabber_area","grabber_area_highlight","slider"]:
  var rail=box(mint if mode!="slider" else Color("415263"),3)
  rail.content_margin_top=3
  rail.content_margin_bottom=3
  s.add_theme_stylebox_override(mode,rail)
 place(pane,s,27,y+27,474 if reset else 546,30)
 s.drag_started.connect(func():
  changing_slider=true
  checkpoint_pending=true)
 s.drag_ended.connect(func(changed):
  changing_slider=false
  if changed:persist())
 s.value_changed.connect(func(v):
  if not changing_slider or checkpoint_pending:checkpoint()
  checkpoint_pending=false
  state[k]=int(v)
  value.text=str(int(v))
  stage.apply()
  if not changing_slider:persist())
func group(k,names,y):
 var w=552./names.size()
 for i in names.size():
  button(pane,names[i],25+i*w,y,w-6,43,i==state[k],17).pressed.connect(choose.bind(k,i))
func refresh():
 for n in pane.get_children():
  pane.remove_child(n)
  n.queue_free()
 var bg=Panel.new()
 bg.add_theme_stylebox_override("panel",box(Color("121c2bea"),27,Color("455364"),2))
 place(pane,bg,0,8,594,700)
 label(pane,"Создание персонажа",31,14,540,48,30,paper,true)
 for i in 5:
  var b=button(pane,["Общее","Лицо","Волосы","Тело","Стиль"][i],15+113*i,62,112,46,false,20)
  for mode in ["normal","hover","pressed"]:
   b.add_theme_stylebox_override(mode,StyleBoxEmpty.new())
   b.add_theme_color_override("font"+("" if mode=="normal" else "_"+mode)+"_color",mint if i==page else muted)
  b.pressed.connect(navigate.bind(i))
 var line=ColorRect.new()
 line.color=Color("374254")
 place(pane,line,25,109,544,2)
 var bar=ColorRect.new()
 bar.color=mint
 place(pane,bar,26+113*page,107,89,5)
 match page:
  0:
   label(pane,"Имя персонажа",27,136,500,32)
   var field=LineEdit.new()
   field.text=state.name
   field.max_length=28
   field.add_theme_font_size_override("font_size",22)
   field.focus_entered.connect(func():initial_name=state.name)
   field.text_changed.connect(func(v):
    if state.name==initial_name:checkpoint()
    state.name=v
    persist())
   place(pane,field,27,176,540,50)
   palette("skin",stage.tones,"Оттенок кожи",248)
   palette("eye",stage.eyes,"Цвет глаз",359)
   label(pane,"Качество графики",27,474,530,29)
   group("quality",["Экономия","Баланс","Высокое"],516)
  1,3:
   var groups=stage.morphs.GROUPS
   var names=groups.keys().slice(0,3) if page==1 else groups.keys().slice(3)
   var width=550./names.size()
   for i in names.size():
    button(pane,names[i],25+i*width,124,width-5,41,i==morph_tab[page],18).pressed.connect(show_morphs.bind(i))
   var fields=groups[names[morph_tab[page]]]
   var y=172
   for k in fields:
    slider(k,fields[k],y,true)
    y+=64
   presets(565)
  2:
   for i in stage.styles.NAMES.size():
    button(pane,stage.styles.NAMES[i],24+110*i,140,105,47,state.hair==i,17).pressed.connect(choose.bind("hair",i))
   palette("hue",stage.hairs,"Основной цвет",196)
   palette("tips",stage.hairs,"Второй цвет · омбре",288)
   var scroll=ScrollContainer.new()
   place(pane,scroll,0,384,578,220)
   var parent=pane
   pane=Control.new()
   pane.custom_minimum_size=Vector2(557,340)
   scroll.add_child(pane)
   var fields={"ombre":"Омбре","length":"Длина","volume":"Объём","density":"Густота прядей","roots":"Затемнение корней"}
   var y=0
   for k in fields:
    slider(k,fields[k],y)
    y+=65
   pane=parent
  4:
   for i in 4:
    button(pane,["Верх","Низ","Обувь","Аксессуары"][i],24+i*137,128,131,41,i==category,17).pressed.connect(navigate.bind(i,true))
   if category==3:
    for i in 2:
     var k=["chain","watch"][i]
     button(pane,["Цепочка","Браслет"][i],25+275*i,182,262,52,state[k],21).pressed.connect(choose.bind(k,!state[k]))
   else:
    var key=["vest","denims","foot"][category]
    var pictures=[["Haze","Cloud","Noir","shirt"],["Contour","Muse","Jeans","Riviera","shorts"],["Stride","Court","Ivory","sneakers"]][category]
    var titles=[["Худи","Оверсайз","Топ","Футболка"],["Легинсы","Плиссе","Джинсы","Бахрома","Шорты"],["Массивные","Высокие","Белые","Кроссовки"]][category]
    var stride=110 if category==1 else 138
    for j in pictures.size():
     var val=([5,4,3,1,2] if category==1 else [4,3,1,2])[j]
     var active=state[key]==val
     var tile=button(pane,"",24+j*stride,178,stride-6,134,active)
     var pic=TextureRect.new()
     pic.texture=wardrobe_icon(pictures[j])
     pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
     pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
     pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
     place(tile,pic,5,4,stride-16,96)
     var caption=label(tile,titles[j],0,101,stride-6,28,16,ink if active else paper)
     caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
     caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
     tile.pressed.connect(choose.bind(key,0 if active else val))
    palette(["color","trouser","trainer"][category],stage.colors,"Цвет вещи",316)
    if category<2:
     var layer=["rider","belt"][category]
     card(["Rider","Jade"][category],["Куртка","Ремень"][category],layer,true,409)
     palette(["leather","strap"][category],stage.colors,"Цвет "+["куртки","ремня"][category],510)
   if category==3:
    button(pane,"Бюстгальтер",25,242,262,52,state.satin_top and state.vest==0,18).pressed.connect(select_linen.bind(true))
    button(pane,"Стринги · высокая талия",300,242,262,52,state.satin_bottom and state.denims==0,16).pressed.connect(select_linen.bind(false))
    palette("linen",stage.colors,"Цвет белья",306)
    button(pane,"Остаться в белье",25,419,542,65).pressed.connect(underwear)
    button(pane,"Джинсы и футболка",25,500,265,65,false,17).pressed.connect(street)
    button(pane,"Худи и юбка",300,500,267,65,false,17).pressed.connect(campus)
   else:
    button(pane,"Бельё",404,409,165,92).pressed.connect(underwear)
 save_btn=button(pane,"Сохранить образ",24,620,546,60,true,23)
 save_btn.pressed.connect(save)

func card(icon,title,key,value,y):
 var active=state[key]==value
 var b=button(pane,title+("  ·  Снять" if active else "  ·  Надеть"),24,y,368,92,active,17)
 b.icon=wardrobe_icon(icon)
 b.expand_icon=true
 b.add_theme_constant_override("icon_max_width",78)
 b.pressed.connect(choose.bind(key,type_convert(0,typeof(value)) if active else value))

func underwear():
 checkpoint()
 state.merge({"vest":0,"foot":0,"denims":0,"rider":false,"belt":false,"watch":false,"chain":false},true)
 commit()

func street():
 checkpoint()
 state.merge({"vest":3,"foot":3,"denims":3,"rider":false,"belt":false,"color":0,"trouser":0,"trainer":0},true)
 commit()


func campus():
 checkpoint()
 state.merge({"vest":4,"foot":4,"denims":4,"rider":false,"belt":false,"color":0,"trouser":0,"trainer":0},true)
 commit()

func wardrobe_icon(key:String) -> Texture2D:
 var base="res://data/"+key
 return load(base+".png" if ResourceLoader.exists(base+".png") else base+".jpg")

func select_linen(upper):
 checkpoint()
 if upper:
  state.satin_top=not (state.satin_top and state.vest==0)
  state.vest=0
  state.rider=false
 else:
  state.satin_bottom=not (state.satin_bottom and state.denims==0)
  state.denims=0
  state.belt=false
 commit()

func enter_home():
 if not root.visible:return
 if not apartment:
  apartment=preload("res://apartment.gd").new()
  stage.add_child(apartment)
  apartment.setup(stage)
 apartment.enter()
