extends SceneTree
# Run with a fresh XDG_DATA_HOME and the real studio scene.
const Life=preload("res://career/life.gd")
var stage
var game
var failures:Array[String]=[]
var checks:=0

func _initialize():
 root.size=Vector2i(1280,720)
 run.call_deferred()

func check(ok:bool,label:String):
 checks+=1
 if not ok:
  failures.append(label)
  printerr("ASH_FAIL ",label)

func press(parent,caption:String):
 for b in parent.find_children("*","Button",true,false):
  if b.is_visible_in_tree() and not b.disabled and b.text.contains(caption):
   b.pressed.emit()
   await process_frame
   await process_frame
   return
 check(false,"missing button "+caption)

func check_fit(active:bool):
 check(stage.ash.pieces.size()==4,"all four meshes are loaded")
 for piece in stage.ash.pieces:
  check(piece.visible==active and piece.get_node(piece.skeleton)==stage.rig,"One binding and visibility "+piece.name)
  if piece.name in ["02_Ash","03_Vesper"]:
   check(is_equal_approx(piece.get_blend_shape_value(piece.find_blend_shape_by_name("seatCurve")),.47),"fit "+piece.name)
 var body=stage.parts.body
 check(is_equal_approx(body.get_blend_shape_value(body.find_blend_shape_by_name("seatCurve")),.47),"body fit")
 check(stage.mats.body[0].get_shader_parameter("ash_cargo")==active,"body clipping mask")
 if active:
  for key in ["shirt","shorts","Noir","sneakers","Iris","Satin","Luna"]:
   check(not stage.parts[key].visible,"no underlying "+key)
  check(not stage.morphs.feet.bare.visible and not stage.morphs.feet.covered.visible,"no duplicate feet")

func edit_body():
 stage.panel.navigate(3)
 await press(stage.panel.pane,"Формы")
 var sliders=stage.panel.pane.find_children("*","HSlider",true,false)
 var keys=stage.morphs.GROUPS["Формы"].keys()
 check(sliders.size()==6 and stage.target<1.2,"six body controls with detail framing")
 if sliders.size()!=6:return
 for i in keys.size():
  var key=keys[i]
  var initial=stage.state[key]
  for v in [0,100,initial]:
   sliders[i].value=v
   check(stage.state[key]==v,"slider "+key)
   var body=stage.parts.body
   var weight=body.get_blend_shape_value(body.find_blend_shape_by_name(key))
   for part in stage.ash.pieces:
    var idx=part.find_blend_shape_by_name(key)
    if idx>=0:check(is_equal_approx(weight,part.get_blend_shape_value(idx)),"garment follows "+key)
  if key!="hip":
   var delta=stage.morphs.sculpt(Vector3(.07,1.21,.1) if key.begins_with("chest") else Vector3(.075,.86,-.11),key)
   check(delta.length()>.005,"nonzero field "+key)
 sliders[5].value=73
 stage.panel.step_history(false)
 check(stage.state.seatLift==50,"undo lift")
 stage.panel.step_history(true)
 check(stage.state.seatLift==73,"redo lift")
 stage.panel.navigate(4)
 await process_frame

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
  printerr("Use fresh XDG_DATA_HOME");quit(2);return
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 for i in 4:await process_frame
 game=stage.career_game
 var life=game.life
 life.real_seconds_per_game_hour=1.e8
 game.audio_session.title.play_requested.emit()
 for i in 5:await process_frame
 check(life.s.cash==Life.START_CASH and life.s.ledger[0].balance==life.s.cash and life.s.ledger[0].amount==life.s.cash,"opening account")
 stage.panel.navigate(4)
 await press(stage.panel.pane,"Комплект Ash")
 check_fit(true)
 await edit_body()
 var bindings:int=stage.morphs.bindings.size()
 await press(stage.panel.pane,"Футболка")
 check_fit(false)
 check(stage.state.seatLift==73,"shape survives clothes change")
 check(stage.parts.shirt.visible and stage.parts.shorts.visible and stage.parts.sneakers.visible,"restore starter")
 await press(stage.panel.pane,"Комплект Ash")
 game.confirm_creation()
 await process_frame
 game.start_dialog.get_ok_button().pressed.emit()
 for i in 10:await process_frame
 check(game.is_created() and life.s.wardrobe.wear.ash_v2,"creator saves Ash")
 check_fit(true)
 game.closet.open_closet()
 await press(game.closet,"Комплект Ash")
 game.closet._remove()
 check_fit(false)
 game.closet.close_closet(false)
 check_fit(true)
 game.closet.open_closet()
 await press(game.closet,"Топ")
 game.closet.close_closet(true)
 check_fit(false)
 check(stage.parts.Noir.visible and not life.s.wardrobe.wear.ash_v2,"switch to ordinary top")
 life.s.wardrobe.owned.erase("ash_v2")
 life.s.wardrobe.wear.erase("ash_v2")
 life.s.profile.appearance.erase("ash_v2")
 life.s.cash=321
 check(life.save_game(),"legacy wardrobe")
 var disk=Life.new()
 check(disk.load_game() and disk.s.cash==321 and not disk.s.wardrobe.wear.has("ash_v2"),"existing balance preserved")
 check(disk.s.profile.appearance.seatLift==73,"saved body settings")
 game.closet.open_closet()
 await press(game.closet,"Комплект Ash")
 game.closet.close_closet(true)
 check(disk.load_game() and disk.s.wardrobe.wear.ash_v2 and disk.s.cash==321,"existing player can save set for free")
 game.apply_starter()
 game.apply_saved_wear()
 check_fit(true)
 var code:Dictionary=life.export_portable_save()
 check(code.ok and disk.inspect_portable_save(code.text).ok,"portable save")
 stage.set_towel_mode(true)
 check_fit(false)
 stage.set_towel_mode(false)
 check_fit(true)
 check(stage.morphs.bindings.size()==bindings+stage.morphs.body_keys.size(),"only towel added bindings")
 game.audio_session.director.shutdown()
 game.life.minute_hook=Callable()
 stage.queue_free()
 stage=null;game=null
 for i in 12:
  OS.delay_msec(15)
  await process_frame
 print("ASH57_RESULT ",checks," checks, failures=",failures)
 quit(0 if failures.is_empty() else 1)
