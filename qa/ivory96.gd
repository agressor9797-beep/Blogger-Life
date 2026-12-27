extends SceneTree
# Independent test against actual boot, stage and user save. Run with isolated XDG_DATA_HOME.
var checks=0
var failures=0
var stage
var game
var session
var headless=false
var mode="fresh"
var oldshot={}
var capture_dir=""

func _initialize():
 run.call_deferred()

func check(ok:bool,label:String)->bool:
 checks+=1
 if ok:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)
 return ok

func finish():
 print("IVORY96_RESULT checks=",checks," failures=",failures," mode=",mode," display=",DisplayServer.get_name()," version=",Engine.get_version_info().string)
 shutdown.call_deferred(int(failures>0))

func shutdown(code:int):
 if is_instance_valid(current_scene):current_scene.queue_free()
 stage=null;game=null;session=null
 for i in 3:await process_frame
 quit(code)

func frames(n:int):
 for i in n:await process_frame
func steps(n:int):
 for i in n:await physics_frame

func capture(label:String):
 if headless:return
 for i in 4:await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 if check(img!=null and not img.is_empty(),"render "+label):
  if not capture_dir.is_empty():check(img.save_png(capture_dir.path_join(label+".png"))==OK,"PNG "+label)

func slot(life,path:String):
 var a=life._read_snapshot(path+".a")
 var b=life._read_snapshot(path+".b")
 return a if int(a.get("revision",0))>=int(b.get("revision",0)) else b

func has_body_shapes(mesh):
 var expected=["weight","muscle","waist","hip","shoulder","chest","arms","legs","chestCompact","chestLift","chestSpacing","seatCurve","seatLift"]
 if mesh.get_blend_shape_count()<expected.size():return false
 for j in expected.size():
  if str(mesh.get_blend_shape_name(j))!=expected[j]:return false
 for j in range(expected.size(),mesh.get_blend_shape_count()):
  var k:String=str(mesh.get_blend_shape_name(j))
  if not (k.begins_with("IvoryPose") or k.begins_with("IvoryFit") or k.begins_with("ivoryShortPose_") or k.begins_with("ivoryTopPose_")):return false
 return true

func show_item(id:String):
 var wore=stage.state.outfit==id
 if id=="ivory":
  wore=wore and stage.ivory.pieces.all(func(x):return x.visible) and stage.aster.pieces.all(func(x):return not x.visible)
 else:
  wore=wore and stage.aster.pieces.all(func(x):return x.visible) and stage.ivory.pieces.all(func(x):return not x.visible)
 return wore

func visible_none():
 return stage.aster.pieces.all(func(x):return not x.visible) and stage.ivory.pieces.all(func(x):return not x.visible)

func outfit_button():
 return game.closet.find_child("IvoryOutfit",true,false)

func check_ledger_charge(value:int,before:Dictionary):
 var n:int=game.life.s.ledger.size()
 return int(game.life.s.cash)==value and n==before.ledger.size()+1 and int(game.life.s.ledger.back().amount)==-5000

func appearance_equal(old:Dictionary,new:Dictionary):
 for k in old:
  if k in ["outfit","aster_color"]:continue
  if old[k]!=new.get(k):return false
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--legacy95" in args:mode="legacy95"
 elif "--resume96" in args:mode="resume96"
 headless=DisplayServer.get_name()=="headless";capture_dir=OS.get_environment("IVORY96_CAPTURE")
 check(Engine.get_version_info().string.begins_with("4.5.1"),"Godot 4.5.1")
 check(ProjectSettings.get_setting("application/config/version").ends_with("96"),"96 build metadata")
 check(ProjectSettings.get_setting("application/config/name")=="Atelier Motion 84 Opt","unchanged data namespace")
 check(ProjectSettings.get_setting("rendering/renderer/rendering_method")=="forward_plus","desktop renderer retained")
 if not check(change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))==OK,"actual main entry"):finish();return
 var deadline=Time.get_ticks_msec()+90000
 while Time.get_ticks_msec()<deadline:
  await process_frame
  if is_instance_valid(current_scene) and current_scene.scene_file_path=="res://studio.tscn":
   stage=current_scene;await frames(8);break
  await create_timer(.02).timeout
 if not check(is_instance_valid(stage),"boot -> studio"):finish();return
 game=stage.career_game
 if not check(is_instance_valid(game),"career boot"):finish();return
 session=game.audio_session
 if not check(is_instance_valid(session),"audio/title boot"):finish();return
 check(stage.rig.get_bone_count()==54,"One original 54-bone rig")
 check(game.life.save_path=="user://atelier_life96","separate paid-entitlement slots")
 check(game.is_created()==(mode!="fresh"),"expected fixture mode")
 if mode=="legacy95":
  oldshot=slot(game.life,"user://atelier_life95")
  if not check(not oldshot.is_empty(),"real legacy95 fixture"):finish();return
  check(game.life.s.cash==oldshot.state.cash,"legacy money kept")
  check(game.life.s.gear==oldshot.state.gear,"legacy gear kept")
  check(appearance_equal(oldshot.state.profile.appearance,game.life.s.profile.appearance),"legacy body/face/hair/name preserved")
  check(game.life.s.wardrobe.owned==["aster"],"legacy Aster owned")
  check(int(game.life.s.wardrobe.wear.aster_color)==int(oldshot.state.wardrobe.wear.aster_color),"legacy Aster dye")
  check(game.life.s.wardrobe.wear.outfit=="aster","legacy default outfit")
  check(not game.owns_clothes("ivory"),"no accidental legacy entitlement")
 await capture("title")
 session.title._button.pressed.emit()
 await frames(10)
 if mode=="fresh":
  if not check(session.context=="editor" and stage.panel.root.is_visible_in_tree(),"creator opened"):finish();return
  check(show_item("aster"),"fresh editor Aster only")
  stage.panel.navigate(4);stage.panel.choose("aster_color",2);stage.state.name="Ivory QA"
  check(stage.aster.shade==2,"Aster mint creator")
  game.confirm_creation()
  await frames(8)
  if not check(is_instance_valid(game.start_dialog),"creator confirmation"):finish();return
  game.start_dialog.find_child("SandboxMode",true,false).pressed.emit()
  game.start_dialog.confirmed.emit()
 await steps(20)
 if not check(game.is_created() and is_instance_valid(game.roam),"actual apartment entered"):finish();return
 check(session.context=="world","world rendering context")
 game.life.autosave=false # avoid timing-related checkpoints; explicit fixture transactions still tested
 var lv=game.life
 check(game.shop_clothes().size()==2,"two complete outfit shop SKUs")
 var rows={}
 for row in game.shop_clothes():rows[row.id]=row
 if not check(rows.has("aster") and rows.has("ivory"),"Aster and Ivory catalog"):finish();return
 check(rows.aster.owned and rows.aster.price==0,"Aster free/owned")
 check(rows.ivory.price==5000 and rows.ivory.name=="Айвори","Ivory Russian name and exact price 5000")
 check(stage.ivory.pieces.size()==2,"two Ivory runtime pieces")
 for m in stage.ivory.pieces:
  check(m.mesh!=null and m.get_aabb().size.length()>.1,"runtime garment mesh "+m.name)
  check(m.skin==stage.parts.body.skin and m.skeleton==stage.parts.body.skeleton and has_body_shapes(m.mesh),"same skeleton and 13 original body shape keys "+m.name)
  var missing=0;var bad=0;var triangles=0
  for s in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(s)
   var pp=a[Mesh.ARRAY_VERTEX];var ix=a[Mesh.ARRAY_INDEX]
   var wi=a[Mesh.ARRAY_WEIGHTS];var bi=a[Mesh.ARRAY_BONES];var uv=a[Mesh.ARRAY_TEX_UV]
   triangles+=(ix.size() if ix!=null and ix.size()>0 else pp.size())/3
   if wi==null or bi==null or wi.size()!=pp.size()*4 or bi.size()!=wi.size() or uv==null or uv.size()!=pp.size():missing+=1;continue
   for k in pp.size():
    var wsum=0.0
    for z in 4:
     var weight=wi[4*k+z];var bone=bi[4*k+z];wsum+=weight
     if weight>0.00001 and (bone<0 or bone>=m.skin.get_bind_count()):bad+=1
    if absf(wsum-1.)>0.015 or not pp[k].is_finite():bad+=1
  check(missing==0 and bad==0,"valid finite skin, weights, UV "+m.name+" missing "+str(missing)+" invalid "+str(bad))
  print("RUNTIME_TRIANGLES ",m.name," ",triangles)
 if mode=="resume96":
  check(game.owns_clothes("ivory"),"paid entitlement loaded after restart")
  check(show_item("ivory"),"Ivory is worn after restart")
  check(lv.s.wardrobe.wear.outfit=="ivory" and int(lv.s.wardrobe.wear.aster_color)==3,"saved selected outfit + previous dye")
  check(lv.s.cash==1200,"exact balance preserved after restart")
  check(not lv.s.towel_mode,"dressed state persisted")
  game.closet.open_closet()
  if check(is_instance_valid(outfit_button()),"Ivory has closet row"):
   game.closet.dyes[0].pressed.emit();check(show_item("aster"),"restart closet Aster preview")
   game.closet.close_closet(false);check(show_item("ivory"),"restart cancel restored Ivory")
  await capture("resume-ivory")
  finish();return
 check(not game.owns_clothes("ivory") and not rows.ivory.owned,"Ivory locked before purchase")
 check(show_item("aster"),"Aster visible; Ivory hidden")
 # Actual shop's private 3D fitting preview can render an unowned SKU without entitlement.
 var old_view=game.view()
 var pre_fit=lv.s.duplicate(true)
 game.phone.open_app("clothes");game.phone._start_fitting63("ivory","clothes")
 await frames(6)
 var mannequin=game.phone.find_child("FittingStage63",true,false)
 if check(is_instance_valid(mannequin) and mannequin.subjects>0,"unowned shop fitting renders a private snapshot"):
  check(is_instance_valid(mannequin.doll.find_child("IvoryTop",true,false)) and is_instance_valid(mannequin.doll.find_child("IvoryShort",true,false)),"shop fitting contains both Ivory runtime meshes")
  check(not is_instance_valid(mannequin.doll.find_child("AsterTop",true,false)) and not is_instance_valid(mannequin.doll.find_child("AsterShort",true,false)),"shop fitting hides Aster")
  var yaw=mannequin.angle;mannequin.turn(1)
  check(absf(mannequin.angle-yaw)>.2,"shop fitting rotates 45 degrees")
  await capture("ivory-unowned-shop-fitting")
 check(game.view()==old_view and lv.s.cash==pre_fit.cash and lv.s.wardrobe==pre_fit.wardrobe and not game.owns_clothes("ivory"),"shop fitting leaves character, money and entitlement unchanged")
 game.phone.close_phone()
 for i in 45:
  if not game.phone.visible:break
  await process_frame
 game.closet.open_closet()
 var lockrow=outfit_button()
 check(not is_instance_valid(lockrow) or not lockrow.is_visible_in_tree() or lockrow.disabled,"locked Ivory not selectable in wardrobe")
 game.closet.close_closet(false)
 var base=lv.s.duplicate(true)
 # Unsupported id and free outfit cannot produce any debit.
 check(not game.buy_clothes("invented_test").ok and not game.buy_clothes("aster").ok,"invalid/free SKU purchase rejected")
 check(lv.s.cash==base.cash and lv.s.ledger==base.ledger and lv.s.wardrobe==base.wardrobe,"rejected purchases cannot debit/unlock")
 lv.s.cash=4999
 var reject_before=lv.s.duplicate(true)
 check(not game.buy_clothes("ivory").ok,"4999 cannot purchase at 5000")
 check(lv.s.cash==4999 and lv.s.ledger==reject_before.ledger and not game.owns_clothes("ivory"),"4999 failure atomic")
 # Direct appearance/persistence attempt from unowned state.
 var unauth=game.view();unauth.outfit="ivory"
 game.preview_appearance(unauth)
 var blocked=game.save_wear()
 check(not (lv.s.wardrobe.wear.get("outfit","aster")=="ivory" and not game.owns_clothes("ivory")),"unowned persistent equip rejected")
 game.apply_saved_wear()
 check(show_item("aster"),"unowned preview cannot survive saved-wear restoration")
 lv.s.cash=5000
 var pay_before=lv.s.duplicate(true)
 lv.autosave=true
 check(game.buy_clothes("ivory").ok,"exact 5000 purchase succeeds")
 check(check_ledger_charge(0,pay_before) and game.owns_clothes("ivory"),"one atomic 5000 debit + entitlement")
 check(not game.buy_clothes("ivory").ok and lv.s.cash==0 and lv.s.ledger.size()==pay_before.ledger.size()+1,"repeat purchase not charged")
 var paid_slot=slot(lv,lv.save_path)
 check(not paid_slot.is_empty() and "ivory" in paid_slot.state.wardrobe.owned and paid_slot.state.cash==0,"payment persisted to checked A/B snapshot")
 check(game.shop_clothes().filter(func(x):return x.id=="ivory")[0].owned,"shop row marked owned")
 game.phone.open_app("clothes")
 await frames(6)
 await capture("ivory-shop")
 game.phone.close_phone()
 for i in 30:
  if not game.phone.visible:break
  await process_frame
 game.closet.open_closet()
 var ivory=outfit_button()
 if not check(is_instance_valid(ivory) and ivory.is_visible_in_tree() and not ivory.disabled,"paid Ivory closet button"):finish();return
 ivory.pressed.emit()
 check(show_item("ivory"),"clothed preview shows Ivory only")
 await capture("ivory-fitting")
 game.closet.close_closet(false)
 check(show_item("aster") and lv.s.wardrobe.wear.outfit=="aster","cancel Ivory preview restored prior outfit")
 game.closet.open_closet();outfit_button().pressed.emit();game.closet.close_closet(true)
 check(show_item("ivory") and lv.s.wardrobe.wear.outfit=="ivory","dress paid Ivory")
 # Recolour Aster and keep the previous dye while changing back to Ivory.
 game.closet.open_closet();game.closet.dyes[3].pressed.emit()
 check(show_item("aster") and stage.aster.shade==3,"Aster retained and colour preview works")
 game.closet.close_closet(true)
 check(lv.s.wardrobe.wear.outfit=="aster" and lv.s.wardrobe.wear.aster_color==3,"Aster dye committed")
 game.closet.open_closet();outfit_button().pressed.emit();game.closet.close_closet(true)
 check(show_item("ivory") and lv.s.wardrobe.wear.aster_color==3,"Ivory switch preserves Aster dye")
 # Actual shower completion invokes life rules; then apply scene towel visibility.
 lv.s.hygiene=22.0
 check(lv.begin_toilet(),"toilet still functional");lv.advance_minutes(6)
 check(not lv.s.towel_mode and not lv.is_busy(),"toilet completes without towel")
 check(lv.begin_shower(),"shower still functional");lv.advance_minutes(12)
 game.apply_towel_mode()
 check(lv.s.towel_mode and lv.s.hygiene==100.0 and stage.towel_visible and visible_none(),"completed shower hides both outfits and sets towel/hygiene")
 game.closet.open_closet()
 check(game.closet.restore_button.visible,"restore previous outfit after shower available")
 outfit_button().pressed.emit()
 check(show_item("ivory") and lv.s.towel_mode and not stage.towel_visible,"towel fitting preview only")
 game.closet.close_closet(false)
 check(lv.s.towel_mode and stage.towel_visible and visible_none() and lv.s.wardrobe.wear.outfit=="ivory","cancel towel preview restores towel without committing")
 game.closet.open_closet();game.closet.restore_button.pressed.emit()
 check(show_item("ivory") and not lv.s.towel_mode,"return previous Ivory outfit restores clothing")
 check(lv.begin_shower(),"second shower");lv.advance_minutes(12);game.apply_towel_mode()
 game.closet.open_closet();outfit_button().pressed.emit();game.closet.close_closet(true)
 check(show_item("ivory") and not lv.s.towel_mode and not stage.towel_visible,"dress chosen Ivory and commit towel off")
 var pose_before=game.roam.body.position
 game.roam.hud.stick=Vector2(.6,.5)
 await steps(45)
 game.roam.hud.stick=Vector2.ZERO
 await steps(20)
 check(game.roam.body.position.is_finite() and pose_before.distance_to(game.roam.body.position)>.025,"walking still functions dressed Ivory")
 check(show_item("ivory"),"Ivory remains visible after locomotion")
 lv.s.cash=1200
 check(lv.save_game(),"96 final save")
 var exported=lv.export_portable_save()
 check(exported.ok,"paid outfit portable export")
 if exported.ok:
  var transfer=game.Life.new()
  transfer.save_path="user://ivory-qa-transfer"
  check(transfer.inspect_portable_save(exported.text).ok,"portable syntax/schema validated")
  check(transfer.import_portable_save(exported.text,true).ok,"new paid transfer imported")
  var readback=game.Life.new();readback.save_path=transfer.save_path
  check(readback.load_game() and "ivory" in readback.s.wardrobe.owned and readback.s.wardrobe.wear.outfit=="ivory" and readback.s.cash==1200,"portable preserves paid Ivory + cash")
 await capture("ivory-world")
 finish()
