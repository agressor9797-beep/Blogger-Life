extends SceneTree
## Godot 4.5.1 actual studio.tscn and viewport regression for phone + PC.
## Use an X11 display (real or virtual Xvfb/Xorg, at least 1600x720). The test
## initializes both engine emulation flags to model Android's touch hint on X11,
## and uses genuine ScreenTouch / ScreenDrag via Input.parse_input_event.
## Example (from checkout root, after Godot editor --import):
##   mkdir -p /tmp/atelier-scroll-qa
##   QA="$(mktemp -d /tmp/atelier-scroll-qa/run.XXXXXX)"
##   mkdir -p "$QA"/{home,data,cache,config}
##   HOME="$QA/home" XDG_DATA_HOME="$QA/data" XDG_CONFIG_HOME="$QA/config" \
##     XDG_CACHE_HOME="$QA/cache" ATELIER_SCROLL_QA=1 xvfb-run -a \
##     -s '-screen 0 1600x900x24' godot --display-driver x11 --audio-driver Dummy \
##     --disable-render-loop --resolution 1280x720 --fixed-fps 60 \
##     --path project --script "$PWD/tests/57/touch_scroll.gd"
## Must report 54 checks, 0 failures; nonzero exit means a failed assertion.
var game
var stage
var hud
var failures:Array[String]=[]
var checks:=0
var geometry:Vector2

class InputProbe extends Node:
 var screen:=0
 var drag:=0
 var emulated:=0
 func _input(e):
  if e is InputEventScreenTouch:screen+=1
  if e is InputEventScreenDrag:drag+=1
  if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:emulated+=1
var input_probe:=InputProbe.new()

func _initialize():
 run.call_deferred()

func check(ok:bool,what:String,data:Variant=""):
 checks+=1
 print("SCROLL_",("PASS" if ok else "FAIL")," ",str(geometry)," ",what," ",data)
 if not ok:failures.append(what+" "+str(geometry))

func frames(n:=4):
 for i in n:await process_frame

func down(idx:int,p:Vector2,value:bool,cancel:=false):
 var e:=InputEventScreenTouch.new()
 e.index=idx;e.position=p;e.pressed=value;e.canceled=cancel
 Input.parse_input_event(e)
 Input.flush_buffered_events()
 await frames(2)

func drag(idx:int,p:Vector2,step:Vector2):
 var e:=InputEventScreenDrag.new()
 e.index=idx;e.position=p;e.relative=step;e.screen_relative=step;e.velocity=step*60.;e.screen_velocity=step*60.
 Input.parse_input_event(e)
 Input.flush_buffered_events()
 await frames(2)

func swipe(src:Vector2,shift:Vector2,idx:=0,cancel:=false):
 await down(idx,src,true)
 var prev:=src
 for i in range(1,9):
  var now:=src+shift*float(i)/8.
  await drag(idx,now,now-prev)
  prev=now
 await down(idx,prev,false,cancel)
 await frames(16)

func wheel(p:Vector2,dir:int):
 var m:=InputEventMouseMotion.new()
 m.position=p;m.global_position=p
 Input.parse_input_event(m)
 for state in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_WHEEL_DOWN if dir>0 else MOUSE_BUTTON_WHEEL_UP
  e.factor=1.0;e.pressed=state;e.position=p;e.global_position=p
  Input.parse_input_event(e)
  Input.flush_buffered_events()
  await frames(2)
 await frames(6)

func tap(target:Button):
 if target==null:return
 var pos:=target.get_global_rect().get_center()
 await down(0,pos,true)
 await down(0,pos,false)
 await frames(12)

func action(base:Node,labels:Array,scroll:ScrollContainer=null)->Button:
 for n in base.find_children("*","Button",true,false):
  var b:=n as Button
  if not b.is_visible_in_tree() or b.disabled:continue
  var ok:bool=b.text.strip_edges() in labels or str(b.name) in labels or b.tooltip_text in labels
  if "price" in labels and b.text.ends_with(" ₽"):ok=true
  if not ok:continue
  if scroll!=null and not scroll.get_global_rect().grow(-3.0).encloses(b.get_global_rect()):continue
  return b
 return null

func short_button_swipe(b:Button):
 # Start near the bottom and end near the top of the SAME actionable native
 # button; small enough to reveal accidental press if drag is not recognized.
 var r:=b.get_global_rect()
 var p:=Vector2(r.get_center().x,r.position.y+r.size.y*.87)
 await swipe(p,Vector2(0,-r.size.y*.67))

func can_scroll(sc:ScrollContainer)->float:
 var bar:=sc.get_v_scroll_bar()
 return bar.max_value-bar.page

func phone_open():
 game.open_phone("gear")
 await frames(20)

func desk_open():
 game.pc.open_page("jobs")
 game._sync_input()
 await frames(18)

func wait_controls():
 for i in 100:
  if not hud.modal_input:return
  await process_frame

func verify_phone():
 await phone_open()
 var phone:Control=game.phone
 var sc:ScrollContainer=phone.get("_scroll")
 check(phone.visible and hud.modal_input and can_scroll(sc)>120.,"phone fixture has an active overflowing scroller",can_scroll(sc))
 var buy:=action(phone,["price"],sc)
 if buy==null:
  check(false,"phone visible price button")
  return
 var before:int=sc.scroll_vertical
 await short_button_swipe(buy)
 check(sc.scroll_vertical>before+8,"phone ScreenDrag scrolls from the same button",sc.scroll_vertical-before)
 check(phone.get("app")=="gear","phone swipe does not open purchase",phone.get("app"))
 await phone_open()
 buy=action(phone,["price"],sc)
 if buy!=null:
  var p:=buy.get_global_rect().get_center()
  await down(0,p,true)
  await down(0,p,false,true)
  await frames(9)
  check(phone.get("app")=="gear","phone canceled finger does not open purchase",phone.get("app"))
 await phone_open()
 buy=action(phone,["price"],sc)
 if buy!=null:
  var p:=buy.get_global_rect().get_center()
  var left:Vector2=hud.stick_center()
  var before_other:int=sc.scroll_vertical
  await down(0,p,true)
  await swipe(left,Vector2(55,-25),3)
  check(hud.stick==Vector2.ZERO and hud.move_id==-1 and sc.scroll_vertical==before_other,"secondary finger cannot steal phone gesture or joystick",{"stick":hud.stick,"scroll":sc.scroll_vertical})
  await down(0,p,false)
  await frames(12)
  check(phone.get("app")=="gear","extra finger cancels the pending purchase tap",phone.get("app"))
 await phone_open()
 buy=action(phone,["price"],sc)
 check(buy!=null,"phone plain-price tap has a visible action")
 await tap(buy)
 check(phone.get("app")=="confirm","phone plain ScreenTouch pair opens purchase",phone.get("app"))
 await phone_open()
 var viewport_box:=sc.get_global_rect()
 var drag_start:=viewport_box.position+Vector2(viewport_box.size.x*.54,viewport_box.size.y*.61)
 await down(0,drag_start,true)
 await drag(0,drag_start-Vector2(0,46),Vector2(0,-46))
 var held_offset:int=sc.scroll_vertical
 var other:Vector2=hud.stick_center()
 await swipe(other,Vector2(49,0),4)
 await drag(0,drag_start-Vector2(0,91),Vector2(0,-45))
 await down(0,drag_start-Vector2(0,91),false)
 check(held_offset>30 and sc.scroll_vertical>held_offset+30 and phone.get("app")=="gear","second finger does not interrupt active phone scrolling",{"first":held_offset,"after":sc.scroll_vertical})
 await phone_open()
 buy=action(phone,["price"],sc)
 if buy!=null:
  var r:=buy.get_global_rect()
  var pos:=r.get_center()
  await swipe(pos,Vector2(30,0))
  check(phone.get("app")=="gear" and sc.scroll_vertical==0,"horizontal swipe does not trigger a tap or move vertical scroll")
 await phone_open()
 buy=action(phone,["price"],sc)
 Input.set_emulate_mouse_from_touch(false)
 await tap(buy)
 Input.set_emulate_mouse_from_touch(true)
 check(phone.get("app")=="confirm","raw touch works with engine mouse emulation disabled",phone.get("app"))
 phone.close_phone()
 await frames(23)
 await wait_controls()

func verify_pc():
 await desk_open()
 var pc:Control=game.pc
 var sc:ScrollContainer=pc.get("_scroll")
 check(pc.visible and hud.modal_input and can_scroll(sc)>120.,"desktop jobs fixture overflows",can_scroll(sc))
 var info:=action(pc,["Условия заказа"],sc)
 if info==null:
  check(false,"desktop visible job action")
  return
 var before:int=sc.scroll_vertical
 await short_button_swipe(info)
 check(sc.scroll_vertical>before+8,"desktop ScreenDrag scrolls from the same job button",sc.scroll_vertical-before)
 check(pc.get("_job_id")=="","desktop button-start swipe does not select a job",pc.get("_job_id"))
 await desk_open()
 sc=pc.get("_scroll")
 var body:=sc.get_global_rect()
 await swipe(body.position+Vector2(body.size.x*.62,body.size.y*.68),Vector2(0,-145))
 check(sc.scroll_vertical>30 and pc.get("_job_id")=="","desktop long content swipe moves list only",sc.scroll_vertical)
 sc.scroll_vertical=0
 await frames(4)
 await wheel(sc.get_global_rect().get_center(),1)
 check(sc.scroll_vertical>0,"desktop mouse wheel retained",sc.scroll_vertical)
 await desk_open()
 sc=pc.get("_scroll")
 var left:Vector2=hud.stick_center()
 await swipe(left,Vector2(42,-30))
 check(hud.stick==Vector2.ZERO and hud.move_id==-1 and sc.scroll_vertical==0,"desktop modal leaves joystick inactive outside content",{"stick":hud.stick,"scroll":sc.scroll_vertical})
 info=action(pc,["Условия заказа"],sc)
 check(info!=null,"desktop plain job tap has a visible action")
 await tap(info)
 check(pc.get("_job_id")!="","desktop ordinary ScreenTouch tap opens job detail",pc.get("_job_id"))
 var tab:=action(pc,["Видеостудия"])
 check(tab!=null,"desktop rail action visible")
 await tap(tab)
 check(pc.get("_page")=="create","desktop tab ScreenTouch remains working",pc.get("_page"))
 var close:=action(pc,["CloseStudio","Закрыть ПК","Закрыть компьютер"])
 check(close!=null,"desktop header close is visible")
 await tap(close)
 check(not pc.visible,"desktop close screen tap dismisses panel")
 if pc.visible:pc.close_panel()
 await wait_controls()

func check_after_modal():
 var left:Vector2=hud.stick_center()
 await down(0,left,true)
 await drag(0,left+Vector2(50,0),Vector2(50,0))
 check(not hud.modal_input and hud.stick.x>0.15,"apartment joystick resumes after closing devices",hud.stick)
 await down(0,left+Vector2(50,0),false)
 check(hud.move_id==-1 and hud.stick==Vector2.ZERO,"apartment joystick clears on lift",hud.stick)

func run():
 if OS.get_environment("ATELIER_SCROLL_QA")!="1" or not ProjectSettings.globalize_path("user://").begins_with("/tmp/atelier-scroll-qa/"):
  print("Refusing to run without isolated XDG")
  quit(2)
  return
 Input.use_accumulated_input=false
 Input.set_emulate_mouse_from_touch(true)
 Input.set_emulate_touch_from_mouse(true)
 check(DisplayServer.is_touchscreen_available(),"native touchscreen availability simulated")
 root.size=Vector2i(1280,720)
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 await frames(7)
 game=stage.get("career_game")
 if not is_instance_valid(game):
  print("No game loaded")
  quit(3)
  return
 game.audio_session.title.play_requested.emit()
 await frames(7)
 game.confirm_creation()
 await frames(3)
 if game.has_method("_select_start_mode"):game._select_start_mode("sandbox")
 game.start_dialog.confirmed.emit()
 await frames(22)
 if not is_instance_valid(game.roam):
  print("No apartment loaded")
  quit(3)
  return
 hud=game.roam.hud
 game.life.real_seconds_per_game_hour=7200.0
 root.add_child(input_probe)
 for dims in [Vector2i(1280,720),Vector2i(1600,720)]:
  root.size=dims
  await frames(18)
  geometry=root.get_visible_rect().size
  check(geometry.distance_to(Vector2(dims))<1.,"real aspect ratio initialized")
  await verify_phone()
  await verify_pc()
  await check_after_modal()
 check(input_probe.screen>20 and input_probe.drag>24 and input_probe.emulated>20,"Input ran actual ScreenTouch and ScreenDrag plus mouse emulation",{"touch":input_probe.screen,"drag":input_probe.drag,"emulated":input_probe.emulated})
 print("SCROLL_RESULT ",checks," checks, ",failures.size()," failures ",failures)
 if is_instance_valid(game.audio_session):game.audio_session.director.shutdown()
 stage.queue_free()
 game=null;stage=null;hud=null
 await frames(12)
 quit(0 if failures.is_empty() else 1)
