extends RefCounted
# Clothing is a separate save domain: loading an outfit never changes One's face,
# proportions, hair, renderer quality or the player's existing single-look save.
const WardrobeMigration=preload("res://career/wardrobe_migration61.gd")
const SAVE="user://atelier-looks-v1.json"
const SLOTS=["batch_top","batch_bottom","batch_outer","batch_extra"]
const KEYS=["kittydreams","pinkcozy","rehearsal62","vest","denims","foot","rider","belt","chain","watch","hosiery","hosiery_color","satin_top","satin_bottom","linen","color","trouser","trainer","leather","strap","top","bottom","shoe"]
const STYLES={"all":"Все стили","casual":"Повседневная","sport":"Спортивная","home":"Домашняя","business":"Деловая","evening":"Вечерняя","outerwear":"Верхняя одежда","accessories":"Аксессуары"}
const TYPES={"all":"Все предметы","top":"Верх","bottom":"Низ","outer":"Верхний слой","dress":"Платья","shoe":"Обувь","extra":"Аксессуары"}
# title, setting, value, actual rendered catalog image, style tags, item type
const OLD=[
 ["Худи","vest",4,"Haze","casual sport","top"],["Оверсайз","vest",3,"Cloud","casual home","top"],
 ["Топ","vest",1,"Noir","casual evening","top"],["Футболка","vest",2,"shirt","casual sport home","top"],
 ["Куртка","rider",true,"Rider","outerwear casual","outer"],["Легинсы","denims",5,"Contour","sport casual","bottom"],
 ["Плиссированная юбка","denims",4,"Muse","casual business","bottom"],["Джинсы","denims",3,"Jeans","casual","bottom"],
 ["Шорты с бахромой","denims",1,"Riviera","casual","bottom"],["Шорты","denims",2,"shorts","casual sport home","bottom"],
 ["Массивные кроссовки","foot",4,"Stride","sport casual","shoe"],["Высокие кеды","foot",3,"Court","casual","shoe"],
 ["Белые кеды","foot",1,"Ivory","casual","shoe"],["Кроссовки","foot",2,"sneakers","sport casual","shoe"],
 ["Ремень","belt",true,"Jade","accessories casual business","extra"],["Цепочка","chain",true,"chain","accessories evening","extra"],
 ["Браслет","watch",true,"cuff","accessories casual","extra"]]
var owner_ref:WeakRef
var ui:
 get:return owner_ref.get_ref()
var visible=false
var shelf=false
var style="all"
var kind="all"
var strip_offset=0
var collapsed=false
var editor_view=[]
var chosen=""
var trim=false
var message=""
var looks=[]
var items={}
var confirm_slot=-1
var draft_name=""

func setup(owner):
 owner_ref=weakref(owner)
 for r in OLD:
  var id=str(r[3])
  var tex="res://data/"+id
  tex=tex+".png" if ResourceLoader.exists(tex+".png") else tex+".jpg"
  if id in ["chain","cuff"]:tex="res://data/lookbook/"+id+".png"
  items[id]={"id":id,"name":r[0],"slot":r[1],"value":r[2],"thumb":tex,"styles":r[4].split(" "),"type":r[5]}
 load_catalog()
 read_looks()

func load_catalog():
 var path="res://data/batch1/catalog.json"
 if not ResourceLoader.exists(path):return
 var resource=load(path)
 if not resource is JSON:return
 var data=resource.data
 if data is Dictionary:data=data.get("items",[])
 if not data is Array:return
 # Insert the new capsule before the legacy collection.
 var fresh={}
 for r in data:
  if not r is Dictionary:continue
  var id=str(r.get("id",""))
  var key=str(r.get("slot",""))
  if id=="" or not key in SLOTS:continue
  var tags=[str(r.get("style","sport"))]
  if key=="batch_extra":tags.append("accessories")
  if key=="batch_outer":tags.append("outerwear")
  fresh[id]={"id":id,"name":str(r.get("name",id)),"slot":key,"value":id,"thumb":str(r.get("thumb","res://data/batch1/thumb_"+id+".jpg")),"styles":tags,"type":"dress" if id=="tennisdress" else key.trim_prefix("batch_")}
 fresh.merge(items,false)
 items=fresh

func open():
 visible=true
 shelf=false
 message=""
 ui.notice=0.
 editor_view=[ui.stage.target,ui.stage.aim]
 collapsed=false
 focus_item("top" if kind=="all" else kind)
 ui.refresh()

func close():
 visible=false
 ui.stage.target=editor_view[0]
 ui.stage.aim=editor_view[1]
 ui.refresh()

func select_shelf(on):
 shelf=on
 focus_item("all" if on else kind)
 confirm_slot=-1
 message=""
 ui.refresh()

func set_style(s):
 style=s if STYLES.has(s) else "all"
 chosen=""
 strip_offset=0
 message=""
 ui.refresh()

func set_kind(s):
 kind=s
 focus_item(kind)
 chosen=""
 strip_offset=0
 message=""
 ui.refresh()

func focus_item(category):
 match category:
  "top","outer","extra":
   ui.stage.target=1.17
   ui.stage.aim=1.22
  "shoe":
   ui.stage.target=.86
   ui.stage.aim=.12
  "bottom":
   ui.stage.target=1.45
   ui.stage.aim=.43
  _:
   ui.stage.target=2.14
   ui.stage.aim=.82

func drawer_y():
 return 650 if collapsed else 518

func toggle_drawer():
 collapsed=not collapsed
 ui.refresh()

func full_length():
 collapsed=true
 focus_item("all")
 ui.refresh()

func rows()->Array:
 var out=[]
 for v in items.values():
  if (style=="all" or style in v.styles) and (kind=="all" or kind==v.type):out.append(v)
 return out

const COVERED_BY_REHEARSAL=["vest","denims","foot","rider","belt","hosiery","satin_top","satin_bottom","batch_top","batch_bottom","batch_outer"]

func equipped(s,v):
 # A visible overlay may retain a paid underlying look to restore when removed.
 if s.get("kittydreams",false) and (v.slot in COVERED_BY_REHEARSAL or v.slot in ["pinkcozy","rehearsal62","watch","chain"]):return false
 if s.get("pinkcozy",false) and (v.slot in COVERED_BY_REHEARSAL or v.slot in ["rehearsal62","watch","chain"]):return false
 if s.get("rehearsal62",false) and v.slot in COVERED_BY_REHEARSAL:return false
 return s.get(v.slot)==v.value

func conflicts(k):
 var s=ui.state
 return (k in ["vest","rider"] and (s.get("batch_top","")!="" or s.get("batch_outer","")!="")) or (k in ["denims","belt"] and (s.get("batch_bottom","")!="" or s.get("batch_top","")=="tennisdress"))
func clear_new():
 ui.state["kittydreams"]=false
 ui.state["pinkcozy"]=false
 ui.state["rehearsal62"]=false
 for k in SLOTS:
  if ui.state.has(k):ui.state[k]=""
func legacy_clear(k):
 var s=ui.state
 if k in ["vest","rider"]:
  if s.has("batch_top"):s.batch_top=""
  if s.has("batch_outer"):s.batch_outer=""
 elif k in ["denims","belt"]:
  if s.has("batch_bottom"):s.batch_bottom=""
  if s.get("batch_top","")=="tennisdress":s.batch_top=""

func apply_item(s,v):
 var k=v.slot
 var id=v.id
 if not s.has(k):return false
 # Preserve the exact under-look (including either already-owned older set).
 # Accepting, removing, previewing and cancelling use the ordinary lookbook snapshots.
 if k=="kittydreams":
  s[k]=true
  return true
 if k in COVERED_BY_REHEARSAL or k in ["pinkcozy","rehearsal62","watch","chain"]:s["kittydreams"]=false
 # Pink Cozy is a reversible overlay, including when the old look was a paid set.
 if k=="pinkcozy":
  s[k]=true
  return true
 if k in COVERED_BY_REHEARSAL or k in ["rehearsal62","watch","chain"]:s["pinkcozy"]=false
 if k=="rehearsal62":
  s[k]=true
  return true
 if k in COVERED_BY_REHEARSAL:s["rehearsal62"]=false
 if k=="batch_top":
  s.vest=0
  s.rider=false
  s.batch_outer=""
  if id=="tennisdress":
   s.denims=0
   s.belt=false
   s.batch_bottom=""
 elif k=="batch_bottom":
  s.denims=0
  s.belt=false
  if s.get("batch_top","")=="tennisdress":s.batch_top=""
 elif k=="batch_outer":
  s.rider=false
  if s.get("batch_top","")=="tennisdress":s.batch_top=""
  if s.vest in [3,4]:s.vest=1
 elif not k in SLOTS:
  legacy_clear(k)
  if k=="vest" and v.value in [3,4]:s.rider=false
  if k=="rider" and s.vest in [3,4]:s.vest=1
 s[k]=v.value
 return true

func pick(id):
 if not items.has(id):return
 var v=items[id]
 if not ui.state.has(v.slot):return
 if not items.has(chosen) or items[chosen].type!=v.type:focus_item(v.type)
 chosen=id
 trim=false
 message=""
 if not equipped(ui.state,v) or conflicts(v.slot):
  ui.checkpoint()
  apply_item(ui.state,v)
  ui.commit()
 else:ui.refresh()

func take_off():
 if not items.has(chosen):return
 var v=items[chosen]
 if ui.state.get(v.slot)!=v.value:return
 ui.checkpoint()
 ui.state[v.slot]=type_convert("",typeof(v.value)) if v.slot in SLOTS else type_convert(0,typeof(v.value))
 chosen=""
 ui.commit()

func color_key(v):
 if v.slot in SLOTS:return v.slot+("_detail" if trim else "_primary")
 return {"vest":"color","denims":"trouser","foot":"trainer","rider":"leather","belt":"strap"}.get(v.slot,"")

func set_trim(on):
 trim=on
 ui.refresh()

func tint(index):
 if not items.has(chosen):return
 var k=color_key(items[chosen])
 if not ui.state.has(k) or ui.state[k]==index:return
 ui.checkpoint()
 ui.state[k]=index
 ui.commit()

func mix_outfit():
 # A single atomic history step. Generate only from complete, compatible recipe
 # families, never independent random slots that would layer a jacket over a dress.
 var s=ui.state
 ui.checkpoint()
 clear_new()
 var tops=["Haze","Cloud","Noir","shirt"]
 var bottoms=["Contour","Muse","Jeans","Riviera","shorts"]
 var shoes=["Stride","Court","Ivory","sneakers"]
 if items.has("tennisdress") and items.has("sportbra"):
  tops.append_array(["sportbra","tennisdress"])
 if style=="sport":
  tops=["Haze","shirt"];bottoms=["Contour","shorts"];shoes=["Stride","sneakers"]
  for id in ["sportbra","tennisdress"]:
   if items.has(id):tops.append(id)
 elif style=="home":
  tops=["Cloud","shirt"];bottoms=["shorts"];shoes=[]
 elif style=="business":
  tops=["shirt","Noir"];bottoms=["Muse"];shoes=["Ivory","Court"]
 elif style=="evening":
  tops=["Noir"];bottoms=["Muse","Jeans"];shoes=["Ivory"]
 elif style=="outerwear":
  tops=["shirt","Noir"];bottoms=["Jeans","Muse"];shoes=["Court","Ivory"]
 var top=tops.pick_random()
 s.rider=false;s.belt=false;s.satin_top=false;s.satin_bottom=false
 apply_item(s,items[top])
 if top!="tennisdress":apply_item(s,items[bottoms.pick_random()])
 if shoes.is_empty():s.foot=0
 else:apply_item(s,items[shoes.pick_random()])
 if style=="outerwear":apply_item(s,items.Rider)
 s.chain=style=="evening" or (style in ["accessories","casual","all"] and randf()<.35)
 s.watch=randf()<.30
 if s.has("batch_extra") and top in ["sportbra","tennisdress"] and items.has("sunvisor") and randf()<.6:s.batch_extra="sunvisor"
 for k in ["color","trouser","trainer","leather","batch_top_primary","batch_top_detail","batch_extra_primary","batch_extra_detail"]:
  if s.has(k):s[k]=randi_range(0,ui.stage.colors.size()-1)
 chosen=top
 trim=false
 message="Комплект подобран"
 ui.commit()

func snapshot():
 var out={}
 for k in ui.state:
  if k in KEYS or str(k).begins_with("batch_"):out[k]=ui.state[k]
 return out

func read_looks():
 looks=[null,null,null,null]
 if not FileAccess.file_exists(SAVE):return
 var doc=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
 if not doc is Dictionary or doc.get("version",0)!=1 or not doc.get("looks") is Array:return
 for i in mini(4,doc.looks.size()):
  var rec=doc.looks[i]
  if rec is Dictionary and rec.get("name") is String and rec.get("wear") is Dictionary:
   WardrobeMigration.clean_wear(rec.wear)
   looks[i]={"name":rec.name.substr(0,24),"wear":rec.wear}

func write_looks():
 var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
 if not f:return false
 f.store_string(JSON.stringify({"version":1,"looks":looks}))
 f.flush()
 var ok=f.get_error()==OK
 f.close()
 return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))==OK

func store_slot(i):
 if i not in range(4):return
 if looks[i]!=null and confirm_slot!=i:
  confirm_slot=i
  message="Нажми «Подтвердить», чтобы заменить сохранённый образ."
  ui.refresh()
  return
 var title=draft_name.strip_edges().substr(0,24)
 if title=="":title=looks[i].name if looks[i]!=null else ("Образ %d"%(i+1))
 var before=looks[i]
 looks[i]={"name":title,"wear":snapshot()}
 if write_looks():message="Сохранено: "+title;draft_name=""
 else:
  looks[i]=before
  message="Не удалось записать образ."
 confirm_slot=-1
 ui.refresh()

func apply_slot(i):
 if i not in range(4) or looks[i]==null:return
 var valid=snapshot()
 ui.checkpoint()
 ui.state["kittydreams"]=false
 ui.state["pinkcozy"]=false
 ui.state["rehearsal62"]=false # Old saved looks predate the full outfit.
 for k in looks[i].wear:
  if valid.has(k):
   var val=type_convert(looks[i].wear[k],typeof(valid[k]))
   if k in SLOTS and val!="" and not items.has(val):val=""
   if k in ["color","trouser","trainer","leather","strap","linen"] or (str(k).begins_with("batch_") and (str(k).ends_with("_primary") or str(k).ends_with("_detail"))):
    val=clampi(int(val),0,ui.stage.colors.size()-1)
   ui.state[k]=val
 chosen=""
 confirm_slot=-1
 message="Надет: "+str(looks[i].name)
 ui.commit()

func dropdown(entries,selected,x,y,w,fn):
 var opt=OptionButton.new()
 opt.fit_to_longest_item=false
 opt.focus_mode=Control.FOCUS_NONE
 opt.add_theme_font_size_override("font_size",17)
 for mode in ["normal","pressed","hover"]:opt.add_theme_stylebox_override(mode,ui.box(Color("243141"),12,Color("455364"),1))
 for k in entries:
  opt.add_item(entries[k])
  if k==selected:opt.selected=opt.item_count-1
 opt.item_selected.connect(func(i):fn.call(entries.keys()[i]))
 ui.place(ui.pane,opt,x,y,w,46)

func tile(parent,v,x,y,w,h):
 var active=equipped(ui.state,v)
 var b=ui.button(parent,"",x,y,w,h,false)
 b.name="Item_"+str(v.id)
 b.clip_contents=true
 b.tooltip_text=v.name
 b.add_theme_stylebox_override("normal",ui.box(Color("203b3e") if active else Color("233241"),14,ui.mint if active else Color("3d4c5b"),2 if active else 1))
 var img=TextureRect.new()
 if ResourceLoader.exists(v.thumb):img.texture=load(v.thumb)
 img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 img.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.place(b,img,6,4,w-12,h-36)
 var card_title={"sportbra":"Спорт-топ","sunvisor":"Козырёк","Muse":"Юбка плиссе","Riviera":"Шорты с бахромой","Stride":"Массивные кеды"}.get(v.id,v.name)
 var text=ui.label(b,card_title,7,h-32,w-14,28,16,ui.mint if active else ui.paper,active)
 text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 text.clip_text=true
 text.size=Vector2(w-14,28)
 text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 if active:ui.label(b,"✓",w-26,5,21,21,16,ui.mint,true)
 b.pressed.connect(pick.bind(v.id))
 return b

func draw():
 var p=ui.pane
 ui.label(p,"АТЕЛЬЕ   /   КОЛЛЕКЦИЯ ONE",25,19,400,26,15,ui.mint,true)
 ui.label(p,"Гардероб",24,43,400,48,32,ui.paper,true)
 ui.button(p,"‹   Редактор",417,28,150,43,false,18).pressed.connect(close)
 ui.button(p,"Каталог",24,99,265,44,not shelf,19).pressed.connect(select_shelf.bind(false))
 ui.button(p,"Мои образы",300,99,266,44,shelf,19).pressed.connect(select_shelf.bind(true))
 draw_looks(p)

func fitting():
 var p=ui.pane
 ui.button(p,"‹  Редактор",22,18,145,48,false,18).pressed.connect(close)
 var title=ui.label(p,"Примерочная",185,12,350,55,32,ui.paper,true)
 title.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.button(p,"В полный рост",860,18,180,48,false,18).pressed.connect(full_length)
 ui.button(p,"Мои образы",1052,18,202,48,true,18).pressed.connect(select_shelf.bind(true))
 var undo=ui.button(p,"↶",22,84,54,46,false,24)
 undo.disabled=ui.previous.is_empty()
 undo.pressed.connect(ui.step_history.bind(false))
 var redo=ui.button(p,"↷",84,84,54,46,false,24)
 redo.disabled=ui.future.is_empty()
 redo.pressed.connect(ui.step_history.bind(true))
 var compare=ui.button(p,"До / после",22,142,116,44,false,16)
 compare.button_down.connect(ui.preview.bind(true))
 compare.button_up.connect(ui.preview.bind(false))
 var y=drawer_y()
 var tray=Panel.new()
 tray.add_theme_stylebox_override("panel",ui.box(Color("f4ebdc"),22))
 ui.place(p,tray,12,y,1256,720-y)
 dropdown(TYPES,kind,30,y+10,185,set_kind)
 dropdown(STYLES,style,226,y+10,198,set_style)
 var active=items.get(chosen)
 if active!=null and ui.state.get(active.slot)==active.value:
  var key=color_key(active)
  if ui.state.has(key):
   if active.slot in SLOTS:
    ui.button(p,"Детали" if trim else "Основа",435,y+10,94,46,true,16).pressed.connect(set_trim.bind(not trim))
   for i in ui.stage.colors.size():
    var swatch=ui.button(p,"",536+i*40,y+14,38,38)
    swatch.name="Dye%d"%i
    for mode in ["normal","hover","pressed"]:
     swatch.add_theme_stylebox_override(mode,ui.box(Color(ui.stage.colors[i]),18,Color("108575") if ui.state[key]==i else Color("857e76"),4 if ui.state[key]==i else 1))
    swatch.pressed.connect(tint.bind(i))
  ui.button(p,"Снять",985,y+10,84,46,false,16).pressed.connect(take_off)
 ui.button(p,"Развернуть" if collapsed else "Свернуть",1080,y+10,166,46,false,17).pressed.connect(toggle_drawer)
 if collapsed:return
 var strip=ScrollContainer.new()
 strip.name="GarmentStrip"
 strip.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
 strip.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 strip.scroll_deadzone=10
 ui.place(p,strip,30,y+63,1218,128)
 var cards=HBoxContainer.new()
 cards.add_theme_constant_override("separation",10)
 strip.add_child(cards)
 var filtered=rows()
 if filtered.is_empty():ui.label(cards,"В этой подборке нет вещей",0,0,320,109,18,ui.ink)
 for item in filtered:
  var card=tile(cards,item,0,0,192,109)
  card.custom_minimum_size=Vector2(192,109)
 var mix=ui.button(cards,"Случайный комплект",0,0,204,109,false,16)
 mix.custom_minimum_size=Vector2(204,109)
 mix.pressed.connect(mix_outfit)
 restore_strip(strip,strip_offset)

func restore_strip(strip,offset):
 # Wait for the card row to calculate its width before restoring the scroll.
 await ui.get_tree().process_frame
 await ui.get_tree().process_frame
 if not is_instance_valid(strip) or not strip.is_inside_tree():return
 strip.scroll_horizontal=offset
 strip.get_h_scroll_bar().value_changed.connect(func(value):
  if strip.is_inside_tree():strip_offset=int(value))

func draw_looks(p):
 ui.label(p,"Только одежда, украшения и их цвета.",26,156,540,35,18,ui.muted)
 var input=LineEdit.new()
 input.text=draft_name
 input.placeholder_text="Название для нового образа"
 input.max_length=24
 input.add_theme_font_size_override("font_size",19)
 input.text_changed.connect(func(text):draft_name=text;confirm_slot=-1)
 ui.place(p,input,24,204,542,50)
 for i in 4:
  var row=Panel.new()
  row.mouse_filter=Control.MOUSE_FILTER_IGNORE
  row.add_theme_stylebox_override("panel",ui.box(Color("20303d"),13,Color("394b58"),1))
  ui.place(p,row,24,278+i*74,542,65)
  var has=looks[i]!=null
  ui.label(row,"%02d"%(i+1),12,14,40,36,16,ui.mint,true)
  var name_label=ui.label(row,looks[i].name if has else "Свободно",58,11,213,41,18,ui.paper if has else ui.muted,has)
  name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  if has:ui.button(row,"Надеть",270,10,106,44,false,17).pressed.connect(apply_slot.bind(i))
  var store_btn=ui.button(row,("Подтвердить" if confirm_slot==i else "Заменить") if has else "Записать",384,10,146,44,not has or confirm_slot==i,17)
  store_btn.name="Save%d"%i
  store_btn.pressed.connect(store_slot.bind(i))
 ui.label(p,message if message!="" else "Четыре слота · сохранение на устройстве",26,595,540,56,17,ui.muted)
