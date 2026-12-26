extends Node
## Composes life, career and apartment. Gameplay state lives in life.gd, not in panels.
const Life=preload("res://career/life.gd")
const Channel=preload("res://career/channel.gd")
const Social=preload("res://career/social_platforms57.gd")
const Donations=preload("res://career/donations57.gd")
const Moderation=preload("res://career/live_moderation57.gd")
const StreamWebcam=preload("res://career/stream_webcam57.gd")
const Phone=preload("res://career/phone.gd")
const Desktop=preload("res://career/desktop.gd")
const Closet=preload("res://career/closet.gd")
const MirrorSalon=preload("res://career/mirror_salon.gd")
const HomeSkin=preload("res://career/home_skin.gd")
const HOME_BED=preload("res://data/ui57/home/rest.svg")
const HOME_FRIDGE=preload("res://data/ui57/home/fridge.svg")
const FREE=["shirt","Noir","shorts","sneakers"]
const TITLES={"desk":"Компьютер","fridge":"Холодильник","bed":"Кровать","closet":"Гардероб","toilet":"Туалет","shower":"Душ","mirror":"Зеркало"}
const BATHROOM_ICONS={
 "toilet":preload("res://data/ui57/home/toilet.svg"),
 "shower":preload("res://data/ui57/home/shower.svg"),
}
const COST={"kittydreams":4700,"pinkcozy":5000,"rehearsal62":7500,"Haze":950,"Cloud":670,"Rider":1490,"Contour":790,"Muse":970,"Jeans":890,"Riviera":620,"Stride":1450,"Court":1190,"Ivory":840,"Jade":490,"chain":750,"cuff":540,"sportbra":700,"sunvisor":440,"tennisdress":1470,"tights":420,"stockings":470,"linen_top":570,"linen_bottom":440}
const KIND={"set":"Комплекты","top":"Верх","bottom":"Низ","shoe":"Обувь","outer":"Верхняя одежда","extra":"Аксессуары","dress":"Платья","layers":"Бельё и слои"}
var life=Life.new()
var audio_session:Node
var channel
var social
var stream_webcam:Node
var stage
var roam
var phone
var pc
var closet
var salon
var overlay:Control
var sheet:Control
var stack:VBoxContainer
var start_dialog:ConfirmationDialog
var nearby:=""
var current_panel:=""
var last_pose:=""
var previous_activity:=""
var bed_phase:=""
var minute_seen:=-1
var items:Dictionary={}
var cached_text:=""
var start_warn:=""
var start_mode63:=""
var last_notice:Dictionary={}
var toast_seconds:=0.0
var wardrobe_preview:=false
var _sms_due:=true
var _donations_dirty:=false
var _moderation_dirty:=false
var _indexed_publications:Array=[]
var _linked_videos:Dictionary={}

func _install_pinkcozy_glyph():
 # Some Android system fonts predate Unicode 15. Ship just one original COLR glyph;
 # other glyphs, Russian text and existing font metrics remain untouched.
 var heart=load("res://data/pinkcozy/pinkheart.ttf") as Font
 if not heart:return
 var probe:=Label.new()
 var fonts:Array=[ThemeDB.fallback_font,probe.get_theme_font("font","Label"),probe.get_theme_font("font","Button")]
 probe.free()
 for font in fonts:
  if font and heart not in font.fallbacks:
   var chain:Array[Font]=font.fallbacks.duplicate()
   chain.push_front(heart);font.fallbacks=chain

func setup(owner):
 _install_pinkcozy_glyph()
 stage=owner
 channel=Channel.new(life)
 social=Social.new(life)
 life.background_autosave=true
 life.minute_hook=_on_career_minute
 if life.load_game() and is_created():
  var appearance:Variant=life.s.profile.get("appearance",{})
  if appearance is Dictionary:
   for key in stage.state:
    if appearance.has(key):stage.state[key]=type_convert(appearance[key],typeof(stage.state[key]))
  stage.state.kittydreams=false
  stage.state.pinkcozy=false
  stage.state.rehearsal62=false # Committed wardrobe, not the creation portrait, is authoritative.
  stage.apply()
 else:
  apply_starter()
 # Anchor any pre-webcam live chat at the imported checkpoint, before the
 # first accelerated tick, instead of skipping its first live interval.
 social.advance(int(life.s.minute))

func boot():
 # One indivisible purchase. No component is listed separately or granted at creation.
 items={"kittydreams":{"id":"kittydreams","name":"Kitty Dreams","slot":"kittydreams","value":true,"type":"set","detail":"Укороченный свитшот, розовые брюки с бантом и молочные плюшевые тапочки","styles":["home","casual"],"thumb":"res://data/kitty/preview.jpg"},"pinkcozy":{"id":"pinkcozy","name":"Pink Cozy 🩷","slot":"pinkcozy","value":true,"type":"set","detail":"Худи Silhouette с мягкой талией и полупрозрачные чёрные колготки","styles":["casual","home"],"thumb":"res://data/pinkcozy/preview.jpg"},"rehearsal62":{"id":"rehearsal62","name":"После репетиции","slot":"rehearsal62","value":true,"type":"set","detail":"Сливовый топ, графитовые легинсы и кроссовки айвори","styles":["sport"],"thumb":"res://data/rehearsal62/preview.jpg"}}
 items.merge(stage.panel.lookbook.items.duplicate(true),false)
 for row in [["tights","Колготки","hosiery",1,"res://data/hosiery/tights.svg"],["stockings","Чулки","hosiery",2,"res://data/hosiery/stockings.svg"],["linen_top","Мягкий бра","satin_top",true,"res://data/rehearsal62/linen_top63.png"],["linen_bottom","Комплект Iris · низ","satin_bottom",true,"res://data/rehearsal62/linen_bottom63.png"]]:
  items[row[0]]={"id":row[0],"name":row[1],"slot":row[2],"value":row[3],"thumb":row[4],"type":"layers","styles":["home"]}
 if is_created():apply_saved_wear()
 if "--legacy56" in OS.get_cmdline_user_args():
  if is_created():call_deferred("open_world")
 else:
  audio_session=load("res://audio/session.gd").new()
  add_child(audio_session)
  audio_session.setup(self)

func is_created()->bool:
 return bool(life.s.profile.get("created",false))

func apply_starter():
 stage.state.merge({"kittydreams":false,"pinkcozy":false,"rehearsal62":false,"vest":2,"denims":2,"foot":2,"satin_top":false,"satin_bottom":false,"rider":false,"belt":false,"chain":false,"watch":false,"hosiery":0,"batch_top":"","batch_bottom":"","batch_outer":"","batch_extra":""},true)
 stage.apply()

func persist_appearance()->bool:
 if not is_created():
  return stage.panel.persist_draft()
 return save_wear()

func draw_starter(editor):
 editor.label(editor.pane,"Бесплатный стартовый набор",26,137,540,36,23,editor.paper,true)
 editor.label(editor.pane,"Остальное можно купить в игре и надеть через шкаф",26,178,540,35,17,editor.muted)
 var opts=[["Футболка","shirt",2],["Топ","Noir",1]]
 for i in opts.size():
  var b=editor.button(editor.pane,opts[i][0],26+i*270,228,255,112,int(stage.state.vest)==opts[i][2],19)
  b.icon=editor.wardrobe_icon(opts[i][1]);b.expand_icon=true
  b.pressed.connect(editor.choose.bind("vest",opts[i][2]))
 editor.palette("color",stage.colors,"Цвет верха",362)

func confirm_creation():
 if is_created() or is_instance_valid(start_dialog):return
 start_mode63=""
 start_warn=str(stage.state.name).strip_edges().substr(0,28)
 start_dialog=ConfirmationDialog.new()
 start_dialog.title="Новая жизнь в Ателье"
 start_dialog.dialog_text="" if not start_warn.is_empty() else "Введите имя персонажа на вкладке «Общее»."
 if not start_warn.is_empty():
  var options:=VBoxContainer.new()
  options.name="StartMode63";options.add_theme_constant_override("separation",8)
  start_dialog.add_child(options)
  options.add_child(HomeSkin.label("Новая игра: %s" % start_warn,20,HomeSkin.INK))
  var choices:=HBoxContainer.new();options.add_child(choices)
  var group:=ButtonGroup.new()
  for pair in [["career","Карьера · 1 200 ₽"],["sandbox","Песочница · 100 000 ₽"]]:
   var b:=Button.new();b.text=pair[1];b.name="CareerMode" if pair[0]=="career" else "SandboxMode"
   b.toggle_mode=true;b.button_group=group;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   HomeSkin.button(b,"raised");b.focus_mode=Control.FOCUS_ALL;choices.add_child(b)
   b.pressed.connect(_select_start_mode.bind(pair[0]))
  var detail:=HomeSkin.label("Карьера: доход от выпусков, рекламы и заказов. Песочница: большой тестовый бюджет. В обоих режимах доступны все действия.",16,HomeSkin.MUTED)
  detail.custom_minimum_size.x=495;detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;options.add_child(detail)
  var after:=HomeSkin.label("После старта лицо и телосложение фиксируются. Причёску меняй у зеркала, одежду — в шкафу.",15,HomeSkin.MUTED)
  after.custom_minimum_size.x=495;after.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;options.add_child(after)
  start_dialog.get_ok_button().disabled=true
 start_dialog.ok_button_text="Выбери режим" if not start_warn.is_empty() else "Вернуться"
 start_dialog.cancel_button_text="Отмена"
 start_dialog.wrap_controls=false
 start_dialog.min_size=Vector2i(550,265)
 start_dialog.confirmed.connect(_finish_creation)
 start_dialog.canceled.connect(_retire_dialog)
 add_child(start_dialog)
 HomeSkin.confirmation(start_dialog)
 var proceed:=start_dialog.get_ok_button()
 proceed.custom_minimum_size.x=168
 proceed.add_theme_stylebox_override("disabled",HomeSkin.surface(HomeSkin.PLUM,HomeSkin.EDGE,15,12.0,1,0))
 proceed.add_theme_color_override("font_disabled_color",HomeSkin.MUTED)
 start_dialog.popup_centered(Vector2i(566,320))

func _select_start_mode(mode:String):
 if not is_instance_valid(start_dialog) or mode not in ["career","sandbox"]:return
 start_mode63=mode
 start_dialog.ok_button_text="Начать карьеру" if mode=="career" else "Начать в песочнице"
 start_dialog.get_ok_button().disabled=false

func _retire_dialog():
 if is_instance_valid(start_dialog):start_dialog.queue_free()
 start_dialog=null

func _finish_creation():
 if start_warn.is_empty() or is_created():
  _retire_dialog()
  return
 if start_mode63 not in ["career","sandbox"]:return
 _retire_dialog()
 stage.state.name=start_warn
 # A creator-look file is not proof of purchase. New careers always start without Kitty.
 if stage.state.get("kittydreams",false):
  stage.state.kittydreams=false
  stage.apply()
 if not life.create_profile63(start_mode63,stage.state,{"owned":FREE.duplicate(),"wear":stage.panel.lookbook.snapshot()}):
  OS.alert("Не удалось записать сохранение. Освободи место и попробуй снова.","Сохранение")
  return
 stage.panel.clear_draft()
 open_world()

func open_world():
 if not is_created() or is_instance_valid(roam):return
 stage.panel.enter_home()
 roam=stage.roam
 if not is_instance_valid(roam):return
 roam.hud.enable_career(is_instance_valid(audio_session))
 roam.hud.open_phone.connect(open_phone.bind("home"))
 var overlay_layer=CanvasLayer.new();overlay_layer.layer=21
 add_child(overlay_layer)
 phone=Phone.new();overlay_layer.add_child(phone)
 phone.setup(life,channel,shop_clothes,buy_clothes)
 phone.setup_social(social_snapshot,social_action_from_phone)
 phone.setup_donations(donation_snapshot,donation_action)
 phone.dismissed.connect(_sync_input)
 life.sms_changed.connect(_refresh_sms_badge)
 pc=Desktop.new();overlay_layer.add_child(pc);pc.setup(life,channel)
 pc.setup_social(social_snapshot,social_action)
 pc.closed.connect(_sync_input)
 pc.food_requested.connect(open_phone.bind("food"))
 closet=Closet.new();overlay_layer.add_child(closet);closet.setup(self)
 closet.dismissed.connect(_closet_closed)
 salon=MirrorSalon.new();overlay_layer.add_child(salon);salon.setup(self)
 salon.dismissed.connect(_sync_input)
 overlay=Control.new();overlay_layer.add_child(overlay)
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.mouse_filter=Control.MOUSE_FILTER_STOP
 overlay.hide()
 if not life.s.notices.is_empty():last_notice=life.s.notices.back().duplicate()
 if life.s.profile.get("guide63",false) and life.s.career.get("publications",[]).is_empty():
  roam.hud.career_notice("Первый выпуск: подойди к компьютеру и открой видеостудию.")
  toast_seconds=8.0
 if is_instance_valid(audio_session):audio_session.bind_room(roam)
 _sync_phone_messages(true)
 _refresh_sms_badge()
 _refresh_hud(true)
 if life.is_busy():_apply_activity()

func towel_mode() -> bool:
 return bool(life.s.get("towel_mode",false))

func apply_towel_mode() -> void:
 stage.set_towel_mode(towel_mode() and not wardrobe_preview)

func set_wardrobe_preview(active: bool) -> void:
 wardrobe_preview=active and is_instance_valid(closet) and closet.visible
 apply_towel_mode()

func view():
 return stage.state.duplicate(true)

func preview_appearance(candidate:Dictionary):
 stage.state.merge(candidate,true)
 stage.apply()

func sound(id:String,positioned:bool=false):
 if not is_instance_valid(audio_session):return
 if positioned:audio_session.cue_world(id)
 else:audio_session.cue(id)

func _closet_closed():
 sound("closet_close",true)
 if last_pose=="closet":_set_pose("closet_exit")
 _sync_input()

func _closet_pose_active()->bool:
 return last_pose in ["closet","closet_exit"]

func save_wear(dress_after_shower: bool=false)->bool:
 # Towel and outfit commit in one transaction. Other save paths do not
 # clear shower clothes and can never silently dress the character.
 for id in ["kittydreams","pinkcozy","rehearsal62"]:
  if stage.state.get(id,false) and id not in life.s.wardrobe.get("owned",[]):return false
 var old:Variant=life.s.wardrobe.get("wear",{})
 var changing: bool=dress_after_shower and towel_mode() and is_instance_valid(closet) and closet.visible
 life.s.wardrobe.wear=stage.panel.lookbook.snapshot()
 if changing:life.s["towel_mode"]=false
 if life.save_game():
  if changing:wardrobe_preview=false
  apply_towel_mode()
  if changing or old!=life.s.wardrobe.wear:sound("dress",true)
  return true
 life.s.wardrobe.wear=old
 if changing:
  life.s["towel_mode"]=true
  set_wardrobe_preview(false)
 return false

func apply_saved_wear():
 var wear:Variant=life.s.wardrobe.get("wear",{})
 if wear is Dictionary:
  for k in stage.panel.lookbook.snapshot():
   if wear.has(k):stage.state[k]=type_convert(wear[k],typeof(stage.state[k]))
 for id in ["kittydreams","pinkcozy","rehearsal62"]:
  stage.state[id]=(wear is Dictionary and wear.get(id,false)==true and id in life.s.wardrobe.get("owned",[]))
 stage.apply()
 apply_towel_mode()

func shop_clothes()->Array:
 return _clothes(false)

func _clothes(owned_only:bool)->Array:
 var owned:Array=life.s.wardrobe.get("owned",FREE)
 var list:Array=[]
 for id in items:
  var have:bool=id in owned or id in FREE
  if owned_only and not have:continue
  var q:Dictionary=items[id]
  var texture:Texture2D
  if not str(q.thumb).is_empty() and ResourceLoader.exists(q.thumb):texture=load(q.thumb)
  list.append({"id":id,"name":q.name,"category":KIND.get(q.type,q.type),"detail":q.get("detail",""),"price":0 if id in FREE else COST.get(id,730),"owned":have,"texture":texture,"slot":q.slot,"value":q.value,"type":q.type})
 return list

func buy_clothes(id:String)->Dictionary:
 var price:int=COST.get(id,730)
 if not is_created() or not items.has(id):return {"ok":false,"message":"Вещь не найдена"}
 var owned:Array=life.s.wardrobe.get("owned",FREE.duplicate())
 if id in owned or id in FREE:return {"ok":false,"message":"Уже в шкафу"}
 var before:Dictionary=life.s.duplicate(true)
 if not life.spend(price,"Одежда · "+items[id].name):return {"ok":false,"message":"Не хватает денег"}
 owned.append(id)
 life.s.wardrobe.owned=owned
 life.notify("Покупка в шкафу: "+items[id].name,"")
 if not life.save_game():
  life.s=before
  return {"ok":false,"message":"Не удалось сохранить покупку"}
 sound("purchase")
 return {"ok":true,"message":items[id].name+" в шкафу"}

func update_nearby(id:String):
 nearby=id
 if is_instance_valid(roam):roam.hud.career_context(_context())
func _context()->String:
 return str(TITLES.get(nearby,"")) if not life.is_busy() and bed_phase.is_empty() and not _closet_pose_active() else ""

func use_nearby():
 if life.is_busy() or is_modal() or not bed_phase.is_empty() or _closet_pose_active():return
 match nearby:
  "desk":
   sound("pc_on",true)
   _set_pose("desk")
   pc.open_page("home",true)
  "closet":
   sound("closet_open",true)
   _set_pose("closet")
   closet.open_closet()
   roam.hud.career_context(_context())
  "mirror":
   if not is_instance_valid(roam) or roam.career_actions.site(roam)!="mirror":return
   sound("ui")
   salon.open()
  "bed","fridge":
   show_room_menu(nearby)
   if nearby=="fridge":sound("fridge_open",true)
  "toilet","shower":
   _show_bathroom_menu(nearby)
 _sync_input()

func open_phone(app:String="home"):
 if not is_instance_valid(phone) or overlay.visible or closet.visible or (is_instance_valid(salon) and salon.visible) or not bed_phase.is_empty() or _closet_pose_active():return
 if pc.visible:
  pc.close_panel()
 _sync_phone_messages(true)
 phone.open_app(app)
 sound("ui")
 _sync_input()
func is_modal()->bool:
 return is_instance_valid(overlay) and (overlay.visible or phone.visible or pc.visible or closet.visible or (is_instance_valid(salon) and salon.visible))

func _sync_input():
 if not is_instance_valid(roam):return
 roam.hud.clear_input()
 roam.hud.bed_pause_only=not bed_phase.is_empty()
 roam.hud.modal_input=is_modal() or roam.hud.bed_pause_only or _closet_pose_active()
 if not pc.visible and not life.is_busy() and last_pose=="desk":_set_pose("")

func go_back():
 if not is_instance_valid(roam):return
 if is_instance_valid(salon) and salon.visible:salon.cancel()
 elif closet.visible:closet.close_closet(false)
 elif phone.visible:phone.close_phone()
 elif pc.visible:pc.close_panel()
 elif is_instance_valid(overlay) and overlay.visible:close_sheet()
 elif is_instance_valid(audio_session):
  audio_session.back()
 elif not life.is_busy():
  roam.open_graphics_panel()
 _sync_input()

func _input(event):
 if not is_instance_valid(roam) or not is_modal():return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  go_back()

func _process(delta):
 # A diagnostic route is disposable: never drive needs, deliveries or persistent career timers.
 if is_instance_valid(roam) and is_instance_valid(roam.diagnostics) and (roam.diagnostics.active() or roam.diagnostics.is_open()):return
 _update_stream_camera(delta)
 if not is_instance_valid(roam) or roam.suspended:return
 if stage.graphics.is_menu_open() or roam.hud.controls_open() or (is_instance_valid(salon) and salon.visible):return
 if last_pose=="closet_exit" and roam.career_actions.wardrobe_phase_done():
  _set_pose("")
  _sync_input()
  roam.hud.career_context(_context())
 _step_life(maxf(delta,0.0))
 _checkpoint_stream_state()
 _sync_phone_messages()
 apply_towel_mode()
 if int(life.s.minute)!=minute_seen:_refresh_hud()
 if toast_seconds>0.0:
  toast_seconds=maxf(toast_seconds-delta,0.0)
  if toast_seconds==0.0:roam.hud.career_notice("")
 _apply_activity()

func _on_career_minute(previous_minute:int,current_minute:int,mode:String):
 if life._portable_import_pending:return
 # Settle the player's channel first, including its five-minute view report.
 # Defer the inbox update until the simulation has finished its current tick.
 channel.on_time_advanced(previous_minute,current_minute,mode)
 if is_instance_valid(social):social.advance(current_minute)
 _stream_donations_tick(previous_minute,current_minute,mode)
 _stream_moderation_tick(previous_minute,current_minute,mode)
 _sms_due=true

func social_snapshot(platform:String)->Dictionary:
 if not is_instance_valid(social):return {}
 var data:Dictionary=social.snapshot(platform)
 if platform=="lenta":
  var followup:Dictionary=channel.collaboration63()
  if not followup.is_empty():
   data.sponsor=followup
   data.refresh_key=str(data.refresh_key)+":"+str(life.s.profile.get("deals63",{}).get("count",0))
 if platform=="efir":
  var active_view:Dictionary=data.get("active",{})
  data["donations"]=donation_snapshot()
  var moderation:=moderation_snapshot()
  data["moderation"]=moderation
  data["refresh_key"]="%s:%s:%s:%s:%s:%s" % [data.get("refresh_key",""),data.donations.get("wallet_revision",0),data.donations.get("today",0),moderation.get("revision",0),moderation.get("active",false),moderation.get("can_afford",false)]
  if not active_view.is_empty():
   active_view["chat"]=_project_stream_chat(active_view.get("chat",[]),int(active_view.at))
  var possible:=is_instance_valid(roam) and is_instance_valid(stage.rig)
  data["webcam_available"]=possible
  if possible and not active_view.is_empty() and bool(active_view.get("webcam",true)):
   if _ensure_stream_webcam():data["webcam_texture"]=stream_webcam.texture()
 if platform=="kadr":
  data["channel_name"]=str(life.s.career.get("name",""))
  data["channel_subscribers"]=int(life.s.career.get("subscribers",0))
  data["channel_views"]=int(life.s.career.get("views",0))
  data["refresh_key"]="%s:%d" % [str(data.get("refresh_key","")),int(data.channel_views)]
  for release:Dictionary in data.get("history",[]):
   var native:=_owned_video(int(release.get("channel_id",0)))
   if native.is_empty():continue
   var simulated:=maxi(1,int(release.views))
   release.views=int(native.views)
   release.likes=int(native.likes)
   release.followers=int(native.subscribers)
   release["audience_pending"]=release.views<=0
   for clip:Dictionary in release.scenes:
    clip["cumulative"]=roundi(100.0*float(clip.continued)/simulated)
    for count_key in ["entered","continued","rewatches"]:
     clip[count_key]=roundi(float(clip[count_key])*int(native.views)/simulated)
    clip.dropoff=int(clip.entered)-int(clip.continued)
 return data

func _ensure_stream_webcam()->bool:
 if is_instance_valid(stream_webcam):return true
 if not is_instance_valid(roam):return false
 var node:=StreamWebcam.new()
 add_child(node)
 if not node.setup(stage,roam):
  node.queue_free()
  return false
 stream_webcam=node
 return true

func _update_stream_camera(delta:float)->void:
 if not is_instance_valid(stream_webcam):return
 var on_screen:=false
 if is_instance_valid(roam) and not roam.suspended and not stage.graphics.is_menu_open() and not roam.hud.controls_open():
  var live:Dictionary=life.s.get("social",{}).get("efir",{}).get("active",{})
  if not live.is_empty() and bool(live.get("webcam",true)):
   on_screen=(is_instance_valid(phone) and phone.has_visible_webcam()) or (is_instance_valid(pc) and pc.has_visible_webcam())
 stream_webcam.sample(delta,on_screen)


func _owned_video(id:int)->Dictionary:
 if id<=0:return {}
 var rows:Array=life.s.career.get("publications",[])
 # Older studio drafts can reserve their ID before a separate Kadr project
 # finishes, so publication order is chronological, not sorted by ID.
 if not is_same(rows,_indexed_publications) or _linked_videos.size()>=128:
  _indexed_publications=rows
  _linked_videos.clear()
 if _linked_videos.has(id):return _linked_videos[id]
 for i in range(rows.size()-1,-1,-1):
  if int(rows[i].id)==id:
   _linked_videos[id]=rows[i]
   return rows[i]
 return {}

func social_action_from_phone(platform:String,kind:String,value:Variant=null)->Dictionary:
 if platform=="efir" and kind=="moderation_hire":
  return moderation_action("hire",value,true)
 return social_action(platform,kind,value)

func social_action(platform:String,kind:String,value:Variant=null)->Dictionary:
 if not is_instance_valid(social) or not is_created() or life._portable_import_pending:
  return {"ok":false,"message":"Сначала открой свою карьеру."}
 if kind=="donation_answer" and platform=="efir":return donation_action("answer",value)
 if platform=="efir" and kind in ["moderation_block","moderation_unblock","moderation_hire"]:
  return moderation_action(kind.trim_prefix("moderation_"),value)
 if kind=="name_channel" and platform=="kadr":
  return channel.create_channel(str(value))
 var busy:=life.is_busy()
 var stream_safety:=platform=="efir" and kind in ["webcam","end"]
 if busy and not stream_safety:
  return {"ok":false,"message":"Сначала закончи текущее действие."}
 var publishing:=platform=="kadr" and kind=="publish"
 var sponsor:=platform=="lenta" and kind=="claim_ad"
 if publishing and str(life.s.career.get("name","")).is_empty():
  return {"ok":false,"message":"Сначала назови свой канал в Кадре."}
 var repeat_deal:Dictionary=channel.collaboration63() if sponsor else {}
 var agreed_fee:int=int(repeat_deal.get("reward",260))
 if sponsor and not repeat_deal.is_empty() and not repeat_deal.available:
  return {"ok":false,"message":"Для следующего предложения нужны новые постоянные зрители и публикации в разные дни."}
 if sponsor and int(life.s.cash)>9000000000000-agreed_fee:
  return {"ok":false,"message":"На счёте уже максимальная сумма."}
 var previous:Dictionary=life.s.social.duplicate(true) if publishing or sponsor else {}
 var result:Dictionary
 if sponsor and not repeat_deal.is_empty():
  result={"ok":true,"rub":agreed_fee,"message":"«%s»: вознаграждение %d ₽ за сотрудничество." % [repeat_deal.sender,agreed_fee]}
 else:
  result=social.action(platform,kind,value)
 if not bool(result.get("ok",false)):return result
 if publishing:
  var main_id:int=channel.register_social_vlog(result.get("main_video",{}))
  if main_id<0:
   life.s.social=previous
   return {"ok":false,"message":"Влог остался в черновике. Проверь название и три сцены."}
  life.s.social.kadr.history.back()["channel_id"]=main_id
  result["message"]=str(result.get("message",""))+" "+channel.next_release_hint()
 if sponsor:
  var reward:=int(result.get("rub",0))
  if reward!=agreed_fee or not life.credit(reward,"Лента · партнёрская публикация"):
   life.s.social=previous
   return {"ok":false,"message":"Вознаграждение не зачислено. Предложение сохранено."}
  channel.record_collaboration63()
 if platform=="efir":_mark_stream_activity(kind,value)
 var elapsed:=clampi(int(result.get("minutes",0)),0,120)
 if elapsed>0 and not busy:life.advance_minutes(elapsed,"stream" if platform=="efir" else ("record" if kind=="capture" else "work"))
 # Action, time, settlement and any money change go to the same A/B generation.
 if life.autosave:
  if life.save_game():
   _donations_dirty=false
   _moderation_dirty=false
  else:
   result["saved"]=false
   result["message"]=str(result.get("message",""))+" Только в этой сессии: "+life.last_error
 if is_instance_valid(roam):_refresh_hud()
 return result

func _stream_state()->Dictionary:
 return life.s.get("social",{}).get("efir",{})

func _moderation_box()->Dictionary:
 if not life.s.get("moderation") is Dictionary or (life.s.moderation as Dictionary).is_empty():
  life.s["moderation"]=Moderation.fresh()
 return life.s.moderation

func moderation_snapshot()->Dictionary:
 var info:=Moderation.snapshot(_moderation_box(),int(life.s.minute))
 info["can_afford"]=int(life.s.cash)>=int(info.fee)
 return info

func _stream_moderation_tick(previous:int,now:int,mode:String)->void:
 if not is_created():return
 var stream:=_stream_state()
 var active:Dictionary=stream.get("active",{})
 var box:=_moderation_box()
 var state_rev:=int(box.get("rev",0))
 var context:={"session":int(active.get("at",-1)),"followers":int(stream.get("stats",{}).get("followers",0)),
  "eligible":mode in ["idle","stream"] and not life.is_busy(),"previous_minute":previous}
 var occurred:=Moderation.advance(box,now,context)
 if not occurred.is_empty() or int(box.get("rev",0))!=state_rev:_moderation_dirty=true

func _project_stream_chat(ordinary:Array,session:int)->Array:
 var additions:=Moderation.view_events(_moderation_box(),session,int(life.s.minute))
 if additions.is_empty():return ordinary
 var merged:=ordinary.duplicate()
 # One independent event lane. Changes in moderation never mutate legacy
 # Efir message IDs, viewer totals, donation messages or portable archives.
 for event:Dictionary in additions:
  merged.append({"id":-int(event.id),"moderation_id":int(event.id),"session":int(event.session),
   "at":int(event.at),"kind":"offensive","author":str(event.author),"text":str(event.text),"nick_id":str(event.nick_id)})
 merged.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
  if int(a.at)!=int(b.at):return int(a.at)<int(b.at)
  if (int(a.id)<0)!=(int(b.id)<0):return int(a.id)>=0
  return absi(int(a.id))<absi(int(b.id)))
 return merged.slice(maxi(0,merged.size()-24))

func moderation_action(kind:String,value:Variant=null,from_phone:bool=false)->Dictionary:
 if not is_created() or life._portable_import_pending:
  return {"ok":false,"message":"Сначала открой свою карьеру."}
 if not value is Dictionary:return {"ok":false,"message":"Открой действие ещё раз."}
 var box:=_moderation_box()
 var previous_box:=box.duplicate(true)
 var now:=int(life.s.minute)
 var previous_cash:=int(life.s.cash)
 var previous_ledger:Array=[]
 var result:Dictionary
 match kind:
  "hire":
   if not from_phone or not is_instance_valid(phone) or phone.app!="efir" or not phone.is_visible_in_tree() or phone._closing:
    return {"ok":false,"message":"Нанимай модератора в «Эфире» на игровом телефоне."}
   var info:=Moderation.snapshot(box,now)
   if not value.get("price") is int or not value.get("revision") is int or value.price!=info.fee or value.revision!=info.revision:
    return {"ok":false,"message":"Условия изменились. Проверь цену и нажми снова."}
   previous_ledger=life.s.ledger.duplicate(true)
   result=Moderation.hire(box,now,int(info.until))
   if not bool(result.get("ok",false)):return result
   if int(result.get("cost",0))!=int(info.fee) or not life.spend(int(info.fee),"Эфир · модератор на неделю"):
    life.s.moderation=previous_box
    return {"ok":false,"message":"Недостаточно денег на игровом счёте."}
  "block":
   if not value.get("id") is int or not value.get("session") is int:
    return {"ok":false,"message":"Открой сообщение ещё раз."}
   var active:Dictionary=_stream_state().get("active",{})
   if active.is_empty() or int(value.session)!=int(active.at):
    return {"ok":false,"message":"Это сообщение из другого эфира."}
   result=Moderation.block(box,int(value.id),int(active.at),now)
  "unblock":
   if not value.get("author") is String:
    return {"ok":false,"message":"Выбери зрителя из списка блокировок."}
   result=Moderation.unblock(box,str(value.author),now)
  _:
   return {"ok":false,"message":"Неизвестное действие модерации."}
 if not bool(result.get("ok",false)):return result
 if life.autosave and not life.save_game():
  life.s.moderation=previous_box
  if kind=="hire":
   life.s.cash=previous_cash
   life.s.ledger=previous_ledger
  return {"ok":false,"message":"Действие не сохранилось. Можно попробовать снова."}
 _moderation_dirty=false
 if kind=="hire":
  life.sound_event.emit("purchase")
  if is_instance_valid(roam):_refresh_hud()
 return result


func _donation_box()->Dictionary:
 if not life.s.get("donations") is Dictionary or (life.s.donations as Dictionary).is_empty():
  life.s["donations"]=Donations.fresh()
 return life.s.donations

func donation_snapshot()->Dictionary:
 var followers:=int(_stream_state().get("stats",{}).get("followers",0))
 return Donations.snapshot(_donation_box(),followers,int(life.s.minute))

func _mark_stream_activity(kind:String,value:Variant)->void:
 var active:Dictionary=_stream_state().get("active",{})
 if active.is_empty():return
 var key:=""
 match kind:
  "topic":key="topic:"+str(value)
  "respond":key=str(value)
  "reply":key="reply"
 if not key.is_empty():Donations.note_activity(_donation_box(),int(active.at),int(life.s.minute),key)

func _stream_donations_tick(previous:int,now:int,mode:String)->void:
 if not is_created() or not is_instance_valid(social):return
 var stream:=_stream_state()
 var active:Dictionary=stream.get("active",{})
 if active.is_empty():return
 var context:={"session":int(active.at),"followers":int(stream.stats.get("followers",0)),
  "viewers":int(active.get("viewers",0)),"topic":str(active.get("topic","chat")),
  "eligible":mode in ["idle","stream"] and not life.is_busy(),"previous_minute":previous}
 var receipt:=Donations.refresh(_donation_box(),now,context)
 if receipt.is_empty():return
 var line:="Донат: %s · %d ₽. %s" % [str(receipt.donor),int(receipt.amount),str(receipt.question) if not str(receipt.question).is_empty() else str(receipt.note)]
 social.broadcast_support(int(active.at),now,"Донаты",line)
 life.notify("Донат %d ₽ от %s. Деньги в кошельке «Донаты»." % [int(receipt.amount),str(receipt.donor)],"notify")
 _donations_dirty=true

func _checkpoint_stream_state()->void:
 # Outside Life's current clock callback. Ordinary Life autosave may have
 # already written this very minute; don't rewrite the same state twice.
 if (not _donations_dirty and not _moderation_dirty) or not life.autosave:return
 if life._last_save_minute==int(life.s.minute) or (life._retry_after_seconds<=0. and life.save_game()):
  _donations_dirty=false
  _moderation_dirty=false

func donation_action(kind:String,value:Variant=null)->Dictionary:
 if not is_created() or life._portable_import_pending:
  return {"ok":false,"message":"Сначала открой свою карьеру."}
 if not value is Dictionary:return {"ok":false,"message":"Открой действие ещё раз."}
 var box:=_donation_box()
 var view:=donation_snapshot()
 var previous_box:=box.duplicate(true)
 var result:Dictionary
 match kind:
  "withdraw":
   if not value.get("amount") is int or not value.get("revision") is int or value.amount!=view.balance or value.revision!=view.wallet_revision:
    return {"ok":false,"message":"Баланс изменился. Проверь сумму и нажми снова."}
   var old_cash:=int(life.s.cash)
   var old_ledger:Array=life.s.ledger.duplicate(true)
   result=Donations.withdraw(box,int(value.amount),int(value.revision))
   if not bool(result.get("ok",false)):return result
   var payout:=int(result.get("rub",0))
   if not life.credit(payout,"Донаты · перевод на счёт",false):
    life.s.donations=previous_box
    return {"ok":false,"message":"Пока не удалось перевести деньги. Они остались в кошельке."}
   if life.autosave and not life.save_game():
    life.s.donations=previous_box
    life.s.cash=old_cash
    life.s.ledger=old_ledger
    return {"ok":false,"message":"Перевод не сохранён. Деньги остались в кошельке."}
   result["message"]="Переведено на игровой счёт: %d ₽." % payout
   life.sound_event.emit("money")
  "answer":
   if not value.get("id") is int or not value.get("option") is String:
    return {"ok":false,"message":"Сначала выбери вариант ответа."}
   var target:Dictionary={}
   for row:Dictionary in view.history:
    if int(row.id)==int(value.id):
     target=row
     break
   var previous_social:Dictionary=life.s.social.duplicate(true)
   result=Donations.answer(box,int(value.id),str(value.option),int(life.s.minute))
   if not bool(result.get("ok",false)):return result
   if not target.is_empty() and is_instance_valid(social):
    for option:Dictionary in target.options:
     if str(option.id)==str(value.option):
      social.broadcast_support(int(target.get("session",-1)),int(life.s.minute),"One","Для %s: %s" % [str(target.donor),str(option.text)],"host")
      break
   if life.autosave and not life.save_game():
    life.s.donations=previous_box
    life.s.social=previous_social
    return {"ok":false,"message":"Ответ не удалось сохранить. Можно попробовать снова."}
  _:
   return {"ok":false,"message":"Неизвестное действие кошелька."}
 _donations_dirty=false
 if is_instance_valid(roam):_refresh_hud()
 return result


func _sync_phone_messages(force:bool=false):
 if not force and not _sms_due:return
 _sms_due=false
 life.sms_update(maxi(0,int(life.s.career.get("subscribers",0))))

func _refresh_sms_badge():
 if not is_instance_valid(roam):return
 roam.hud.career_messages(life.sms_unread_count())
 _refresh_hud()

# Only presentation phases live here; the checkpoint is still the ordinary
# version-1 sleep action. Resuming a checkpoint settles directly into bed.
func _step_life(delta:float):
 var sleeping:bool=life.activity().get("kind","")=="sleep"
 match bed_phase:
  "enter":
   if roam.career_actions.bed_phase_done():
    _set_bed_phase("sleep" if sleeping else "exit")
  "sleep":
   if sleeping:life.tick(delta,true)
   if life.activity().get("kind","")!="sleep":_set_bed_phase("exit")
  "exit":
   if roam.career_actions.bed_phase_done():_set_bed_phase("")
  _:
   if sleeping:_set_bed_phase("sleep")
   else:life.tick(delta)

func _set_bed_phase(next:String):
 if bed_phase==next:return
 bed_phase=next
 match next:
  "enter":_set_pose("bed_enter")
  "sleep":_set_pose("bed")
  "exit":_set_pose("bed_exit")
  _:_set_pose("")
 _sync_input()
 roam.hud.career_context(_context())
 _refresh_hud(true)

func _set_pose(p:String):
 if p==last_pose:return
 var previous:=last_pose
 last_pose=p
 if is_instance_valid(roam):roam.career_pose(p)
 if is_instance_valid(audio_session):audio_session.pose_changed(previous,p)

func _apply_activity():
 var activity:Dictionary=life.activity()
 var kind:=str(activity.get("kind",""))
 if not bed_phase.is_empty() or _closet_pose_active():return
 if kind=="sleep":
  _set_bed_phase("sleep")
  return
 if kind==previous_activity:return
 previous_activity=kind
 if kind.is_empty():_set_pose("desk" if pc.visible else "")
 elif kind=="rest":_set_pose("rest")
 elif kind in ["eat","help"]:_set_pose("fridge")
 elif kind in ["toilet","shower"]:_set_pose(kind)
 else:_set_pose("desk")
 roam.hud.career_context(_context())

func _refresh_hud(force:bool=false):
 var minute:=int(life.s.minute)
 if force or minute!=minute_seen:
  minute_seen=minute
  roam.career_set_clock(minute)
  if is_instance_valid(audio_session):audio_session.clock_changed(minute)

 var activity:Dictionary=life.activity()
 var period:=""
 var hour:=posmod(minute,1440)/60
 if hour>=18 and hour<21:period="Закат"
 elif hour>=6 and hour<10:period="Утро"
 elif hour>=10 and hour<18:period="День"
 else:period="Ночь"
 var hint:="%s   ·   День %d   ·   %s"%[life.clock_text(),life.day(),period]
 var action_label:=str(activity.get("label",""))
 if bed_phase=="enter":action_label="Ложится"
 elif bed_phase=="exit":action_label="Встаёт"
 if not action_label.is_empty():hint+="   ·   "+action_label
 var hygiene:=clampi(roundi(float(life.s.get("hygiene",90.0))),0,100)
 var stats:="  %d ₽    ·    Сытость %d    ·    Энергия %d    ·    Гигиена %d    ·    Подписчики %d  "%[life.s.cash,roundi(life.s.satiety),roundi(life.s.energy),hygiene,int(life.s.career.get("subscribers",0))]
 if force or stats!=cached_text:
  cached_text=stats
  roam.hud.career_status(stats,hint)
 elif roam.hud.hint.text!=hint:roam.hud.hint.text=hint
 roam.hud.career_snapshot(life.clock_text(),life.day(),period,int(life.s.cash),roundi(life.s.satiety),roundi(life.s.energy),int(life.s.career.get("subscribers",0)),action_label,hygiene)
 if not life.s.notices.is_empty():
  var note:Dictionary=life.s.notices.back()
  if note!=last_notice:
   last_notice=note.duplicate()
   if not is_modal():
    roam.hud.career_notice(str(note.get("text","")))
    toast_seconds=4.5

func _show_bathroom_menu(kind:String):
 close_sheet()
 current_panel=kind
 overlay.show()
 var shade:=ColorRect.new();shade.color=Color("100a1b89")
 overlay.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var center:=CenterContainer.new();overlay.add_child(center);center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var panel:=PanelContainer.new();panel.name="BathroomAction";panel.custom_minimum_size.x=520.
 panel.add_theme_stylebox_override("panel",HomeSkin.surface(HomeSkin.PLUM,HomeSkin.EDGE,28,21.0,1,16))
 center.add_child(panel)
 var content:=VBoxContainer.new();content.add_theme_constant_override("separation",12);panel.add_child(content)
 var shower:=kind=="shower"
 var copy:="Гигиена восстановится до 100%." if shower else "Несколько игровых минут."
 HomeSkin.header(content,BATHROOM_ICONS[kind],"АТЕЛЬЕ  /  ВАННАЯ",TITLES[kind],copy,HomeSkin.MINT)
 HomeSkin.rule(content)
 if shower:
  var tip:=HomeSkin.label("После душа One останется в полотенце. Одеться можно у шкафа.",16,HomeSkin.MUTED)
  tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  content.add_child(tip)
 var value:=clampi(roundi(float(life.s.get("hygiene",90.0))),0,100)
 content.add_child(HomeSkin.label("Гигиена сейчас: %d / 100"%value,17,HomeSkin.MINT))
 var message:=HomeSkin.label("",16,HomeSkin.GOLD);message.name="BathroomFeedback";message.hide();content.add_child(message)
 var footer:=HBoxContainer.new();footer.add_theme_constant_override("separation",10);content.add_child(footer)
 # Do not detach the tapped Button while the viewport is still dispatching
 # its release. The feedback node identifies this specific instance of the sheet.
 var back:=_choice("Назад",func():_close_bathroom.call_deferred(kind,message),footer,"ghost")
 back.name="BathroomBack";back.size_flags_horizontal=Control.SIZE_FILL;back.custom_minimum_size.x=115
 var confirm:=_choice("Принять душ" if shower else "Воспользоваться туалетом",func():_begin_bathroom.call_deferred(kind,message),footer,"primary")
 confirm.name="UseShower" if shower else "UseToilet"
 HomeSkin.reveal(panel)
 _sync_input()

func _bathroom_is_current(kind:String,feedback:Label) -> bool:
 return current_panel==kind and is_instance_valid(feedback) and feedback.is_inside_tree() and overlay.visible

func _close_bathroom(kind:String,feedback:Label):
 if _bathroom_is_current(kind,feedback):close_sheet()

func _begin_bathroom(kind:String,feedback:Label):
 if not _bathroom_is_current(kind,feedback):return
 if nearby!=kind or life.is_busy():
  feedback.text="Подойди к нужному месту и заверши текущее действие."
  feedback.show()
  return
 var started:bool=life.begin_shower() if kind=="shower" else life.begin_toilet()
 if started:
  close_sheet()
  _apply_activity()
 else:
  feedback.text=life.last_error if not life.last_error.is_empty() else "Сейчас это действие недоступно."
  feedback.show()

func show_room_menu(kind:String):
 close_sheet()
 current_panel=kind
 overlay.show()
 var shade:=ColorRect.new();shade.color=Color("100a1b89");overlay.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var center:=CenterContainer.new();overlay.add_child(center);center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var panel:=PanelContainer.new();center.add_child(panel);panel.custom_minimum_size.x=566.0
 panel.add_theme_stylebox_override("panel",HomeSkin.surface(HomeSkin.PLUM,HomeSkin.EDGE,28,21.0,1,16))
 var content:=VBoxContainer.new();panel.add_child(content);content.add_theme_constant_override("separation",12)
 var rest:=kind=="bed"
 HomeSkin.header(content,HOME_BED if rest else HOME_FRIDGE,"АТЕЛЬЕ  /  КВАРТИРА",TITLES[kind],"Сон восстанавливает энергию. Время ускоряется." if rest else "Перекус дома или заказ доставки.",HomeSkin.GOLD if rest else HomeSkin.MINT)
 HomeSkin.rule(content)
 if rest:
  content.add_child(HomeSkin.label("ВЫБЕРИ ВРЕМЯ СНА",13,HomeSkin.GOLD))
  var durations:=HBoxContainer.new()
  durations.add_theme_constant_override("separation",9)
  content.add_child(durations)
  for hours in [2,4,8]:
   _choice("%d ч · Спать"%hours,func():_begin_sleep.call_deferred(hours,durations),durations,"tinted")
  _choice("Отдохнуть · 30 мин",_begin_rest,content,"raised",true)
 elif kind=="fridge":
  content.add_child(HomeSkin.label("ЧТО ЕСТЬ ДОМА",13,HomeSkin.MINT))
  var food:Array=[]
  for food_id in life.s.fridge:
   var rec:Dictionary=Life.FOOD.get(food_id,{})
   if rec.is_empty() or int(life.s.fridge[food_id])<=0:continue
   food.append({"id":food_id,"name":rec.name,"quantity":life.s.fridge[food_id],"satiety":rec.satiety})
  var reserve:bool=life.can_emergency_meal()
  var scroll:=ScrollContainer.new()
  HomeSkin.scroll(scroll)
  var rows_count:int=food.size()+int(reserve)
  scroll.custom_minimum_size.y=clampf(float(rows_count)*57.0-7.0,52.0,263.0) if rows_count>0 else 52.0
  content.add_child(scroll)
  stack=VBoxContainer.new();stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  stack.add_theme_constant_override("separation",7)
  scroll.add_child(stack)
  for entry in food:
   _choice("%s × %d  ·  +%s сытости"%[entry.name,entry.quantity,entry.satiety],_begin_meal.bind(entry.id),stack,"raised",true)
  if food.is_empty():
   var empty:=HomeSkin.label("Холодильник пуст. Можно заказать доставку.",17,HomeSkin.MUTED)
   empty.custom_minimum_size.y=44
   empty.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
   stack.add_child(empty)
   if reserve:scroll.custom_minimum_size.y=101.0
  if reserve:_choice("Съесть бесплатный резерв",_begin_meal.bind(""),stack,"tinted",true)
 HomeSkin.rule(content)
 var footer:=HBoxContainer.new();footer.add_theme_constant_override("separation",10);content.add_child(footer)
 var back:=_choice("Назад",close_sheet,footer,"ghost")
 back.size_flags_horizontal=Control.SIZE_FILL
 back.custom_minimum_size.x=126
 var spacer:=Control.new();spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE;spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;footer.add_child(spacer)
 if kind=="fridge":
  var delivery:=_choice("Открыть доставку",_delivery,footer,"primary")
  delivery.custom_minimum_size.x=230
 HomeSkin.reveal(panel)
 _sync_input()

func _choice(t:String,callback:Callable,parent:Control,style:String="raised",side:bool=false)->Button:
 var b:=Button.new()
 b.text=t
 HomeSkin.button(b,style,side)
 parent.add_child(b)
 b.pressed.connect(callback)
 return b
func _delivery():
 close_sheet()
 open_phone("food")
func _begin_sleep(hours:int,source:Control):
 # The old sheet may have been closed/replaced before deferred activation.
 # Never detach a native Button while its touch release is being dispatched.
 if not is_instance_valid(source) or not source.is_inside_tree() or not overlay.visible:return
 if current_panel!="bed" or not bed_phase.is_empty():return
 if life.begin_sleep(hours):
  close_sheet()
  _set_bed_phase("enter")
func _begin_rest():
 if life.begin_rest(30):close_sheet();_apply_activity()
func _begin_meal(id:String):
 if (life.begin_emergency_meal() if id.is_empty() else life.begin_meal(id)):close_sheet();_apply_activity()
func close_sheet():
 if not is_instance_valid(overlay):return
 if overlay.visible and current_panel=="fridge":sound("fridge_close",true)
 overlay.hide()
 for child in overlay.get_children():
  overlay.remove_child(child);child.queue_free()
 current_panel=""
 _sync_input()

func _notification(what):
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST] and is_instance_valid(stream_webcam):
  stream_webcam.sample(0.,false)
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST] and is_created():
  life.save_game()
func _exit_tree():
 life.finish_autosave()
 if channel!=null:life.minute_hook=Callable()
