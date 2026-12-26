extends SceneTree
# Godot 4.5.1 --headless --path project -s res://tests/test_pinkcozy_shop.gd -- --legacy56
# Use a fresh XDG_DATA_HOME. Never run this script on a real player save.
const SAVE = preload("res://career/portable_save.gd")
const LIFE = preload("res://career/life.gd")
var n:=0
var bad:=0
func check(ok:bool,what:String):
 n+=1
 if not ok:bad+=1;printerr("FAIL: ",what)
 else:print("PASS: ",what)
func ticks(c:=2):
 for _i in c:await process_frame
func _initialize():call_deferred("run")
func run():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage);await ticks(2)
 var g=stage.career_game
 if g.is_created():printerr("Use a fresh user-data directory (test will not overwrite a career)");quit(2);return
 var path="user://pinkcozy-qa-"+str(Time.get_ticks_usec())
 g.life.save_path=path
 stage.state.name="Тест магазина"
 g.confirm_creation();g._select_start_mode("career");g._finish_creation()
 await ticks(5)
 check(is_instance_valid(g.phone) and is_instance_valid(g.closet) and g.is_created(),"live career boot, apartment phone and closet")
 var offers:Array=g.shop_clothes().filter(func(q):return q.id=="pinkcozy")
 check(offers.size()==1,"single SKU")
 var q:Dictionary=offers.front()
 check(q.name=="Pink Cozy 🩷" and q.price==5000 and "полупрозрачные" in q.detail and q.category=="Комплекты" and not q.owned,"exact name, category, price, not granted")
 if "--require-thumb" in OS.get_cmdline_user_args():check(q.texture!=null,"real thumbnail")
 check("pinkcozy" not in g.life.s.wardrobe.owned and not stage.state.pinkcozy and not stage.parts.has("PinkCozyHoodie"),"new career doesn't load the garment")
 var wear0:Dictionary=g.life.s.wardrobe.wear.duplicate(true)
 var orig:Dictionary=stage.state.duplicate(true)
 g.life.s.cash=4999
 var log_size:int=g.life.s.ledger.size()
 check(not g.buy_clothes("pinkcozy").ok and g.life.s.cash==4999 and g.life.s.ledger.size()==log_size,"insufficient funds leave wallet and ledger intact")
 g.open_phone("clothes");await ticks()
 var phone=g.phone
 # Confirm this actual UI text resolves the supplementary-plane glyph through our local
 # one-glyph font, including on an OS whose emoji library predates the pink heart.
 var atlas=load("res://data/pinkcozy/pinkheart.ttf") as Font
 var resolved:=false
 var ts:=TextServerManager.get_primary_interface()
 for ln in phone._body.find_children("*","Label",true,false):
  if "Pink Cozy" not in ln.text:continue
  var shaped:=ts.create_shaped_text()
  var font=ln.get_theme_font("font")
  ts.shaped_text_add_string(shaped,"🩷",font.get_rids(),22)
  ts.shaped_text_shape(shaped)
  var glyphs=ts.shaped_text_get_glyphs(shaped)
  if not glyphs.is_empty():resolved=glyphs[0].font_rid in atlas.get_rids() and int(glyphs[0].index)>0
  ts.free_rid(shaped)
  if resolved:break
 check(resolved,"shop name resolves true pink-heart glyph locally (no tofu)")
 phone._start_fitting63("pinkcozy","clothes");await ticks()
 var preview=phone._body.find_child("FittingStage63",true,false)
 var model=preview.doll.find_child("PinkCozyHoodie",true,false) if preview!=null else null
 check(is_instance_valid(model) and model.mesh.get_blend_shape_count()==13,"real shop preview uses the new skinned garment with all 13 body shapes")
 check(is_instance_valid(preview) and preview.subjects>=3,"preview includes One, not a floating icon")
 var prior_cam=preview.cam.transform
 preview.turn(1);check(prior_cam!=preview.cam.transform,"shop preview rotates")
 check(g.life.s.cash==4999 and g.life.s.wardrobe.wear==wear0 and stage.state==orig and not stage.parts.PinkCozyHoodie.visible,"preview restores complete prior appearance without spending")
 phone._go_back();await ticks()
 g.life.s.cash=5000
 phone._confirm_for("clothes","pinkcozy");await ticks()
 var pay:Button
 for b in phone._footer.find_children("*","Button",true,false):
  if b.text.begins_with("Купить"):pay=b;break
 check(is_instance_valid(pay) and not pay.disabled,"normal confirmation offers purchase")
 if is_instance_valid(pay):pay.pressed.emit();pay.pressed.emit();await ticks()
 check(g.life.s.cash==0 and g.life.s.ledger.size()==log_size+1 and g.life.s.wardrobe.owned.count("pinkcozy")==1,"one confirmation debits 5000 only once")
 check(not stage.state.pinkcozy,"buying alone doesn't change the outfit")
 check(not g.buy_clothes("pinkcozy").ok and g.life.s.cash==0,"repeat purchase rejected")
 phone.close_phone()
 g.closet.open_closet()
 g.closet._try_on(q)
 check(stage.parts.PinkCozyHoodie.visible and stage.visible_footwear()==0 and stage.morphs.feet.bare.visible,"closet equip: mesh present; no shoes; barefoot sole profile")
 check(stage.mats.body[0].get_shader_parameter("hosiery_mode")==3 and stage.morphs.feet.material.get_shader_parameter("hosiery_mode")==3,"same sheer nylon finish covers whole legs and toes")
 check(stage.parts.PinkCozyHoodie.skin==stage.parts.body.skin and stage.parts.PinkCozyHoodie.skeleton==stage.parts.body.skeleton,"shares One's live original skeleton")
 g.closet.close_closet(false)
 check(not stage.state.pinkcozy and stage.state==orig,"cancel closet try-on restores old layers")
 g.closet.open_closet();g.closet._try_on(q);g.closet.close_closet(true)
 check(g.life.s.wardrobe.wear.get("pinkcozy",false),"accept persists equipped set")
 var fresh=LIFE.new();fresh.save_path=path;fresh.autosave=false
 check(fresh.load_game() and fresh.s.wardrobe.wear.get("pinkcozy",false) and fresh.s.cash==0 and fresh.s.wardrobe.owned.count("pinkcozy")==1,"disk reload preserves purchase and equip")
 check(SAVE.state_is_portable(fresh.s),"save is portable")
 stage.set_towel_mode(true)
 check(not stage.parts.PinkCozyHoodie.visible and stage.mats.body[0].get_shader_parameter("hosiery_mode")==orig.hosiery,"bathtowel correctly overrides set")
 stage.set_towel_mode(false)
 check(stage.parts.PinkCozyHoodie.visible and stage.visible_footwear()==0,"after towel set is restored")
 g.closet.open_closet();g.closet._try_on(q);g.closet._remove();g.closet.close_closet(true)
 check(not stage.state.pinkcozy and g.life.s.wardrobe.wear==wear0 and g.life.s.wardrobe.owned.count("pinkcozy")==1,"take off recovers complete old look, retaining ownership")
 g.life.s.wardrobe.wear.erase("pinkcozy");stage.state.pinkcozy=true;g.apply_saved_wear()
 check(not stage.state.pinkcozy and not stage.parts.PinkCozyHoodie.visible,"pre-update save with no new key is unaltered")
 g.life.s.wardrobe.owned.erase("pinkcozy");stage.state.pinkcozy=true
 check(not g.save_wear(),"unpaid owned-look mutation cannot commit")
 g.life.s.wardrobe.wear["pinkcozy"]=true
 check(not SAVE.state_is_portable(g.life.s),"portable import rejects unpaid overlay")
 print("PINK_COZY_SHOP: ",n-bad,"/",n)
 stage.queue_free();await ticks(5);quit(1 if bad else 0)
