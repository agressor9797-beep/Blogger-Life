extends SceneTree
# Godot 4.5.1 --headless --path project -s res://tests/test_kittydreams_shop80.gd -- --legacy56
# Use a clean XDG_DATA_HOME. Refuse to overwrite any real career. No Android/network dependency.
const SAVE=preload("res://career/portable_save.gd")
const LIFE=preload("res://career/life.gd")
const ID="kittydreams"
const PIECES=["KittySweatshirt","KittyPants","KittySlippers"]
var n:=0
var bad:=0
func ck(ok:bool,what:String):
 n+=1
 if not ok:bad+=1;printerr("FAIL: ",what)
 else:print("PASS: ",what)
func ticks(c:=2):
 for _i in c:await process_frame
func _initialize():run.call_deferred()
func shown(stage,id)->bool:return stage.parts.has(id) and stage.parts[id].visible
func clip_ok(st,yes:bool)->bool:
 for key in PIECES:
  if shown(st,key)!=yes:return false
 return true
func run():
 var stage=load("res://studio.tscn").instantiate();root.add_child(stage);await ticks(2)
 var g=stage.career_game
 if g.is_created():printerr("Refusing to overwrite an existing career.");quit(2);return
 var path="user://kitty-qa80-"+str(Time.get_ticks_usec());g.life.save_path=path
 # A stale creator snapshot is never proof of ownership.
 stage.state.kittydreams=true
 stage.state.name="Тест ателье";g.confirm_creation();g._select_start_mode("career");g._finish_creation()
 await ticks(5)
 ck(is_instance_valid(g.phone) and is_instance_valid(g.closet) and g.is_created(),"live career boot, apartment phone and closet")
 var offers:Array=g.shop_clothes().filter(func(q):return q.id==ID)
 ck(offers.size()==1,"single indivisible store SKU");if offers.size()!=1:quit(1);return
 var q:Dictionary=offers.front()
 ck(q.name=="Kitty Dreams" and q.price==4700 and q.category=="Комплекты" and not q.owned and "тапочки" in q.detail,"brand/category, Russian description, price exact")
 ck(q.texture!=null and q.texture.get_width()==280 and q.texture.get_height()==420,"real approved Godot V4 thumbnail at 280x420")
 ck(ID not in g.life.s.wardrobe.owned and not stage.state.get(ID,true) and not stage.parts.has(PIECES[0]),"unpaid garment not preloaded/granted at creation")
 ck(g._clothes(true).all(func(z):return z.id!=ID),"not in unpaid closet")
 var before_wear:Dictionary=g.life.s.wardrobe.wear.duplicate(true);var before_stage:Dictionary=stage.state.duplicate(true)
 g.life.s.cash=4699;var ledger0:int=g.life.s.ledger.size()
 ck(not g.buy_clothes(ID).ok and g.life.s.cash==4699 and g.life.s.ledger.size()==ledger0 and ID not in g.life.s.wardrobe.owned,"4699 cannot buy")
 g.open_phone("clothes");await ticks();var phone=g.phone
 phone._start_fitting63(ID,"clothes");await ticks()
 var v=phone._body.find_child("FittingStage63",true,false);ck(is_instance_valid(v),"native fitting opens")
 if not is_instance_valid(v):quit(1);return
 for i in PIECES.size():
  var m:MeshInstance3D=v.doll.find_child(PIECES[i],true,false)
  ck(m!=null and m.mesh.get_surface_count()>=1 and (m.mesh.get_blend_shape_count()==13 if i<2 else true),"live 3D fitting "+PIECES[i])
 var initial=v.cam.transform;v.turn(1);ck(v.cam.transform!=initial,"preview rotates")
 ck(stage.state==before_stage and g.life.s.wardrobe.wear==before_wear and g.life.s.cash==4699 and clip_ok(stage,false),"unpaid fitting rolls back skin/state, no cash changes")
 phone._go_back();await ticks();g.life.s.cash=4700
 phone._confirm_for("clothes",ID);await ticks()
 var pay:Button
 for b in phone._footer.find_children("*","Button",true,false):
  if b.text.begins_with("Купить"):pay=b;break
 ck(is_instance_valid(pay) and not pay.disabled,"normal purchase-confirmation enabled at exactly 4700")
 if is_instance_valid(pay):pay.pressed.emit();pay.pressed.emit();await ticks()
 ck(g.life.s.cash==0 and g.life.s.ledger.size()==ledger0+1 and g.life.s.wardrobe.owned.count(ID)==1,"one confirmation charges exactly 4700 once")
 ck(not stage.state.kittydreams and not g.buy_clothes(ID).ok and g.life.s.cash==0,"purchase alone does not equip; no duplicate debit")
 phone.close_phone()
 g.closet.open_closet();g.closet._try_on(q)
 ck(clip_ok(stage,true) and stage.visible_footwear()==5 and stage.morphs.feet.bare.visible,"three real pieces / dedicated slipper sole / bare foot underneath")
 ck(stage.mats.body[0].get_shader_parameter("hosiery_mode")==0 and stage.morphs.feet.material.get_shader_parameter("hosiery_mode")==0,"old tights not visible through pajamas")
 for key in PIECES:ck(stage.parts[key].skin==stage.parts.body.skin and stage.parts[key].skeleton==stage.parts.body.skeleton,key+" shares live original One skeleton")
 g.closet.close_closet(false);ck(stage.state==before_stage and clip_ok(stage,false),"closet cancel restores entire prior outfit")
 g.closet.open_closet();g.closet._try_on(q);g.closet.close_closet(true)
 ck(g.life.s.wardrobe.wear.get(ID,false) and g.life.s.wardrobe.owned.count(ID)==1,"saving the closet persists outfit")
 var cold=LIFE.new();cold.save_path=path;cold.autosave=false
 ck(cold.load_game() and cold.s.wardrobe.wear.get(ID,false) and cold.s.cash==0 and cold.s.wardrobe.owned.count(ID)==1,"disk cold reload preserves balance and single ownership")
 ck(SAVE.state_is_portable(cold.s),"legitimate save remains portable")
 stage.set_towel_mode(true);ck(clip_ok(stage,false) and stage.visible_footwear()==0,"towel replaces outfit and sole")
 stage.set_towel_mode(false);ck(clip_ok(stage,true) and stage.visible_footwear()==5,"after shower all three parts and sole return")
 g.closet.open_closet();g.closet._try_on(q);g.closet._remove();g.closet.close_closet(true)
 ck(stage.state==before_stage and g.life.s.wardrobe.wear==before_wear and g.life.s.wardrobe.owned.count(ID)==1,"taking it off restores starter layers; license retained")
 g.life.s.wardrobe.wear.erase(ID);stage.state.kittydreams=true;g.apply_saved_wear()
 ck(not stage.state.kittydreams and clip_ok(stage,false),"#79 wear without new key resets Kitty, leaves old appearance")
 # Simulate the purchased old sets. Keep their outfit beneath Kitty; choosing a different one deliberately replaces Kitty.
 g.life.s.wardrobe.owned.append("pinkcozy");g.life.s.wardrobe.owned.append("rehearsal62")
 var lb=stage.panel.lookbook
 for id in ["rehearsal62","pinkcozy"]:
  stage.state=before_stage.duplicate(true);stage.panel.state=stage.state;lb.apply_item(stage.state,g.items[id]);stage.apply()
  var previous:Dictionary=stage.state.duplicate(true);g.closet.open_closet();g.closet._try_on(q)
  ck(stage.state.get(id,false) and clip_ok(stage,true) and not shown(stage,"PinkCozyHoodie") and not shown(stage,"RehearsalTop") and not lb.equipped(stage.state,g.items[id]),"only visible set is Kitty over owned "+id)
  g.closet._remove();g.closet.close_closet(true)
  ck(stage.state==previous and lb.equipped(stage.state,g.items[id]),"removing Kitty recovers previous paid "+id)
  lb.apply_item(stage.state,g.items[ID]);stage.apply();lb.apply_item(stage.state,g.items[id]);stage.apply()
  ck(not stage.state.kittydreams and clip_ok(stage,false),"choosing "+id+" replaces Kitty")
 g.life.s.wardrobe.owned.erase(ID);stage.state.kittydreams=true
 ck(not g.save_wear(),"unpaid equip cannot commit")
 g.life.s.wardrobe.wear[ID]=true
 ck(not SAVE.state_is_portable(g.life.s),"portable import rejects unowned outfit")
 g.life.s.wardrobe.wear[ID]="true";ck(not SAVE.state_is_portable(g.life.s),"portable import rejects wrong bool type")
 print("KITTY_DREAMS_SHOP80 ",n-bad,"/",n)
 stage.queue_free();await ticks(5);quit(1 if bad else 0)
