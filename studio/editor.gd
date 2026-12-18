extends CanvasLayer
var stage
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
func build(scene):
 stage=scene
 state=stage.state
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
 var mark=Polygon2D.new()
 root.add_child(mark)
 mark.polygon=PackedVector2Array([Vector2(18,16),Vector2(43,30),Vector2(18,44)])
 mark.color=mint
 for i in 4:
  var b=button(root,["↶","↷","−","+"][i], [106,160,511,565][i],661,47,45,false,26)
  b.pressed.connect(camera_action.bind(i))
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
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT:drag=e.pressed
  elif e.pressed and e.button_index in [4,5]:zoom(.88 if e.button_index==4 else 1.14)
 if e is InputEventMouseMotion and drag:
  stage.angle+=e.relative.x*.009
  if stage.target<1.6:stage.aim=clamp(stage.aim+e.relative.y*.0015,.2,1.55)
 if e is InputEventMagnifyGesture:zoom(1./e.factor)
func _input(e):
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
 var file=FileAccess.open("user://look.json",FileAccess.WRITE)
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
 state[k]=v
 if k=="top":state.color=[0,0,1,0,1,8][v]
 stage.apply()
 persist()
 refresh()
func navigate(i,group=false):
 if group:category=i
 else:page=i
 stage.target=[1.79,.52,.86,1.79,1.79][page]
 stage.aim=[.815,1.448,1.29,.815,.815][page]
 refresh()
func palette(k,arr,title,y):
 label(pane,title,26,y,540,28,20,muted)
 for i in arr.size():
  var b=button(pane,"",29+i*55,y+39,43,43)
  for mode in ["normal","hover","pressed"]:
   b.add_theme_stylebox_override(mode,box(Color(arr[i]),24,mint if i==state[k] else Color("607080"),3 if i==state[k] else 1))
  b.pressed.connect(choose.bind(k,i))
func slider(k,title,y):
 label(pane,title,27,y,440,27,19)
 var value=label(pane,str(state[k]),527,y,40,27,18,mint)
 var s=HSlider.new()
 s.value=state[k]
 for mode in ["grabber_area","grabber_area_highlight","slider"]:
  var rail=box(mint if mode!="slider" else Color("415263"),3)
  rail.content_margin_top=3
  rail.content_margin_bottom=3
  s.add_theme_stylebox_override(mode,rail)
 place(pane,s,27,y+29,546,28)
 s.value_changed.connect(func(v):
  state[k]=int(v)
  value.text=str(int(v))
  stage.apply()
  persist())
func group(k,names,y):
 var w=552./names.size()
 for i in names.size():
  button(pane,names[i],25+i*w,y,w-6,43,i==state[k],17).pressed.connect(choose.bind(k,i))
func catalog(k,n,ncol,y,h):
 var w=550./ncol
 for i in n:
  var x=25+(i%ncol)*w
  var dy=y+floori(float(i)/ncol)*(h+11)
  var b=button(pane,"",x,dy,w-10,h)
  for mode in ["normal","hover","pressed"]:
   b.add_theme_stylebox_override(mode,box(Color("2c3949") if mode!="normal" else Color("222c39"),17,mint if state[k]==i else Color("3d4856"),3 if state[k]==i else 1))
  var icon=TextureRect.new()
  icon.texture=load("res://thumbs/"+k+str(i)+".webp")
  icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
  place(b,icon,6,6,w-22,h-12)
  if state[k]==i:label(b,"✓",w-43,3,28,31,22,mint,true)
  b.pressed.connect(choose.bind(k,i))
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
   field.text_changed.connect(func(v):state.name=v;persist())
   place(pane,field,27,176,540,50)
   palette("skin",stage.tones,"Оттенок кожи",248)
   palette("eye",stage.eyes,"Цвет глаз",359)
   label(pane,"Качество графики",27,474,530,29)
   group("quality",["Экономия","Баланс","Высокое"],516)
  1,3:
   var fields={"face":"Ширина лица","eyeSize":"Размер глаз","nose":"Нос","lips":"Объём губ","chin":"Подбородок"} if page==1 else {"height":"Рост","weight":"Вес","muscle":"Мускулатура","shoulder":"Плечи","waist":"Талия","hip":"Бёдра"}
   var y=136
   for k in fields:
    slider(k,fields[k],y)
    y+=76
  2:
   catalog("hair",5,5,129,99)
   palette("hue",stage.hairs,"Цвет волос",236)
   if state.hair==0:
    palette("tips",stage.hairs,"Кончики",325)
    var scroll=ScrollContainer.new()
    place(pane,scroll,0,420,578,184)
    var parent=pane
    pane=Control.new()
    pane.custom_minimum_size=Vector2(557,340)
    scroll.add_child(pane)
    var fields={"length":"Длина","volume":"Объём","density":"Густота прядей","roots":"Затемнение корней","ombre":"Омбре"}
    var y=0
    for k in fields:
     slider(k,fields[k],y)
     y+=65
    pane=parent
  4:
   for i in 4:
    button(pane,["Верх","Низ","Обувь","Аксессуары"][i],24+i*137,128,131,41,i==category,17).pressed.connect(navigate.bind(i,true))
   match category:
    0:
     catalog("top",6,3,185,144)
     palette("color",stage.colors,"Цвет одежды",504)
    1:catalog("bottom",4,2,185,191)
    2:catalog("shoe",3,3,185,200)
    3:
     var i=0
     for k in ["band","chain","watch","glasses"]:
      button(pane,["Чокер","Цепочка","Браслет","Очки"][i],25+275*(i%2),190+110*floor(i/2.),262,94,state[k],21).pressed.connect(choose.bind(k,!state[k]))
      i+=1
 save_btn=button(pane,"Сохранить образ",24,620,546,60,true,23)
 save_btn.pressed.connect(save)
