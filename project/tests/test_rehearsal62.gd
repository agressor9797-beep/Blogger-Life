extends SceneTree
# Run with Godot 4.5.1 --headless --path project -s res://tests/test_rehearsal62.gd -- --legacy56.
const LIFE=preload("res://career/life.gd")
const SAVE=preload("res://career/portable_save.gd")
var checks:=0
var failures:=0
func ck(result:bool,label:String):
 checks+=1
 if not result:failures+=1;printerr("FAIL: ",label)
func _initialize():call_deferred("run")
func run():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 var g=stage.career_game
 var life=g.life
 var path="user://rehearsal62-qa-"+str(Time.get_ticks_usec())
 life.save_path=path
 life.autosave=false
 life.s.profile={"created":true,"appearance":stage.state.duplicate(true)}
 life.s.wardrobe={"owned":g.FREE.duplicate(),"wear":stage.panel.lookbook.snapshot()}
 var offers:Array=g.shop_clothes().filter(func(q):return q.id=="rehearsal62")
 ck(offers.size()==1,"single SKU")
 var offer=offers[0]
 ck(offer.price==7500 and not offer.owned and offer.texture!=null and offer.category=="Комплекты","price, actual thumbnail and type")
 ck(g._clothes(true).all(func(q):return q.id!="rehearsal62"),"not in unpaid closet")
 life.s.cash=7499
 var ledger=life.s.ledger.duplicate(true)
 ck(not g.buy_clothes("rehearsal62").ok and life.s.cash==7499 and life.s.ledger==ledger and "rehearsal62" not in life.s.wardrobe.owned,"cannot buy below 7500")
 life.s.cash=7500
 ck(g.buy_clothes("rehearsal62").ok and life.s.cash==0 and life.s.wardrobe.owned.count("rehearsal62")==1,"exactly 7500; permanent ownership")
 ck(life.s.ledger.size()==1+ledger.size(),"one debit")
 ck(not g.buy_clothes("rehearsal62").ok and life.s.cash==0 and life.s.ledger.size()==1+ledger.size(),"duplicate cannot debit")
 var snapshot=life.s.wardrobe.wear.duplicate(true)
 stage.panel.lookbook.apply_item(stage.state,g.items.rehearsal62)
 var start=Time.get_ticks_msec()
 stage.apply()
 print("FIRST_EQUIP_MS=",Time.get_ticks_msec()-start)
 for id in stage.rehearsal62.PARTS:
  ck(stage.parts.has(id) and stage.parts[id].visible and stage.parts[id].skin==stage.parts.body.skin and stage.parts[id].skeleton==stage.parts.body.skeleton,id+" bound to One")
 ck(not stage.parts.shirt.visible and not stage.parts.shorts.visible and not stage.parts.sneakers.visible,"base clothing concealed")
 ck(stage.parts.RehearsalTop.get_blend_shape_count()==13 and stage.parts.RehearsalLeggings.get_blend_shape_count()==13,"all 13 original body morphs")
 ck(stage.visible_footwear()==2 and stage.parts.RehearsalShoes.mesh.get_surface_count()==2,"base sole and two authentic shoe materials")
 ck(g.save_wear() and life.s.wardrobe.wear.rehearsal62,"actual wear saved")
 var fresh=LIFE.new()
 fresh.autosave=false
 fresh.save_path=path
 ck(fresh.load_game() and fresh.s.wardrobe.wear.rehearsal62 and fresh.s.cash==0 and fresh.s.wardrobe.owned.count("rehearsal62")==1,"reload after purchase and equip")
 stage.state.rehearsal62=false
 g.apply_saved_wear()
 ck(stage.state.rehearsal62 and stage.parts.RehearsalTop.visible,"restore equipped overlay")
 stage.set_towel_mode(true)
 ck(not stage.parts.RehearsalTop.visible and stage.visible_footwear()==0,"towel overrides new suit")
 stage.set_towel_mode(false)
 ck(stage.parts.RehearsalTop.visible and stage.visible_footwear()==2,"restore after towel")
 stage.state.rehearsal62=false
 stage.apply()
 ck(stage.panel.lookbook.snapshot()==snapshot and stage.parts.shirt.visible and stage.parts.shorts.visible and stage.parts.sneakers.visible and not stage.parts.RehearsalTop.visible,"unequip restores all underlying state")
 ck(g.save_wear() and "rehearsal62" in life.s.wardrobe.owned and not life.s.wardrobe.wear.rehearsal62,"unequip does not revoke ownership")
 var old_wear=snapshot.duplicate(true);old_wear.erase("rehearsal62")
 life.s.wardrobe.wear=old_wear
 stage.state.rehearsal62=true
 g.apply_saved_wear()
 ck(not stage.state.rehearsal62 and stage.parts.shirt.visible,"pre-62 save opens unchanged")
 stage.panel.lookbook.apply_item(stage.state,g.items.rehearsal62)
 stage.panel.lookbook.apply_item(stage.state,g.items.shirt)
 ck(not stage.state.rehearsal62 and stage.state.vest==g.items.shirt.value,"choosing another garment replaces overlay")
 life.s.wardrobe.owned.erase("rehearsal62")
 stage.state.rehearsal62=true
 ck(not g.save_wear(),"cannot save unpurchased equip")
 life.s.wardrobe.wear["rehearsal62"]=true
 ck(not SAVE.state_is_portable(life.s),"portable import blocks unpaid equipped garment")
 for ext in [".a",".b",".a.writing",".b.writing"]:
  if FileAccess.file_exists(path+ext):DirAccess.remove_absolute(path+ext)
 stage.free()
 print("REHEARSAL62: ",checks-failures,"/",checks)
 quit(1 if failures else 0)
