extends SceneTree
# Two-engine regression: generate fixture files with the unmodified #60 project and
# -- --seed60, then run with #61. ATELIER_QA61_FIXTURES must be an empty test dir
# when seeding; XDG_DATA_HOME must be disposable on both runs. No player data.
const Life=preload("res://career/life.gd")
const Channel=preload("res://career/channel.gd")
const Portable=preload("res://career/portable_save.gd")
const KEY="ash_v2"
const CASES=["layers","empty","inactive","absent","dress"]
var checks:=0
var failures:Array[String]=[]
var dir:String
func _initialize():
 root.size=Vector2i(1280,720)
 run.call_deferred()
func ck(ok:bool,label:String)->bool:
 checks+=1
 if not ok:
  failures.append(label)
  printerr("REMOVE61_FAIL ",label)
 return ok
func save_var(path:String,value:Variant):
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_var(value); f.close()
func read_var(path:String)->Variant:
 var f=FileAccess.open(path,FileAccess.READ)
 if not f:return null
 return f.get_var()
func write_text(path:String,value:String):
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(value);f.close()
func wear(which:String)->Dictionary:
 var w={"vest":1,"denims":3,"foot":1,"rider":false,"satin_top":false,"satin_bottom":false,"belt":true,"chain":true,"watch":false,"hosiery":1,"hosiery_color":2,"color":2,"trouser":4,"trainer":1,"batch_top":"","batch_bottom":"","batch_outer":"","batch_extra":"sunvisor"}
 if which!="absent":w[KEY]=which!="inactive"
 if which in ["empty","inactive","absent"]:
  w.vest=0;w.denims=0;w.foot=0
 if which=="dress":
  w.vest=0;w.denims=0;w.batch_top="tennisdress"
 return w
func fixture60(which:String):
 var life=Life.new();life.save_path=dir.path_join(which);life.autosave=false
 var c=Channel.new(life);life.minute_hook=c.on_time_advanced
 var appearance=wear(which);appearance.merge({"name":"One QA","skin":3,"eye":2,"hair":2,"seatLift":69,"face":63})
 var owned=["Noir","Jeans","Ivory","Jade","sunvisor","tennisdress","shirt","shorts","sneakers"]
 if which!="absent":owned.insert(3,KEY)
 life.s.profile={"created":true,"appearance":appearance,"desktop_video_form":{"title":"Мой ролик","cover":"mint"}}
 life.s.wardrobe={"wear":wear(which),"owned":owned}
 ck(c.create_channel("Atelier QA").ok,which+" create true channel")
 ck(c.start_video("vlog","morning").ok,which+" create true draft")
 ck(life.buy_gear("tripod"),which+" record initial purchase")
 ck(life.order_food({"soup":1}),which+" pending real order")
 life.s.energy=62.;life.s.satiety=54.
 ck(life.save_game(),which+" genuine legacy local save")
 var exported:Dictionary=life.export_portable_save()
 if ck(exported.ok,which+" genuine legacy transfer code"):write_text(dir.path_join(which+".code"),exported.text)
 save_var(dir.path_join(which+".state"),life.s)
 life.minute_hook=Callable()
func expected(which:String)->Dictionary:
 var s:Dictionary=read_var(dir.path_join(which+".state"))
 for w in [s.profile.appearance,s.wardrobe.wear]:
  w.erase(KEY)
  if which=="empty":
   w.vest=2;w.denims=2;w.foot=2
 s.wardrobe.owned.erase(KEY)
 return s
func paths(which:String,suffix:String)->String:
 return "user://qa61-"+which+"-"+suffix
func compare60(which:String):
 var exp=expected(which)
 var last:Dictionary={}
 for kind in ["local","portable"]:
  var dest=paths(which,kind)
  var old=Life.new();old.save_path=dest
  if kind=="local":
   var shared:Dictionary=old.portable_code_from_backup(FileAccess.get_file_as_bytes(dir.path_join(which+".a")))
   if ck(shared.ok,which+" convert authentic old backup"):
    var wire:PackedByteArray=Portable.decode(shared.text).snapshot
    ck(bytes_to_var(wire.slice(32)).state==exp,which+" converted backup is clean, all progress preserved")
  if kind=="local":
   for slot in [".a",".b"]:
    var src=dir.path_join(which+slot)
    if FileAccess.file_exists(src):
     ck(DirAccess.copy_absolute(src,ProjectSettings.globalize_path(dest+slot))==OK,which+" stage local "+slot)
  else:
   var code=FileAccess.get_file_as_string(dir.path_join(which+".code"))
   var prev=old.inspect_portable_save(code)
   ck(prev.ok and prev.preview.name=="One QA" and prev.preview.cash==exp.cash,which+" preview old share code")
   ck(old.import_portable_save(code).ok,which+" restore legacy portable save")
  var life=Life.new();life.save_path=dest
  if not ck(life.load_game(),which+" "+kind+" load"):continue
  ck(life.s.profile==exp.profile,which+" "+kind+" editor appearance, face, title and clothes")
  ck(life.s.wardrobe==exp.wardrobe,which+" "+kind+" owned and equipped including unrelated layers")
  var others:Dictionary=life.s.duplicate(true);others.erase("wardrobe");others.erase("profile")
  var wanted:Dictionary=exp.duplicate(true);wanted.erase("wardrobe");wanted.erase("profile")
  ck(others==wanted,which+" "+kind+" every non-clothing field incl. economy and active career")
  var out:Dictionary=life.export_portable_save()
  if ck(out.ok,which+" "+kind+" new transferable code"):
   var raw:PackedByteArray=Portable.decode(out.text).snapshot
   var encoded:Dictionary=bytes_to_var(raw.slice(32))
   ck(encoded.state==exp,which+" "+kind+" wire payload omits retired data")
  ck(life.save_game(),which+" "+kind+" normal resave")
  var after=Life.new();after.save_path=dest
  ck(after.load_game() and after.s==exp,which+" "+kind+" resave/reload idempotence")
  if kind=="local":last=life.s.duplicate(true)
  else:ck(life.s==last,which+" disk and portable produce identical data")
func texts(container:Node)->Array:
 var out=[]
 for c in container.find_children("*","",true,false):
  if c is Button or c is Label:out.append(c.text)
 return out
func same_json_slots(left:Dictionary,right:Dictionary)->bool:
 # JSON parser represents numbers as floats, including newly migrated integer slots.
 if left.size()!=right.size():return false
 for k in right:
  if not left.has(k) or left[k]!=right[k]:return false
 return true
func has_outfit(labels:Array)->bool:
 for t in labels:
  if str(t).contains("Ash") or str(t).to_lower().contains("стрит-сигнал") or str(t).contains("Vesper"):return true
 return false
func scene():
 # Read the untouched legacy A/B slots through the game's actual entry scene.
 for slot in [".a",".b"]:
  var src=dir.path_join("layers"+slot)
  if FileAccess.file_exists(src):ck(DirAccess.copy_absolute(src,ProjectSettings.globalize_path("user://atelier_life56"+slot))==OK,"install legacy profile "+slot)
 var looks={"version":1,"looks":[{"name":"Личный лук","wear":wear("layers")},{"name":"База","wear":wear("empty")},{"name":"Без обуви","wear":wear("inactive")},null]}
 write_text("user://atelier-looks-v1.json",JSON.stringify(looks))
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 for i in 4:await process_frame
 var game=stage.career_game
 var expected_state=expected("layers")
 ck(game.is_created() and stage.state.name=="One QA" and stage.state.seatLift==69,"existing character opened, face/body unchanged")
 var lookbook=stage.panel.lookbook
 ck(not lookbook.items.has(KEY) and not game.items.has(KEY) and not KEY in game.FREE,"no shop, catalog or free-item ID")
 ck(not stage.state.has(KEY) and not lookbook.snapshot().has(KEY),"no live toggle or saved toggle")
 ck(not lookbook.TYPES.has("outfit"),"no empty outfit filter")
 for i in range(3):
  var entry=lookbook.looks[i]
  var w=entry.wear
  ck(not w.has(KEY) and same_json_slots(w,expected(["layers","empty","inactive"][i]).wardrobe.wear), "lookbook migration slot "+str(i))
 ck(lookbook.looks[0].name=="Личный лук" and lookbook.looks[2].name=="Без обуви" and lookbook.looks[3]==null,"preserve saved look names and empty slot")
 ck(lookbook.write_looks() and not FileAccess.get_file_as_string(lookbook.SAVE).contains(KEY),"normal preset resave writes clean lookbook")
 for path in ["01_Noir.glb","02_Ash.glb","03_Vesper.glb","04_Iris.glb","ash_preview.png","02_Ash_Twill_BaseColor.png"]:
  ck(not ResourceLoader.exists("res://data/atelier57/"+path),"retired runtime resource absent: "+path)
 ck(not ResourceLoader.exists("res://atelier_fit.gd"),"exclusive outfit loader removed")
 ck(stage.parts.Noir.visible and stage.parts.Jeans.visible and stage.parts.sneakers.visible and stage.mats.sneakers[0].get_shader_parameter("ivory") and stage.visible_footwear()==1,"legacy covered underlying items visibly fitted to One")
 ck(not has_outfit(texts(stage)), "no retired labels on title/editor")
 game.audio_session.title.play_requested.emit()
 for i in 4:await process_frame
 game.life.real_seconds_per_game_hour=1.e8
 ck(is_instance_valid(game.roam) and is_instance_valid(game.phone),"restore real apartment and phone")
 if is_instance_valid(game.roam) and is_instance_valid(game.phone):
  ck(game.life.s.cash==expected_state.cash and game.life.s.wardrobe==expected_state.wardrobe,"continuing from title preserves cash/inventory")
  var rows=game.shop_clothes()
  var ids=rows.map(func(r):return r.id)
  ck(ids.size()>20 and not KEY in ids and "Noir" in ids and "linen_bottom" in ids,"full live shop, separate Noir and Iris items remain")
  var balance=game.life.s.cash
  ck(not game.buy_clothes(KEY).ok and game.life.s.cash==balance,"direct purchase of removed item rejected without charge")
  game.phone.open_app("clothes")
  for i in 3:await process_frame
  var labels=texts(game.phone)
  ck(labels.has("Магазин одежды") and labels.has("Футболка") and labels.has("Комплект Iris · низ") and not labels.has("Комплекты") and not has_outfit(labels),"actual phone store contents and filters")
  game.phone.close_phone()
  game.closet.open_closet()
  for i in 3:await process_frame
  labels=texts(game.closet.rows)
  ck(game.closet.visible and not has_outfit(labels) and not "Комплекты" in game.closet.categories and labels.size()>=4,"actual apartment closet, no retired outfit/filter")
  var selected=game._clothes(true).filter(func(r):return r.id=="shirt")
  if ck(selected.size()==1,"owned shirt can be selected"):
   game.closet._try_on(selected[0]);game.closet.close_closet(true)
   ck(stage.parts.shirt.visible and stage.parts.Jeans.visible and stage.parts.sneakers.visible and stage.mats.sneakers[0].get_shader_parameter("ivory") and game.life.s.wardrobe.wear.vest==2,"ordinary clothing can still equip, save, keep trousers and shoes")
 game.audio_session.director.shutdown();game.life.minute_hook=Callable()
 stage.queue_free()
 for i in 8:await process_frame
func new_game_scene():
 # Legacy creator sidecar must not resurrect the outfit or lose appearance sliders.
 var old=wear("empty");old.merge({"name":"One sidecar","face":59,"seatLift":69})
 write_text("user://one-look.json",JSON.stringify(old))
 var stage=load("res://studio.tscn").instantiate();root.add_child(stage)
 for i in 4:await process_frame
 var game=stage.career_game
 game.audio_session.title.play_requested.emit()
 for i in 4:await process_frame
 stage.panel.navigate(4)
 var labels=texts(stage.panel.pane)
 ck(stage.state.name=="One sidecar" and stage.state.seatLift==69 and stage.state.face==59 and not stage.state.has(KEY),"single-look file migrates without wiping character")
 ck(not has_outfit(labels) and labels.has("Футболка") and labels.has("Топ"),"actual new character style picker")
 ck(stage.parts.shirt.visible and stage.parts.shorts.visible and stage.parts.sneakers.visible,"new player visibly equipped with complete standard outfit")
 game.confirm_creation();await process_frame
 if ck(is_instance_valid(game.start_dialog),"normal new game confirmation"):
  game.start_dialog.get_ok_button().pressed.emit()
  for i in 6:await process_frame
  ck(game.is_created() and game.life.s.wardrobe.owned==["shirt","Noir","shorts","sneakers"] and not game.life.s.wardrobe.wear.has(KEY),"new profile contains ordinary free items, no removed ID")
 game.audio_session.director.shutdown();game.life.minute_hook=Callable()
 stage.queue_free()
 for i in 8:await process_frame
func run():
 dir=OS.get_environment("ATELIER_QA61_FIXTURES")
 if OS.get_environment("XDG_DATA_HOME").is_empty() or not dir.is_absolute_path() or not DirAccess.dir_exists_absolute(dir) or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
  printerr("Specify isolated XDG_DATA_HOME and ATELIER_QA61_FIXTURES.");quit(2);return
 if "--seed60" in OS.get_cmdline_user_args():
  if FileAccess.file_exists(dir.path_join("layers.state")):printerr("Refusing to overwrite fixture");quit(2);return
  for which in CASES:fixture60(which)
 elif "--new-game" in OS.get_cmdline_user_args():
  await new_game_scene()
 else:
  if not FileAccess.file_exists(dir.path_join("absent.state")):printerr("Generate legacy fixtures first");quit(2);return
  for which in CASES:compare60(which)
  await scene()
 print("REMOVE61_RESULT ",checks," checks, failures=",failures)
 quit(0 if failures.is_empty() else 1)
