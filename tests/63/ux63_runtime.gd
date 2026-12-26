extends SceneTree
# Run with Godot 4.5.1 and a disposable XDG_DATA_HOME. Three fresh invocations:
# -- --draft-write, -- --draft-read, and -- --shop (use --capture-ux=DIR for real rendering).
var failures:=0
var checks:=0
func check(ok:bool,what:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL: ",what)
 else:print("PASS: ",what)
func ticks(n=3):
 for _i in n:await process_frame
func _initialize():call_deferred("test")
func test():
 var stage=load("res://studio.tscn").instantiate();root.add_child(stage);await ticks(4)
 var game=stage.career_game;var editor=stage.panel
 game.audio_session._play()
 var args:=OS.get_cmdline_user_args()
 if "--draft-write" in args:
  var field=editor.pane.find_children("*","LineEdit",true,false)[0]
  field.text="Тест черновика";field.text_changed.emit(field.text)
  editor.choose("hair",2);editor.choose("color",3);editor.choose("waist",74);editor.navigate(3);editor.show_morphs(2)
  editor.save_btn.pressed.emit()
  check(editor.save_btn.text=="Черновик сохранён","save confirmation names an actual draft")
  check(not game.is_created() and not FileAccess.file_exists("user://atelier_life56.a") and not FileAccess.file_exists("user://atelier_life56.b"),"draft does not create a career")
  check(editor.draft63.latest().appearance.waist==74,"durable draft read back")
 elif "--draft-read" in args:
  check(stage.state.name=="Тест черновика" and stage.state.hair==2 and stage.state.color==3 and stage.state.waist==74,"new process restores name, morph, hairstyle and colour")
  check(editor.page==3 and editor.morph_tab[3]==2,"new process restores editor section and subsection")
  check(not game.is_created(),"fresh launch still requires explicit creation")
  var count:=0;var unreachable:=0
  for btn in editor.root.find_children("*","Button",true,false):
   if btn.is_visible_in_tree() and not btn.disabled:
    count+=1
    if btn.focus_mode==Control.FOCUS_NONE:unreachable+=1
  check(count>8 and unreachable==0,"all %s visible editor controls keyboard-focusable" % count)
  game.confirm_creation();game._retire_dialog();await ticks(2)
  check(not editor.draft63.latest().is_empty() and not game.is_created(),"dismiss creation keeps draft")
  var old=editor.draft63.latest()
  editor.choose("waist",75)
  var file=FileAccess.open(editor.draft63.FILES[editor.draft63.serial%2],FileAccess.WRITE);file.store_string("!");file.close()
  check(editor.draft63.latest()==old,"torn latest write recovers prior snapshot")
  editor.choose("waist",74)
  stage.state.name="Принятая One";game.confirm_creation();game._select_start_mode("career");game._finish_creation()
  check(game.is_created() and editor.draft63.latest().is_empty(),"only successful creation clears the draft")
 elif "--existing" in args:
  check(game.is_created() and stage.state.name=="Принятая One","existing career remains authoritative across clean restart")
 else:
  if not game.is_created():
   game.confirm_creation();game._select_start_mode("career");game._finish_creation()
  await ticks(5)
  var phone=game.phone
  root.size=Vector2i(1280,720)
  game.open_phone("clothes");await ticks(10)
  var offers:Array=game.shop_clothes();var bad_thumbs:Array=[];var failed:Array=[]
  for it in offers:
   if not it.texture:bad_thumbs.append(it.id)
  print("CATALOG ",offers.size(),"; missing thumbnails=",bad_thumbs)
  check(bad_thumbs.is_empty(),"every catalog item has an actual thumbnail")
  var original:Dictionary=game.view();var wardrobe:Dictionary=game.life.s.wardrobe.duplicate(true);var cash:int=game.life.s.cash
  var s:ScrollContainer=phone._scroll;s.scroll_vertical=860;await ticks(5)
  var pos_before:=s.scroll_vertical
  phone._confirm_for("clothes","Contour");await ticks(4)
  check(phone.app=="confirm","normal payment confirmation opens")
  phone._go_back();await ticks(5)
  check(pos_before>0 and s.scroll_vertical==pos_before and phone._shop_choice63=="Contour","return preserves selection and scroll (%s -> %s)"%[pos_before,s.scroll_vertical])
  var mesh_counts:=[]
  for row in offers:
   if "--quick-render" in args and str(row.id)!="rehearsal62":continue
   phone._start_fitting63(row.id,"clothes");await ticks(2)
   var model=phone._body.find_child("FittingStage63",true,false)
   if not is_instance_valid(model) or model.subjects<3:failed.append(row.id)
   else:
    mesh_counts.append(model.subjects)
    var before:Transform3D=model.cam.transform;model.reverse()
    if model.cam.transform==before:failed.append(row.id)
    model.reverse()
    for arg in args:
     if arg.begins_with("--capture-ux=") and str(row.id)=="rehearsal62":
      await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
      var path=arg.trim_prefix("--capture-ux=");root.get_texture().get_image().save_png(path+"/shop-preview-front.png")
      model.reverse();await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
      root.get_texture().get_image().save_png(path+"/shop-preview-back.png")
   if stage.state!=original or game.life.s.wardrobe!=wardrobe or game.life.s.cash!=cash:failed.append(row.id)
   phone._go_back();await ticks(4)
  check(failed.is_empty(),"front/back on %d actual 3D outfits, frozen no-spend/no-equip; failures=%s" % [mesh_counts.size(),failed])
  print("PREVIEW visible mesh counts: ",mesh_counts)
  phone._confirm_for("clothes","Contour");phone._start_fitting63("Contour","confirm");phone._go_back();await ticks(4)
  check(phone.app=="confirm" and phone._pending_id=="Contour","confirmation -> fitting -> same payment confirmation")
  if "--quick-render" not in args:
   game.life.s.cash=10000
   phone._show("clothes");phone._confirm_for("clothes","rehearsal62")
   phone._start_fitting63("rehearsal62","confirm");await ticks(3);phone._go_back();await ticks(3)
   var pay:Button
   for b in phone._footer.find_children("*","Button",true,false):
    if b.text.begins_with("Купить"):pay=b;break
   check(is_instance_valid(pay) and not pay.disabled,"single purchase button available for the full set")
   if is_instance_valid(pay):
    pay.pressed.emit();pay.pressed.emit()
    await ticks(5)
    check(int(game.life.s.cash)==2500 and game.life.s.wardrobe.owned.count("rehearsal62")==1 and not stage.state.rehearsal62,"only confirmed purchase deducts 7500 once and does not equip")
  var desk=load("res://career/desktop.gd").new();root.add_child(desk);desk.setup(game.life,game.channel);desk.open_page("home",true)
  check(desk._frame.modulate.a>=.9,"PC legible from first interactive frame")
  desk.close_panel();desk.queue_free()
 print("UX63 ",checks-failures,"/",checks)
 stage.queue_free();await ticks(5);quit(1 if failures else 0)
