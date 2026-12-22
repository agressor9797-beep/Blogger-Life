extends SceneTree
# Run with the official Godot 4.5.1 and a disposable XDG_DATA_HOME.
const Life = preload("res://career/life.gd")
const Portable = preload("res://career/portable_save.gd")
const SLOT := "user://atelier_life56.a"
const LOOKS := "user://atelier-looks-v1.json"
const RETIRED := ["ash_v2", "street_signal"]
var checks := 0
var failures: Array[String] = []
var stage
var game

func _initialize():
 root.size=Vector2i(1280,720)
 run.call_deferred()

func check(ok:bool,label:String):
 checks+=1
 if not ok:
  failures.append(label)
  printerr("NO_ASH60_FAIL ",label)

func press(parent,caption:String)->bool:
 for b in parent.find_children("*","Button",true,false):
  if b.is_visible_in_tree() and not b.disabled and b.text.trim_prefix("✓  ")==caption:
   b.pressed.emit()
   await process_frame
   await process_frame
   return true
 return false

func mount():
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 for i in 4:await process_frame
 game=stage.career_game
 game.life.real_seconds_per_game_hour=1.e8
 game.audio_session.title.play_requested.emit()
 for i in 6:await process_frame

func unmount():
 game.audio_session.director.shutdown()
 game.life.minute_hook=Callable()
 stage.queue_free()
 stage=null
 game=null
 for i in 10:await process_frame

func clean_rows(rows:Array,label:String):
 for q in rows:
  if q.id in RETIRED:
   check(false,label+": "+q.id)
   return
 check(true,label)

func check_fallback():
 check(stage.parts.shirt.visible and stage.parts.Jeans.visible and stage.parts.sneakers.visible,"real shirt, jeans, shoes instead of retired outfit")
 check(stage.visible_footwear()==2 and stage.morphs.feet.covered.visible and not stage.morphs.feet.bare.visible,"ordinary shoes with ordinary feet backing")
 for id in ["01_Noir","02_Ash","03_Vesper","04_Iris"]:
  check(not is_instance_valid(stage.rig.find_child(id,true,false)),"no dedicated bundle mesh "+id)

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(SLOT) or FileAccess.file_exists("user://atelier_life56.b") or FileAccess.file_exists(LOOKS):
  printerr("Use a fresh isolated XDG_DATA_HOME.")
  quit(2)
  return
 await mount()
 stage.panel.navigate(4)
 check(not await press(stage.panel.pane,"Комплект Ash · карго и топ"),"no Ash in creator")
 check(await press(stage.panel.pane,"Топ") and stage.parts.Noir.visible,"starter top still works")
 check(await press(stage.panel.pane,"Футболка") and stage.parts.shirt.visible,"starter shirt still works")
 for id in RETIRED:check(not stage.panel.lookbook.items.has(id),"no retired editor catalog entry "+id)
 clean_rows(game.shop_clothes(),"no Ash or V6.5 in clothing shop")
 game.confirm_creation()
 await process_frame
 game.start_dialog.get_ok_button().pressed.emit()
 for i in 10:await process_frame
 check(game.is_created(),"new career starts")
 for id in RETIRED:check(not game.life.s.wardrobe.owned.has(id),"no retired item pre-owned "+id)
 var money:int=game.life.s.cash
 var ledger:Array=game.life.s.ledger.duplicate(true)
 for id in RETIRED:check(not game.buy_clothes(id).ok,"retired purchase rejected "+id)
 check(game.life.s.cash==money and game.life.s.ledger==ledger,"no balance or ledger mutation")
 check(game.buy_clothes("Jeans").ok,"ordinary shop purchase still works")
 game.closet.open_closet()
 clean_rows(game._clothes(true),"no retired wardrobe listings")
 check(await press(game.closet.rows,"Джинсы"),"ordinary jeans can be selected in wardrobe")
 game.closet.close_closet(true)
 check_fallback()
 var old:Dictionary=game.life.s.duplicate(true)
 old.cash=321
 old.profile.appearance["seatLift"]=73
 old.profile.appearance["ash_v2"]=true
 old.wardrobe.wear["ash_v2"]=true
 old.wardrobe.owned.append_array(["ash_v2","ash_v2"])
 var old_slot:PackedByteArray=game.life._encode_snapshot({"magic":Life.SAVE_MAGIC,"version":1,"revision":200,"carry":0.,"state":old})
 var old_text:=Portable.encode(old_slot)
 check(old_text.ok,"legacy portable fixture")
 var old_file:=FileAccess.open(SLOT,FileAccess.WRITE)
 old_file.store_buffer(old_slot)
 old_file.close()
 var old_looks:=FileAccess.open(LOOKS,FileAccess.WRITE)
 old_looks.store_string(JSON.stringify({"version":1,"looks":[{"name":"Старый образ","wear":{"ash_v2":true,"vest":2,"denims":3,"foot":2}}]}))
 old_looks.close()
 await unmount()
 await mount()
 check(game.is_created() and game.life.s.cash==321 and stage.state.seatLift==73,"old career, money and body customisation load")
 check(not game.life.s.profile.appearance.has("ash_v2") and not game.life.s.wardrobe.wear.has("ash_v2") and not game.life.s.wardrobe.owned.has("ash_v2"),"legacy metadata cleaned without hiding other items")
 check(game.life.s.wardrobe.owned.has("Jeans"),"purchased item retained")
 check(FileAccess.get_file_as_bytes(SLOT)==old_slot,"loading did not overwrite old save")
 check(game.life.inspect_portable_save(old_text.text).ok,"old portable code still accepted")
 var recipient=Life.new()
 recipient.save_path="user://legacy60_portable"
 check(recipient.import_portable_save(old_text.text).ok,"old portable code imports")
 check(recipient.load_game() and recipient.s.cash==321 and not recipient.s.wardrobe.wear.has("ash_v2"),"old portable can load benign wardrobe")
 check(not stage.panel.lookbook.looks[0].wear.has("ash_v2") and stage.panel.lookbook.looks[0].wear.denims==3,"old saved look preserves normal clothes only")
 check_fallback()
 game.life.s["towel_mode"]=true
 game.apply_towel_mode()
 check(stage.towel_visible,"towel still visible after shower")
 game.closet.open_closet()
 check(game.closet.restore_button.is_visible_in_tree(),"restore ordinary clothes offered after shower")
 game.closet.restore_button.pressed.emit()
 for i in 4:await process_frame
 check(not game.life.s.towel_mode and not stage.towel_visible,"restore regular clothing clears towel and saves")
 check_fallback()
 await unmount()
 print("NO_ASH60_RESULT ",checks," checks failures=",failures)
 quit(0 if failures.is_empty() else 1)
