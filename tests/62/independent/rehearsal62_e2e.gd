extends SceneTree
## Independent #62 acceptance in a disposable XDG_DATA_HOME. Buttons use touch events;
## enrollment dialog confirmation + funds, exact closet starting pos, morph values are test fixtures.
const N:="После репетиции"
var world
var game
var life
var phone
var check_count:=0
var errors:PackedStringArray=[]
var sku:=""
var ordered_accepted:=false
var shorts_ok:=false
var logdata:Dictionary={}
var restored=false
var last_mesh_ids:Array=[]
var proof:=OS.get_environment('ATELIER_QA62_PROOF')
func _initialize():run.call_deferred()
func expect(v:bool,msg:String)->bool:
 check_count+=1
 if not v: errors.append(msg);printerr('QA62 FAIL ',msg)
 return v
func frames(n:=5):
 for i in n:await process_frame
func phy(n:=3):
 for i in n:await physics_frame
func cap(host:Node,q:String,contains:=false)->Button:
 for x in host.find_children('*','Button',true,false):
  if x.is_visible_in_tree() and (x.text==q or x.tooltip_text==q or (contains and x.text.contains(q))):return x
 return null
func tap(b:Control,why:String):
 if not expect(is_instance_valid(b) and b.is_visible_in_tree(),why+' target visible'):return false
 var ancestor=b.get_parent()
 while ancestor:
  if ancestor is ScrollContainer:
   ancestor.ensure_control_visible(b);await frames(3)
  ancestor=ancestor.get_parent()
 var rect:=b.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,b.size)
 var pos=rect.get_center()
 if not expect(root.get_visible_rect().has_point(pos),'viewport hit for '+why):return false
 for down in [true,false]:
  var ev=InputEventScreenTouch.new();ev.index=0;ev.window_id=root.get_window_id();ev.position=pos;ev.pressed=down
  Input.parse_input_event(ev);Input.flush_buffered_events();await frames(2)
 await frames(6)
 return true
func shot(name:String):
 if proof.is_empty() or DisplayServer.get_name()=='headless':return
 await frames(3);RenderingServer.force_draw()
 root.get_texture().get_image().save_png(proof.path_join(name+'.png'))
func visible_named():
 var result:Array=[]
 for m in world.find_children('*','MeshInstance3D',true,false):
  if m.is_visible_in_tree() and str(m.name) in ['RehearsalTop','RehearsalLeggings','RehearsalShoes']:result.append(m)
 return result
func new_profile():
 if not expect(not game.is_created(),'fresh save not created'):return
 game.confirm_creation();await frames()
 if game.has_method("_select_start_mode"):game.call("_select_start_mode","sandbox")
 game.start_dialog.confirmed.emit();await frames(12)
 if not expect(game.is_created() and is_instance_valid(game.roam),'new character starts career'):return
 var match_count=0
 for q in game.shop_clothes():
  if q.name==N:
   sku=str(q.id);match_count+=1
   expect(q.price==7500 and not q.owned,'whole set 7500 and not free')
   expect(q.texture is Texture2D and q.texture.get_width()>=32,'real 2D shop thumbnail loads')
 expect(match_count==1 and not sku.is_empty(),'single SKU by its label')
 if sku.is_empty():return
 var oldwear:Dictionary=life.s.wardrobe.wear.duplicate(true)
 expect(not (sku in life.s.wardrobe.owned),'no autosale/gift on creation')
 for q in game._clothes(true):expect(q.id!=sku,'unowned outfit not in closet '+str(q.id))
 expect(visible_named().is_empty(),'unowned outfit not rendered on starter')
 life.real_seconds_per_game_hour=1.0e8
 life.s.cash=7499;var prior_ledger:Array=life.s.ledger.duplicate(true)
 var declined=game.buy_clothes(sku)
 expect(not declined.ok and life.s.cash==7499 and life.s.ledger==prior_ledger and not (sku in life.s.wardrobe.owned),'7499: purchase denied without charge/item')
 life.s.cash=7500
 var path=life.save_path;life.save_path='user://nonexistent-qa62/purchase'
 var rollback=game.buy_clothes(sku);life.save_path=path
 expect(not rollback.ok and life.s.cash==7500 and life.s.ledger==prior_ledger and not (sku in life.s.wardrobe.owned),'failed save rolls back debit/entitlement')
 phone=game.phone
 if not await tap(game.roam.hud.phone_button,'HUD phone'):return
 if not expect(phone.visible and phone.app=='home','phone launcher via HUD touch'):return
 if not await tap(cap(phone,'Одежда'),'clothing app'):return
 if not expect(phone.app=='clothes','phone shop from launcher'):return
 if not await tap(cap(phone,'7 500 ₽'),'shop price'):return
 if not expect(phone.app=='confirm','price touch opens confirmation'):return
 await shot('01-buy-confirm')
 if not await tap(cap(phone,'Отмена'),'cancel purchase'):return
 expect(life.s.cash==7500 and not (sku in life.s.wardrobe.owned),'cancel no debit')
 if not await tap(cap(phone,'7 500 ₽'),'shop price again'):return
 if not await tap(cap(phone,'Купить · 7 500 ₽'),'confirm exact funds'):return
 expect(phone.app=='clothes' and life.s.cash==0 and sku in life.s.wardrobe.owned,'actual UI committed purchase once')
 expect(life.s.ledger.size()==prior_ledger.size()+1 and life.s.ledger.back().amount==-7500,'ledger exactly one debit of 7500')
 expect(life.s.wardrobe.wear==oldwear and visible_named().is_empty(),'buy does not silently equip')
 var prior:int=life.s.ledger.size()
 var twice=game.buy_clothes(sku)
 expect(not twice.ok and life.s.cash==0 and life.s.ledger.size()==prior and life.s.wardrobe.owned.count(sku)==1,'duplicate purchase blocked')
 if not await tap(cap(phone,'Закрыть смартфон'),'close phone'):return
 await frames(18)
 var roam=game.roam
 var target:Vector3=roam.career_actions.SITES.closet[0];roam.body.position=target;await phy(9)
 if not expect(game.nearby=='closet' and roam.hud.action_caption=='Гардероб','closet context at correct object'):return
 if not await tap(roam.hud.action_button,'open closet'):return
 if not expect(game.closet.visible,'in-world closet opens by touch'):return
 if not await tap(cap(game.closet,N,true),'try outfit'):return
 await phy(3)
 var models=visible_named()
 expect(models.size()==3,'actual 3 runtime part meshes visible when tried on')
 for m in models:
  expect(m.mesh is ArrayMesh and m.mesh.get_surface_count()>0,'Mesh surfaces '+str(m.name))
  expect(m.get_node_or_null(m.skeleton)==world.rig and m.skin!=null and m.skin.get_bind_count()>0,'proper linked live skin '+str(m.name))
  var material=m.get_active_material(0)
  expect(material!=null,'GPU material '+str(m.name))
 await shot('02-closet-preview')
 if not await tap(cap(game.closet,'Отмена'),'cancel try-on'):return
 await phy(40)
 expect(life.s.wardrobe.wear==oldwear and visible_named().is_empty(),'canceled try-on restores exact old outfit')
 if not await tap(roam.hud.action_button,'reopen closet'):return
 if not await tap(cap(game.closet,N,true),'choose outfit'):return
 if not await tap(game.closet.accept_button,'save/equip outfit'):return
 await phy(42)
 expect(not game.closet.visible and visible_named().size()==3,'confirmed outfit persists on returned apartment pawn')
 var now:Dictionary=life.s.wardrobe.wear.duplicate(true)
 expect(oldwear!=now,'accepted outfit changes saved wearable state')
 var m=game.life.get_script().new();m.save_path=life.save_path
 expect(m.load_game() and m.s.cash==0 and m.s.wardrobe.owned.count(sku)==1 and m.s.wardrobe.wear==now,'new save reader: ownership, money and worn outfit persisted')
 var portable=life.export_portable_save(); var srv=game.life.get_script().new();srv.save_path='user://qa62-import'
 if expect(portable.get('ok',false),'outfit save exportable'):
  var imp=srv.import_portable_save(portable.get('text',''),true)
  expect(imp.get('ok',false) and srv.load_game() and srv.s.wardrobe.owned.count(sku)==1 and srv.s.cash==0 and srv.s.wardrobe.wear==now,'new install portable data round trip')
 await shot('03-apartment-wearing')
 var morph_before:Dictionary=world.state.duplicate(true)
 for v in [0,50,100]:
  for k in ['waist','hip','height','shoulder','weight','muscle','arms','legs','legLength','torso','chest','chestLift','chestSpacing','seatCurve','seatLift']:
   world.state[k]=v
  world.apply();await phy(3)
  var vis=visible_named();expect(vis.size()==3,'three live outfit pieces at body control '+str(v))
  for part in vis:
   expect(part.global_transform.is_finite() and part.get_aabb().is_finite(),'finite posed mesh bounds at '+str(v)+' '+str(part.name))
   if str(part.name)!='RehearsalShoes':
    var agree:bool=true
    for shape in world.morphs.body_keys:
     var k:int=part.find_blend_shape_by_name(shape)
     var kb:int=world.parts.body.find_blend_shape_by_name(shape)
     if k<0 or kb<0 or absf(part.get_blend_shape_value(k)-world.parts.body.get_blend_shape_value(kb))>.00001:agree=false
    expect(agree,'all live garment morphs equal actual body weights at '+str(v)+' '+str(part.name))
 world.state.merge(morph_before,true);world.apply();await phy(4)
 # Actual HUD/stick ownership and walk motion with worn outfit.
 roam.body.position=Vector3.ZERO;await phy(3)
 var initial=roam.body.position;var center:Vector2=roam.hud.stick_center()
 var t=InputEventScreenTouch.new();t.index=1;t.position=center;t.pressed=true;Input.parse_input_event(t);await phy(2)
 var d=InputEventScreenDrag.new();d.index=1;d.position=center+Vector2(45,-25);d.relative=Vector2(45,-25);d.screen_relative=d.relative;Input.parse_input_event(d);await phy(28)
 expect(roam.body.position.distance_to(initial)>.03 and visible_named().size()==3,'real joystick movement with all outfit pieces visible')
 t=InputEventScreenTouch.new();t.index=1;t.position=d.position;t.pressed=false;Input.parse_input_event(t);await phy(14)
 logdata['travel_m']=roam.body.position.distance_to(initial);logdata['wear']=now
 ordered_accepted=true
func reload_profile():
 if not expect(game.is_created(),'second OS invocation loads saved profile'):return
 game.audio_session.title.play_requested.emit();await frames(9)
 for q in game.shop_clothes():
  if q.name==N:sku=q.id;expect(q.owned and q.price==7500,'reload keeps owned catalog entry')
 expect(life.s.cash==0 and life.s.wardrobe.owned.count(sku)==1,'reload maintains debit and entitlement')
 expect(visible_named().size()==3,'reload actually draws all 3 equipped parts')
func run():
 if OS.get_environment('XDG_DATA_HOME').is_empty():quit(2);return
 restored=OS.get_environment('QA62_RELOAD')=='1';root.size=Vector2i(1280,720);Input.emulate_mouse_from_touch=true;Input.use_accumulated_input=false
 world=load('res://studio.tscn').instantiate();root.add_child(world);await frames(9)
 game=world.career_game;life=game.life
 if not restored:
  game.audio_session.title.play_requested.emit();await frames(7);await new_profile()
 else:await reload_profile()
 if not restored:expect(ordered_accepted,'full transaction and motion path finished')
 logdata.merge({'checks':check_count,'errors':errors,'sku':sku,'engine':Engine.get_version_info().string,'display':DisplayServer.get_name(),'reload':restored},true)
 print('QA62_RESULT '+JSON.stringify(logdata))
 if not proof.is_empty():var f=FileAccess.open(proof.path_join('reload.json' if restored else 'fresh.json'),FileAccess.WRITE);f.store_string(JSON.stringify(logdata,'\t'))
 if is_instance_valid(game.audio_session):game.audio_session.director.shutdown()
 world.queue_free();world=null;game=null;life=null;phone=null;for n in 55:await frames(1)
 quit(0 if errors.is_empty() else 1)
