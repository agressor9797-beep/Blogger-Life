extends CanvasLayer
var stage
var lookbook=preload("res://wardrobe_lookbook.gd").new()
var state
const ATELIER := preload("res://ui57_system_theme.gd")
const SECTIONS=["Общее","Лицо","Волосы","Тело","Стиль"]
var page=0
var section_rail=Control.new()
var section_buttons=[]
var hair_tab=0
var category=0
var layer_color=false
var root=Control.new()
var pane=Control.new()
var mint=ATELIER.MINT
var ink=ATELIER.INK
var paper=ATELIER.PAPER
var muted=ATELIER.MUTED
var save_btn
var lookbook_button:Button
var notice=0.
var drag=false
var touches={}
var attention_tap=preload("res://attention_tap.gd").new()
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
var draft63=preload("res://career/editor_draft63.gd").new()

func build(scene):
 stage=scene
 state=stage.state
 _restore_draft()
 baseline=state.duplicate()
 lookbook.setup(self)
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
 lookbook_button=button(root,"Гардероб",316,14,151,45,false,19)
 lookbook_button.pressed.connect(lookbook.open)
 if is_instance_valid(stage.career_game):
  lookbook_button.hide()
  if "--legacy56" not in OS.get_cmdline_user_args():button(root,"☰  Меню",316,14,151,45,false,19).pressed.connect(func():stage.career_game.audio_session.open_menu())
  button(root,"Начать игру",478,14,159,45,true,19).pressed.connect(stage.career_game.confirm_creation)
 else:button(root,"Квартира",478,14,159,45,true,19).pressed.connect(enter_home)
 var mark=Polygon2D.new()
 root.add_child(mark)
 mark.polygon=PackedVector2Array([Vector2(27,14),Vector2(42,30),Vector2(27,46),Vector2(12,30)])
 mark.color=mint
 var inset=Polygon2D.new()
 mark.add_child(inset)
 inset.polygon=PackedVector2Array([Vector2(27,23),Vector2(34,30),Vector2(27,37),Vector2(20,30)])
 inset.color=ink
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
 root.add_child(section_rail)
 section_rail.position=Vector2(18,162)
 for i in SECTIONS.size():
  var tab=button(section_rail,SECTIONS[i],0,i*57,146,49,false,19)
  tab.pressed.connect(navigate.bind(i))
  section_buttons.append(tab)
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
  history_buttons[i].add_theme_stylebox_override("disabled",ATELIER.plaque(ATELIER.DEEP,ATELIER.SOFT_EDGE,15))
  history_buttons[i].add_theme_color_override("font_disabled_color",ATELIER.MUTED.darkened(.18))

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

func physique(title):
 var values=stage.morphs.PHYSIQUES[title]
 var keys=stage.morphs.MEASUREMENTS
 checkpoint()
 for i in keys.size():state[keys[i]]=values[i]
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
 if not is_instance_valid(stage.career_game) or not stage.career_game.is_created():persist_draft()
 if page==3:frame_body()
 refresh()

func frame_body():
 var detail=morph_tab[3]==2
 stage.target=1.09 if detail else 1.91
 stage.aim=1.03 if detail else .865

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
 b.focus_mode=Control.FOCUS_ALL
 b.add_theme_font_size_override("font_size",sz)
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 ATELIER.button(b,on,15,true)
 return place(parent,b,x,y,w,h)
func camera_action(i):
 if i<2:stage.angle+=(-1 if i==0 else 1)*PI*.25
 else:zoom(1.25 if i==2 else .8)
func zoom(f):
 stage.target=clamp(stage.target*f,.39,2.14)
 stage.aim=clamp(stage.aim,min(.86,stage.target*.45),max(.86,1.725-stage.target*.45))
func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  drag=false
  touches.clear()
  attention_tap.cancel()

func _unhandled_input(e):
 if not root.visible or stage.graphics.is_menu_open():return
 # GUI controls get first refusal, including the wardrobe and face sliders.
 if e is InputEventScreenTouch:
  if e.canceled or touches.size()>1:attention_tap.cancel()
  elif e.pressed and touches.has(e.index):attention_tap.begin(e.index,e.position)
  elif not e.pressed and attention_tap.finish(e.index,e.position):stage.attend_at(e.position)
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT:
   drag=e.pressed
   if e.device!=InputEvent.DEVICE_ID_EMULATION:
    if e.pressed:attention_tap.begin(attention_tap.MOUSE,e.position)
    elif attention_tap.finish(attention_tap.MOUSE,e.position):stage.attend_at(e.position)
  elif e.pressed and e.button_index in [4,5]:zoom(.88 if e.button_index==4 else 1.14)
 if e is InputEventMouseMotion and drag:
  stage.angle+=e.relative.x*.009
  if stage.target<1.6:stage.aim=clamp(stage.aim+e.relative.y*.0015,.2,1.55)
 if e is InputEventMagnifyGesture:zoom(1./e.factor)
func _input(e):
 if not root.visible or stage.graphics.is_menu_open():return
 if e is InputEventMouseMotion:attention_tap.moved(attention_tap.MOUSE,e.position)
 if e is InputEventMouseButton and !e.pressed:drag=false
 if e is InputEventScreenTouch:
  var preview=e.position.x<pane.get_global_rect().position.x
  if lookbook.visible and not lookbook.shelf:
   var y=e.position.y-root.position.y
   preview=y>78 and y<lookbook.drawer_y()
  if e.pressed or e.canceled:attention_tap.cancel()
  if e.pressed and preview and not e.canceled:touches[e.index]=e.position
  else:touches.erase(e.index)
 if e is InputEventScreenDrag and e.index in touches:
  attention_tap.moved(e.index,e.position)
  if touches.size()==2:
   var pts=touches.values()
   var before=pts[0].distance_to(pts[1])
   touches[e.index]=e.position
   pts=touches.values()
   zoom(before/max(1.,pts[0].distance_to(pts[1])))
  else:touches[e.index]=e.position
func _restore_draft():
 if stage.shot!="" or not is_instance_valid(stage.career_game) or stage.career_game.is_created():return
 var rec:Dictionary=draft63.latest()
 if rec.is_empty():return
 # Only copy typed, known creator values. Ownership and the quality setting are not a draft.
 var copy:Dictionary=rec.appearance
 for k in state:
  if k in ["quality","kittydreams"] or not copy.has(k):continue # A draft cannot grant a shop purchase.
  if typeof(state[k])==TYPE_INT and typeof(copy[k]) in [TYPE_INT,TYPE_FLOAT]:
   state[k]=int(copy[k])
  elif typeof(copy[k])==typeof(state[k]):state[k]=copy[k]
 var nav:Dictionary=rec.get("editor",{})
 page=clampi(int(nav.get("page",0)),0,4)
 hair_tab=clampi(int(nav.get("hair_tab",0)),0,1)
 morph_tab[1]=clampi(int(nav.get("face_tab",0)),0,2)
 morph_tab[3]=clampi(int(nav.get("body_tab",0)),0,stage.morphs.GROUPS.size()-4)
 stage.target=[1.91,.52,.94,1.91,1.91][page]
 stage.aim=[.865,1.51,1.394,.865,.865][page]
 if page==3:frame_body()
 stage.apply()

func persist_draft()->bool:
 if stage.shot!="" or not is_instance_valid(stage.career_game) or stage.career_game.is_created():return false
 return draft63.write(state,{"page":page,"hair_tab":hair_tab,"face_tab":morph_tab[1],"body_tab":morph_tab[3]})

func clear_draft():draft63.clear()

func persist():
 if stage.shot!="":return
 if is_instance_valid(stage.career_game):return stage.career_game.persist_appearance()
 var file=FileAccess.open("user://one-look.json",FileAccess.WRITE)
 if file:file.store_string(JSON.stringify(state))
 return file!=null
func save():
 var saved= ("Черновик сохранён" if is_instance_valid(stage.career_game) and not stage.career_game.is_created() else "Образ сохранён")
 save_btn.text=saved if persist() else "Ошибка сохранения"
 notice=1.6
func _process(dt):
 if notice>0:
  notice-=dt
  if notice<=0 and is_instance_valid(save_btn):save_btn.text="Сохранить образ"
func choose(k,v):
 if state[k]==v and not lookbook.conflicts(k):return
 checkpoint()
 lookbook.legacy_clear(k)
 state[k]=v
 if k=="vest":layer_color=false
 if k=="rider":layer_color=v
 if k=="vest" and v in [3,4]:state.rider=false
 if k=="rider" and v and state.vest in [3,4]:state.vest=1
 if k=="top":state.color=[0,0,1,0,1,8][v]
 commit()
func navigate(i,group=false):
 lookbook.visible=false
 layer_color=false
 if group:category=i
 else:page=i
 stage.target=[1.91,.52,.94,1.91,1.91][page]
 stage.aim=[.865,1.51,1.394,.865,.865][page]
 if page==3:frame_body()
 if is_instance_valid(stage.career_game) and not stage.career_game.is_created():persist_draft()
 refresh()
func palette(k,arr,title,y):
 label(pane,title,26,y,540,28,20,muted)
 for i in arr.size():
  var b=button(pane,"",29+i*49,y+39,43,43)
  for mode in ["normal","hover","pressed"]:
   b.add_theme_stylebox_override(mode,box(Color(arr[i]),24,mint if i==state[k] else ATELIER.EDGE,3 if i==state[k] else 1))
  b.tooltip_text=title+" · "+str(i+1)
  b.pressed.connect(choose.bind(k,i))
func slider(k,title,y,reset=false):
 label(pane,title,27,y,440,27,19)
 var value=label(pane,str(state[k]),470 if reset else 527,y,42,27,18,mint)
 if reset:
  button(pane,"↺",514,y+4,52,44,false,23).pressed.connect(choose.bind(k,stage.morphs.defaults[k]))
 var s=HSlider.new()
 s.value=state[k]
 ATELIER.slider(s)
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
 for child in root.get_children():
  if child!=pane:child.visible=not lookbook.visible
 pane.position.x=0 if lookbook.visible and not lookbook.shelf else 675
 if is_instance_valid(lookbook_button):lookbook_button.visible=not lookbook.visible and not is_instance_valid(stage.career_game)
 for n in pane.get_children():
  pane.remove_child(n)
  n.queue_free()
 if lookbook.visible and not lookbook.shelf:
  lookbook.fitting()
  return
 var bg=Panel.new()
 bg.add_theme_stylebox_override("panel",ATELIER.card(Color("#2a2446f5")))
 place(pane,bg,0,8,594,700)
 if lookbook.visible:
  lookbook.draw()
  return
 ATELIER.rule(pane,Vector2(26,8),62,true)
 ATELIER.rule(pane,Vector2(26,111),542)
 label(pane,"Создание персонажа",26,20,460,32,18,muted)
 var chapter=label(pane,"%02d / %02d" % [page+1,SECTIONS.size()],460,20,106,32,16,mint,true)
 chapter.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 label(pane,SECTIONS[page],24,55,540,55,37,paper,true)
 for i in section_buttons.size():
  var tab=section_buttons[i]
  var selected=i==page
  ATELIER.button(tab,selected,15,true)
 match page:
  0:
   label(pane,"Имя персонажа",27,136,500,32)
   var field=LineEdit.new()
   field.text=state.name
   field.max_length=28
   field.add_theme_font_size_override("font_size",22)
   ATELIER.field(field)
   field.focus_entered.connect(func():initial_name=state.name)
   field.text_changed.connect(func(v):
    if state.name==initial_name:checkpoint()
    state.name=v
    persist())
   place(pane,field,27,176,540,50)
   palette("skin",stage.tones,"Оттенок кожи",248)
   palette("eye",stage.eyes,"Цвет глаз",359)
   label(pane,"Качество графики",27,474,530,29)
   button(pane,"Настройки графики",27,513,542,48,false,19).pressed.connect(stage.graphics.open)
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
   if page==3 and morph_tab[3]==0:
    label(pane,"Тип фигуры",27,439,530,30,19,muted)
    var x=25
    for title in stage.morphs.PHYSIQUES:
     var w={"Стройная":138,"Атлетичная":161,"Пышная":134,"Груша":117}[title]
     button(pane,title,x,478,w-5,49,false,16).pressed.connect(physique.bind(title))
     x+=w
   presets(565)
  2:
   for i in 2:
    var tab=button(pane,["Причёска и цвет","Длина и объём"][i],24+275*i,125,267,46,hair_tab==i,18)
    tab.pressed.connect(func():hair_tab=i;persist_draft();refresh())
   if hair_tab==0:
    for i in stage.styles.NAMES.size():
     button(pane,stage.styles.NAMES[i],24+110*i,200,105,47,state.hair==i,17).pressed.connect(choose.bind("hair",i))
    palette("hue",stage.hairs,"Основной цвет",274)
    palette("tips",stage.hairs,"Цвет кончиков",384)
   else:
    var fields={"length":"Длина","volume":"Объём","density":"Густота прядей","roots":"Затемнение корней","ombre":"Омбре"}
    var y=192
    for k in fields:
     slider(k,fields[k],y)
     y+=78
  4:
   if is_instance_valid(stage.career_game):
    stage.career_game.draw_starter(self)
   else:
    legacy_style()
 var next_section=page+1
 if next_section<SECTIONS.size():
  button(pane,"Далее · "+SECTIONS[next_section],294,624,275,56,true,19).pressed.connect(navigate.bind(next_section))
 var play=is_instance_valid(stage.career_game) and next_section==SECTIONS.size()
 save_btn=button(pane,"Начать игру" if play else "Сохранить образ",24,624,256 if next_section<SECTIONS.size() else 545,56,next_section==SECTIONS.size(),20)
 if play:save_btn.pressed.connect(stage.career_game.confirm_creation)
 else:save_btn.pressed.connect(save)

func legacy_style():
   var cat_w=[88,84,100,151,107]
   var cat_x=24
   for i in 5:
    button(pane,["Верх","Низ","Обувь","Аксессуары","Для ног"][i],cat_x,128,cat_w[i],41,i==category,17).pressed.connect(navigate.bind(i,true))
    cat_x+=cat_w[i]+4
   if category==0:
    tops()
   elif category==4:
    legwear()
   elif category==3:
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
   elif category in [1,2]:
    button(pane,"Бельё",404,409,165,92).pressed.connect(underwear)
func legwear():
 label(pane,"Колготки и чулки",26,181,540,34,24,paper,true)
 label(pane,"Отдельный слой под одеждой и обувью",27,220,540,27,17,muted)
 var titles=["Без слоя","Колготки","Чулки"]
 var icons=[preload("res://data/hosiery/none.svg"),preload("res://data/hosiery/tights.svg"),preload("res://data/hosiery/stockings.svg")]
 for i in 3:
  var active=state.hosiery==i
  var tile=button(pane,titles[i],24+i*184,263,175,140,false,18)
  for mode in ["normal","hover","pressed"]:
   var dark=Color("224048") if active else (Color("273a4b") if mode!="normal" else Color("20303e"))
   var style=box(dark,17,mint if active else Color("3c4b59"),3 if active else 1)
   style.content_margin_top=92
   style.content_margin_bottom=3
   tile.add_theme_stylebox_override(mode,style)
   tile.add_theme_color_override("font"+("" if mode=="normal" else "_"+mode)+"_color",mint if active else paper)
  var image=TextureRect.new()
  image.texture=icons[i]
  image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  image.mouse_filter=Control.MOUSE_FILTER_IGNORE
  place(tile,image,29,8,117,88)
  if active:label(tile,"✓",147,3,22,28,19,mint,true)
  tile.pressed.connect(choose.bind("hosiery",i))
 if state.hosiery==0:
  label(pane,"Сейчас ноги без дополнительного слоя.",27,433,540,54,18,muted)
  return
 label(pane,"Оттенок ткани",27,428,490,32,20,muted)
 var shades=["Графит","Какао","Синий дым"]
 for i in 3:
  var active=state.hosiery_color==i
  var b=button(pane,shades[i],24+i*184,473,175,49,active,16)
  var chip=Panel.new()
  chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
  chip.add_theme_stylebox_override("panel",box(Color(stage.HOSIERY_COLORS[i]),8,Color("8a94a4"),1))
  place(b,chip,7,16,15,15)
  b.pressed.connect(choose.bind("hosiery_color",i))
 label(pane,"Тонкий трикотаж до талии" if state.hosiery==1 else "Тонкий трикотаж с плотной манжетой",27,533,540,35,17,muted)

func card(icon,title,key,value,y):
 var active=state[key]==value
 var b=button(pane,title+("  ·  Снять" if active else "  ·  Надеть"),24,y,368,92,active,17)
 b.icon=wardrobe_icon(icon)
 b.expand_icon=true
 b.add_theme_constant_override("icon_max_width",78)
 b.pressed.connect(choose.bind(key,type_convert(0,typeof(value)) if active else value))

func underwear():
 checkpoint()
 lookbook.clear_new()
 state.merge({"vest":0,"foot":0,"denims":0,"rider":false,"belt":false,"watch":false,"chain":false},true)
 commit()

func street():
 checkpoint()
 lookbook.clear_new()
 state.merge({"vest":3,"foot":3,"denims":3,"rider":false,"belt":false,"color":0,"trouser":0,"trainer":0},true)
 commit()


func campus():
 checkpoint()
 lookbook.clear_new()
 state.merge({"vest":4,"foot":4,"denims":4,"rider":false,"belt":false,"color":0,"trouser":0,"trainer":0},true)
 commit()

func wardrobe_icon(key:String) -> Texture2D:
 var base="res://data/"+key
 return load(base+".png" if ResourceLoader.exists(base+".png") else base+".jpg")

func select_linen(upper):
 checkpoint()
 lookbook.legacy_clear("vest" if upper else "denims")
 if upper:
  state.satin_top=not (state.satin_top and state.vest==0)
  state.vest=0
  state.rider=false
 else:
  state.satin_bottom=not (state.satin_bottom and state.denims==0)
  state.denims=0
  state.belt=false
 commit()

# The apartment now has exactly one entry and one perspective camera.
func enter_home():
 if not root.visible or is_instance_valid(stage.roam):return
 if is_instance_valid(stage.career_game) and not stage.career_game.is_created():return
 preview(false)
 drag=false;touches.clear();attention_tap.cancel();stage.expression.touch_left=0.
 stage.roam=preload("res://thirdperson.gd").new()
 stage.roam.stage=stage
 stage.add_child(stage.roam)

func tops():
 var keys=["Haze","Rider","Cloud","shirt","Noir",""]
 var titles=["Худи","Куртка","Оверсайз","Футболка","Топ","Снять верх"]
 var ids=[4,-1,3,2,1,0]
 for i in 6:
  var active=state.rider if i==1 else state.vest==ids[i] and (i!=5 or not state.rider)
  var tile=button(pane,"",24+(i%3)*184,181+int(i/3.)*144,174,134,false)
  tile.add_theme_stylebox_override("normal",box(Color("234249" if active else "233441"),17,mint if active else Color("37495a"),3 if active else 1))
  if i!=5:
   var pic=TextureRect.new()
   pic.texture=wardrobe_icon(keys[i])
   pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
   place(tile,pic,8,4,158,96)
  else:
   label(tile,"×",0,6,174,90,48,muted).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  label(tile,titles[i],0,99,174,30,17,mint if active else paper,active).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  if active:label(tile,"✓",146,4,23,26,20,mint,true)
  if i==1:tile.pressed.connect(choose.bind("rider",not state.rider))
  elif i==5:tile.pressed.connect(clear_top)
  else:tile.pressed.connect(choose.bind("vest",0 if active else ids[i]))
 if state.rider:
  button(pane,"Цвет верха",24,473,263,42,not layer_color,17).pressed.connect(pick_layer.bind(false))
  button(pane,"Цвет куртки",300,473,263,42,layer_color,17).pressed.connect(pick_layer.bind(true))
 elif state.vest in [3,4]:
  label(pane,"Куртка заменит эту вещь на топ",26,470,540,36,17,muted)
 else:
  label(pane,"Верх и куртка",26,470,540,36,18,muted)
 if not state.rider:
  button(pane,"Бельё",435,471,130,42,false,17).pressed.connect(underwear)
 palette("leather" if state.rider and layer_color else "color",stage.colors,"Цвет куртки" if state.rider and layer_color else "Цвет верха",520)

func clear_top():
 checkpoint()
 lookbook.legacy_clear("vest")
 lookbook.legacy_clear("rider")
 state.vest=0
 state.rider=false
 layer_color=false
 commit()

func pick_layer(on):
 layer_color=on
 refresh()
