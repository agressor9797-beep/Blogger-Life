extends SceneTree
# Integration regression for the real store/closet, always using a separate XDG profile.
# See qa/run-street65-integration.sh or run through native Godot with STREET65_QA_ISOLATED=1.
const Life=preload("res://career/life.gd")
const SKU:="street_signal"
const PRICE:=10000
const NORMAL_NEW_BALANCE:=100000
const PICTURE_DIR_ENV:="STREET65_QA_CAPTURE_DIR"

var stage
var game
var failures:Array[String]=[]
var checks:=0
var completed:=[]
var capture_dir:=""
var original_stride
var original_body
var original_stride_materials:=[]
var original_rest_shapes:=[]
var initial_wear={}
var motion_result={}

func _initialize():
 root.size=Vector2i(1280,720)
 run.call_deferred()

func check(ok:bool,label:String):
 checks+=1
 if ok:completed.append(label)
 else:
  failures.append(label)
  printerr("STREET65_FAIL ",label)

func tick(n:int):
 for _i in n:await process_frame

func snapshot(name:String):
 if capture_dir.is_empty() or DisplayServer.get_name()=="headless":return
 RenderingServer.render_loop_enabled=true
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var im:Image=root.get_texture().get_image()
 if im==null or im.is_empty():
  check(false,"capture available "+name);return
 check(im.save_png(capture_dir+"/"+name+".png")==OK,"captured "+name)
 RenderingServer.render_loop_enabled=false

func pick_button(parent,caption:String,with_disabled:=false)->Button:
 if not is_instance_valid(parent):return null
 for b in parent.find_children("*","Button",true,false):
  if b.is_visible_in_tree() and (with_disabled or not b.disabled) and b.text.to_lower().contains(caption.to_lower()):
   return b as Button
 return null

func digits(s:String)->String:
 var out=""
 for c in s:
  if c in "0123456789":out+=c
 return out

func price_button(parent,confirm:bool,with_disabled:=false)->Button:
 if not is_instance_valid(parent):return null
 for b in parent.find_children("*","Button",true,false):
  if not b.is_visible_in_tree() or (b.disabled and not with_disabled):continue
  if digits(b.text)!=str(PRICE):continue
  if ("купить" in b.text.to_lower())!=confirm:continue
  return b as Button
 return null

func press(parent,caption:String)->bool:
 var button=pick_button(parent,caption)
 if button==null:
  check(false,"real available button "+caption)
  return false
 button.pressed.emit()
 await tick(3)
 return true

func worn()->bool:
 return bool(game.life.s.wardrobe.get("wear",{}).get(SKU,false))

func equipped_in_state()->bool:
 return bool(stage.state.get(SKU,false))

func owned()->bool:
 return SKU in game.life.s.wardrobe.get("owned",[])

func balance()->int:
 return int(game.life.s.cash)

func slots_exist()->bool:
 return FileAccess.file_exists(game.life.save_path+".a") and FileAccess.file_exists(game.life.save_path+".b")

func original_figure()->Array:
 var body_mesh:MeshInstance3D=stage.parts.body
 var vals=[]
 for i in body_mesh.get_blend_shape_count():
  var key=str(body_mesh.mesh.get_blend_shape_name(i))
  if key in stage.morphs.body_keys or key=="seatCurve":
   vals.append([key,body_mesh.get_blend_shape_value(i)])
 return vals

func assert_fit(active:bool,label:String):
 var outfit=stage.get("street_signal")
 check(is_instance_valid(outfit),label+" real integrated loader")
 if not is_instance_valid(outfit):return
 var mesh_names:Array[String]=[]
 var visible_count=0
 var all_bound=true
 for n in outfit.pieces:
  if not is_instance_valid(n):
   all_bound=false
   continue
  mesh_names.append(str(n.get_meta("street_v6_source",n.name)))
  if n.is_visible_in_tree():visible_count+=1
  if n.get_node_or_null(n.skeleton)!=stage.rig:all_bound=false
 check(all_bound,label+" all layers use One skeleton")
 check(active or visible_count==0,label+" hidden under towel or after removal")
 check(not active or outfit.pieces.size()==4 and visible_count==4,label+" four real opaque outfit pieces shown together")
 if active:
  check(stage.parts.Stride==original_stride and stage.parts.Stride.is_visible_in_tree(),label+" original Stride node is the visible shoe")
  for old in ["shirt","shorts","sneakers","Noir","Iris","Satin","Luna"]:
   if stage.parts.has(old):
    check(not stage.parts[old].is_visible_in_tree(),label+" no duplicate legacy "+old)
  check(not stage.morphs.feet.bare.is_visible_in_tree() and stage.morphs.feet.covered.is_visible_in_tree() and stage.mats.body[0].get_shader_parameter("chunky")==true and stage.visible_footwear()==4,label+" original Stride foot coverage, no duplicate bare feet")
 check(stage.parts.body==original_body and stage.rig.get_bone_count()==54,label+" original One mesh and 54-joint rig")
 check(original_figure()==original_rest_shapes,label+" outfit does not reshape or otherwise override original body")
 # The previous Ash controller used this exact avatar reshape. A historical
 # save is allowed to be readable; the old mesh/morph must not be reactivated.
 var curve=stage.parts.body.find_blend_shape_by_name("seatCurve")
 check(curve<0 or absf(stage.parts.body.get_blend_shape_value(curve))<.00001,label+" no old Ash posterior morph")
 print("STREET65_FIT ",label," active=",active," meshes=",mesh_names)

func assert_catalog(label:String):
 var all:Array=game.shop_clothes()
 var street=[]
 var ash=[]
 for item in all:
  if str(item.id)==SKU or "стрит" in str(item.name).to_lower():street.append(item)
  if "ash" in str(item.id).to_lower() or "ash" in str(item.name).to_lower():ash.append(item)
 check(ash.is_empty(),label+" Ash absent from paid and free catalog")
 check(street.size()==1,label+" exactly one Street Signal SKU")
 if street.size()!=1:return {}
 var item:Dictionary=street[0]
 check(str(item.id)==SKU and str(item.slot)==SKU,label+" same one ID and one Boolean outfit slot")
 check(int(item.price)==PRICE,label+" displayed catalog price 10,000")
 check(item.get("texture") is Texture2D,label+" shop picture loads")
 return item

func start_stage():
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 await tick(5)
 game=stage.career_game
 if not is_instance_valid(game):
  check(false,"real career scene launched");return false
 game.life.real_seconds_per_game_hour=1.e8
 game.life.autosave=false
 original_stride=stage.parts.Stride
 original_stride_materials.clear()
 for i in original_stride.mesh.get_surface_count():
  original_stride_materials.append(original_stride.get_surface_override_material(i))
 original_body=stage.parts.body
 original_rest_shapes=original_figure()
 game.audio_session.title.play_requested.emit()
 await tick(6)
 return true

func shut_stage():
 if not is_instance_valid(stage):return
 if is_instance_valid(game):
  game.audio_session.director.shutdown()
  game.life.minute_hook=Callable()
 stage.queue_free()
 stage=null
 game=null
 await tick(8)

func enter_no_purchase_creator():
 stage.panel.navigate(4)
 await tick(3)
 check(pick_button(stage.panel.pane,"Ash",true)==null,"no legacy Ash on creator Style")
 check(not game.can_equip_street_signal(),"not equippable by unaffiliated creator")
 stage.state[SKU]=true
 stage.apply()
 assert_fit(false,"creator force flag cannot wear a paid SKU")
 stage.state[SKU]=false
 stage.apply()
 game.confirm_creation()
 await process_frame
 if not is_instance_valid(game.start_dialog):
  check(false,"real creation confirmation exists");return false
 game.start_dialog.get_ok_button().pressed.emit()
 await tick(14)
 check(game.is_created() and is_instance_valid(game.roam),"created actual apartment career")
 return game.is_created() and is_instance_valid(game.roam)

func open_store_confirmation(phase:String):
 game.open_phone("clothes")
 await tick(6)
 if pick_button(game.phone,"Комплекты")!=null:await press(game.phone,"Комплекты")
 var card=price_button(game.phone,false)
 check(card!=null and card.name=="StreetSignalPurchase",phase+" price row points to exact Street Signal UI slot")
 if card==null:return null
 card.pressed.emit()
 await tick(5)
 var buy=price_button(game.phone,true,true)
 check(buy!=null and buy.name=="StreetSignalConfirmPurchase",phase+" native purchase confirmation exposes exact payable SKU")
 return buy

func run_fresh():
 if not await start_stage():return
 check(balance()==NORMAL_NEW_BALANCE,"new career starts exactly at test 100,000")
 check(int(game.life.s.ledger[0].balance)==NORMAL_NEW_BALANCE and int(game.life.s.ledger[0].amount)==NORMAL_NEW_BALANCE,"new account genesis ledger matches opening balance")
 var sku=assert_catalog("new game")
 if sku.is_empty():return
 check(not bool(sku.owned) and not game.buy_clothes(SKU).ok,"creator cannot buy free or before career creation")
 if not await enter_no_purchase_creator():return
 initial_wear=game.view()
 check(not owned() and not worn() and not equipped_in_state() and not game.can_equip_street_signal(),"new career owns no free copy")
 var starter=game.life.s.wardrobe.wear.duplicate(true)
 # Arrange scratch wallet through the same accounting ledger as ordinary actions.
 check(game.life.spend(NORMAL_NEW_BALANCE-(PRICE-1),"QA fixture starting budget"),"isolated test account can reach 9,999")
 var buy=await open_store_confirmation("9,999")
 if buy!=null:check(buy.disabled,"9,999 actual purchase control blocked")
 await snapshot("01-store-insufficient")
 var before_cheap=game.life.s.duplicate(true)
 check(not game.buy_clothes(SKU).ok and game.life.s==before_cheap,"9,999 rejected with zero balance, ledger, or ownership changes")
 game.phone.close_phone()
 await tick(4)
 game.life._post(1,"QA fixture adds one virtual rouble")
 check(balance()==PRICE,"exact 10,000 boundary reached in isolated profile")
 # Fixture mutation is deliberately not a gameplay purchase; align the visible HUD once before checkout.
 game._refresh_hud()
 check(int(game.roam.hud.hud_skin57.cash)==PRICE,"actual apartment HUD starts exact checkout at 10,000")
 var original_save_path=game.life.save_path
 var before_fail=game.life.s.duplicate(true)
 game.life.save_path="user://__street65_qa_nonexistent_folder__/cannot-save"
 var failed=game.buy_clothes(SKU)
 game.life.save_path=original_save_path
 check(not bool(failed.get("ok",false)) and game.life.s==before_fail and not owned(),"deliberate write failure rolls back cash, ledger, owned, notices and wear")
 check(int(game.roam.hud.hud_skin57.cash)==PRICE,"failed write leaves the displayed 10,000 intact")
 var count=game.life.s.ledger.size()
 buy=await open_store_confirmation("10,000")
 if buy==null:return
 check(not buy.disabled,"exact 10,000 actual purchase confirmation enabled")
 await snapshot("02-store-confirm")
 buy.pressed.emit()
 await tick(8)
 check(owned() and game.can_equip_street_signal(),"one paid kit owned after actual confirmation")
 check(balance()==0 and game.life.s.ledger.size()==count+1 and int(game.life.s.ledger.back().amount)==-PRICE,"one and only one 10,000 debit")
 check(game.life.s.wardrobe.wear==starter and not equipped_in_state() and not worn(),"purchase does not silently equip")
 check(FileAccess.file_exists(original_save_path+".a") and FileAccess.file_exists(original_save_path+".b"),"creation and purchase stored in normal A/B save slots")
 var disk=Life.new()
 check(disk.load_game() and int(disk.s.cash)==0 and SKU in disk.s.wardrobe.owned and not bool(disk.s.wardrobe.wear.get(SKU,false)),"purchase persists and remains unworn after readback")
 var before_duplicate=game.life.s.duplicate(true)
 _duplicate_outcome(game.buy_clothes(SKU),before_duplicate)
 await snapshot("03-store-owned")
 game.phone.close_phone()
 await tick(4)
 check(int(game.roam.hud.hud_skin57.cash)==0,"successful purchase immediately refreshes the actual apartment wallet")
 if not await open_paid_closet(str(sku.name),"closet preview"):return
 assert_fit(true,"closet preview")
 await snapshot("04-native-closet-preview")
 game.closet.close_closet(false)
 await tick(4)
 check(not worn() and not equipped_in_state(),"cancel preview restores starter without saving")
 assert_fit(false,"cancel paid preview")
 for i in original_stride.mesh.get_surface_count():
  check(original_stride.get_surface_override_material(i)==original_stride_materials[i],"cancel restores original Stride surface override "+str(i))
 if not await open_paid_closet(str(sku.name),"closet confirm"):return
 await press(game.closet,"Сохранить образ")
 check(worn() and equipped_in_state(),"real closet save equips the single owned set")
 assert_fit(true,"equipped in apartment")
 await snapshot("05-native-equipped")
 check(disk.load_game() and bool(disk.s.wardrobe.wear.get(SKU,false)) and int(disk.s.cash)==0,"actual disk save preserves ownership, wear and correct post-purchase balance")
 await exercise_motion()
 # Simulate the real game's post-shower state only in this throwaway profile.
 game.life.s["towel_mode"]=true
 game.apply_towel_mode()
 check(stage.towel_visible and worn(),"towel temporarily suspends gear without deleting saved wear")
 assert_fit(false,"during towel")
 if not await open_paid_closet(str(sku.name),"towel preview"):return
 check(not stage.towel_visible and game.towel_mode(),"owned preview safe while towel remains underlying saved state")
 assert_fit(true,"after-shower actual fitting preview")
 game.closet.close_closet(false)
 await tick(4)
 check(stage.towel_visible and game.towel_mode() and worn(),"cancel preview restores towel and keeps paid saved wear")
 if not await open_paid_closet(str(sku.name),"towel confirm"):return
 await press(game.closet,"Надеть выбранное")
 check(not stage.towel_visible and not game.towel_mode() and worn(),"after-shower confirmation atomically ends towel mode and keeps paid set")
 assert_fit(true,"after-shower confirmed wear")
 # Reload real scene in the same disposable profile, not just a Dictionary.
 await shut_stage()
 if not await start_stage():return
 check(game.is_created() and game.can_equip_street_signal() and worn() and balance()==0,"real reload restores owned/equipped paid outfit and balance")
 assert_fit(true,"real app reload")
 if not await open_paid_closet(str(sku.name),"remove set"):return
 if not await press(game.closet,"Снять"):return
 check(not equipped_in_state(),"real Remove hides the full set immediately")
 assert_fit(false,"remove all pieces")
 await press(game.closet,"Сохранить образ")
 check(not worn() and owned() and balance()==0,"remove retains ownership, restores normal wear and charges nothing")
 check(game.life.s.wardrobe.wear.get("vest")==starter.get("vest") and game.life.s.wardrobe.wear.get("denims")==starter.get("denims") and game.life.s.wardrobe.wear.get("foot")==starter.get("foot"),"remove restores underlying top, bottom and shoe selections")
 check(disk.load_game() and not bool(disk.s.wardrobe.wear.get(SKU,false)) and SKU in disk.s.wardrobe.owned and int(disk.s.cash)==0,"unequipped state survives actual A/B save reload")

func _duplicate_outcome(_result:Dictionary,expected:Dictionary):
 check(game.life.s==expected and balance()==0,"duplicate purchase idempotent and no second debit/notice/slot")

func open_paid_closet(title:String,label:String)->bool:
 game.closet.open_closet()
 await tick(4)
 check(pick_button(game.closet,"Ash",true)==null,label+" no legacy Ash choice")
 var ok=await press(game.closet,title)
 check(ok,label+" actual shared kit row selectable")
 return ok

func native_key(sc:Key,is_down:bool):
 var ev:=InputEventKey.new()
 ev.physical_keycode=sc
 ev.keycode=sc
 ev.pressed=is_down
 Input.parse_input_event(ev)

func exercise_motion():
 if not is_instance_valid(game.roam) or DisplayServer.get_name()=="headless":return
 var roam=game.roam
 var start:Vector3=roam.body.global_position
 native_key(KEY_W,true)
 for i in 14:await physics_frame
 var step:Vector3=roam.body.global_position
 var active:bool=stage.living.walk.data_pose
 await snapshot("06-native-walk")
 native_key(KEY_W,false)
 for i in 4:await physics_frame
 native_key(KEY_D,true)
 for i in 12:await physics_frame
 var turn:Vector3=roam.body.global_position
 await snapshot("07-native-turn")
 native_key(KEY_D,false)
 motion_result={"start":str(start),"forward":str(step),"turn":str(turn),"active":active}
 check(active and start.distance_to(step)>.10 and step.distance_to(turn)>.08,"original apartment locomotion advances and turns in paid set")

func make_legacy():
 var fixture=Life.new()
 fixture.s.profile={"created":true,"appearance":{"name":"Старая Алиса","ash_v2":true,"vest":2,"denims":2,"foot":2}}
 fixture.s.wardrobe={"owned":["shirt","shorts","sneakers","Noir","ash_v2"],"wear":{"ash_v2":true,"vest":2,"denims":2,"foot":2,"color":1}}
 var setup=fixture.spend(NORMAL_NEW_BALANCE-12345,"QA legacy wallet already spent")
 check(setup and fixture.save_game(),"wrote synthetic old Ash save through ordinary save API")
 return setup

func run_legacy():
 if not make_legacy() or not await start_stage():return
 check(game.is_created() and balance()==12345 and int(game.life.s.ledger.back().balance)==12345,"existing career opens with original non-100,000 balance and ledger")
 check(str(game.life.s.profile.appearance.name)=="Старая Алиса" and "Noir" in game.life.s.wardrobe.owned,"legacy profile and unrelated wardrobe ownership retained")
 check(not owned() and not worn() and not game.can_equip_street_signal(),"legacy Ash ownership does not grant new paid SKU")
 assert_catalog("legacy")
 assert_fit(false,"legacy Ash does not render")
 stage.state[SKU]=true
 stage.apply()
 assert_fit(false,"unowned legacy force flag fails closed")
 stage.state[SKU]=false
 stage.apply()
 game.closet.open_closet()
 await tick(4)
 check(pick_button(game.closet,"Ash",true)==null and pick_button(game.closet,"Стрит",true)==null,"legacy has neither obsolete Ash nor unowned paid set in actual closet")
 game.closet.close_closet(false)
 await tick(4)
 check(game.life.save_game(),"old career can save a new A/B generation without resetting any balance")
 var disk=Life.new()
 check(disk.load_game() and int(disk.s.cash)==12345 and SKU not in disk.s.wardrobe.owned and not bool(disk.s.wardrobe.wear.get(SKU,false)),"existing balance kept on saved and reloaded format")
 await snapshot("08-existing-career-unchanged-balance")

func run():
 if OS.get_environment("STREET65_QA_ISOLATED")!="1" or OS.get_environment("XDG_DATA_HOME").is_empty():
  printerr("Use the disposable profile runner");quit(2);return
 if FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
  printerr("The QA profile already contains a save, refusing to touch it");quit(2);return
 capture_dir=OS.get_environment(PICTURE_DIR_ENV)
 RenderingServer.render_loop_enabled=false
 if OS.get_environment("STREET65_QA_CASE")=="legacy":await run_legacy()
 else:await run_fresh()
 await shut_stage()
 for i in 8:
  OS.delay_msec(8)
  await process_frame
 print("STREET65_RESULT ",JSON.stringify({"case":OS.get_environment("STREET65_QA_CASE"),"checks":checks,"passed":completed.size(),"failed":failures,"motion":motion_result,"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method()}))
 quit(0 if failures.is_empty() and checks>1 else 1)
