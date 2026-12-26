extends SceneTree
# Drive the real Input parser (including mouse-from-touch), not test-only callbacks.
const PHONE:=preload("res://career/phone.gd")
const DESK:=preload("res://career/desktop.gd")
const LIFE:=preload("res://career/life.gd")
const CHANNEL:=preload("res://career/channel.gd")
var phone
var desk
var life
var career
var checks:=0
var failures:Array[String]=[]

func _initialize() -> void: call_deferred("_run")

func require_it(ok:bool,what:String) -> bool:
 checks+=1
 if not ok:failures.append(what);printerr("SWIPE57_FAIL: "+what)
 return ok

func frames(n:int=4) -> void:
 for i in n:await process_frame

func native(event:InputEventFromWindow) -> void:
 event.window_id=root.get_window_id()
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func touch(at:Vector2,down:bool,id:int=0,canceled:bool=false) -> void:
 var event:=InputEventScreenTouch.new()
 event.position=at;event.pressed=down;event.index=id;event.canceled=canceled
 native(event)

func drag(from:Vector2,at:Vector2,id:int=0) -> void:
 var event:=InputEventScreenDrag.new()
 event.position=at;event.relative=at-from;event.screen_relative=at-from;event.index=id
 native(event)

func tap(at:Vector2,id:int=0) -> void:
 touch(at,true,id);touch(at,false,id)
 await frames()

func mouse(at:Vector2,key:MouseButton,down:bool) -> void:
 var event:=InputEventMouseButton.new()
 event.position=at;event.global_position=at;event.button_index=key;event.pressed=down
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if key==MOUSE_BUTTON_LEFT and down else 0
 native(event)

func button(top:Control,title:String) -> Button:
 for b in top.find_children("*","Button",true,false):
  if b.text==title and b.is_visible_in_tree() and not b.disabled:return b
 return null

func visible_button(top:Control,scroll:ScrollContainer) -> Button:
 for b in top.find_children("*","Button",true,false):
  if not b.disabled and b.is_visible_in_tree() and scroll.get_global_rect().grow(-8).has_point(b.get_global_rect().get_center()):return b
 return null

func _run() -> void:
 Input.use_accumulated_input=false
 Input.emulate_mouse_from_touch=true
 # When run with X11, this also exercises the engine's touchscreen hint.
 Input.emulate_touch_from_mouse=false
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 life=LIFE.new();life.autosave=false
 life.s.cash=10000
 career=CHANNEL.new(life)
 career.create_channel("Проверка прокрутки")
 phone=PHONE.new();root.add_child(phone);phone.setup(life,career)
 phone.open_app("gear")
 await frames(12)
 var target:=visible_button(phone._body,phone._scroll)
 if not require_it(target!=null,"Phone purchase row on-screen"):quit(1);return
 var p:=target.get_global_rect().get_center()
 var bar:VScrollBar=phone._scroll.get_v_scroll_bar()
 var initial:float=bar.value
 touch(p,true);drag(p,p-Vector2(0,116))
 await frames()
 require_it(bar.value>initial+95 and phone.app=="gear","Raw swipe from purchase button scrolls and does not open offer")
 var before_other:float=bar.value
 touch(p,true,1);drag(p,p-Vector2(0,300),1);touch(p-Vector2(0,300),false,1)
 require_it(is_equal_approx(bar.value,before_other),"Second finger cannot steal a live scroll")
 var up:=p-Vector2(0,116)
 drag(up,p);touch(p,false)
 await frames()
 require_it(phone.app=="gear" and life.s.cash==10000,"Returning to pressed button after a swipe cannot purchase")
 require_it(is_equal_approx(bar.value,initial),"Phone can swipe in both directions")

 touch(p,true);touch(p+Vector2(20,0),true,1);touch(p+Vector2(20,0),false,1);touch(p,false)
 await frames()
 require_it(phone.app=="gear","A second finger disqualifies a stationary pending tap")
 touch(p,true);touch(p,false,0,true)
 await frames()
 require_it(phone.app=="gear","Canceled touch doesn't replay a click")
 touch(p,true);touch(p-Vector2(0,70),false)
 await frames()
 require_it(phone.app=="gear","Far release without a drag packet isn't a tap")
 touch(p,true);drag(p,p+Vector2(69,0));drag(p+Vector2(69,0),p);touch(p,false)
 await frames()
 require_it(phone.app=="gear" and is_equal_approx(bar.value,initial),"Horizontal swipe does not tap or scroll")

 await tap(p)
 require_it(phone.app=="confirm","True Android-style tap opens existing confirmation once")
 phone.open_app("gear")
 await frames(8)
 var point:Vector2=phone._scroll.get_global_rect().get_center()
 touch(point,true);drag(point,point-Vector2(0,2000));touch(point-Vector2(0,2000),false)
 await frames()
 require_it(is_equal_approx(bar.value,maxf(bar.min_value,bar.max_value-bar.page)),"Overscroll clamps at bottom")
 touch(point,true);drag(point,point+Vector2(0,3000));touch(point+Vector2(0,3000),false)
 await frames()
 require_it(is_equal_approx(bar.value,bar.min_value),"Overscroll clamps at top")
 mouse(point,MOUSE_BUTTON_WHEEL_DOWN,true)
 await frames(20)
 require_it(bar.value>bar.min_value,"Physical mouse wheel still scrolls phone")
 phone.close_phone()
 await frames(15)

 desk=DESK.new();root.add_child(desk);desk.setup(life,career);desk.open_page("create")
 await frames(12)
 var topics:=visible_button(desk._main,desk._scroll)
 if not require_it(topics!=null,"PC topic buttons on-screen"):quit(1);return
 var q:=topics.get_global_rect().get_center()
 var desk_bar:VScrollBar=desk._scroll.get_v_scroll_bar()
 touch(q,true);drag(q,q-Vector2(0,110));touch(q-Vector2(0,110),false)
 await frames()
 require_it(desk_bar.value>0 and desk._topic.is_empty(),"PC content scrolls from the actual topic button without selecting it")
 desk._scroll.scroll_vertical=0
 await frames()
 q=topics.get_global_rect().get_center()
 touch(q,true);desk._content(false);touch(q,false)
 await frames()
 require_it(desk._topic.is_empty(),"Rebuilding PC page cancels pending click on a replaced item")

 Input.emulate_mouse_from_touch=false
 var nav:=button(desk,"Мой компьютер")
 if not require_it(nav!=null,"PC navigation button still present"):quit(1);return
 await tap(nav.get_global_rect().get_center(),3)
 require_it(desk._page=="gear","Raw touchscreen without emulated mouse still taps PC navigation")
 var header:Vector2=desk._frame.get_global_rect().position+Vector2(99,25)
 touch(header,true,3);drag(header,header-Vector2(0,100),3);touch(header-Vector2(0,100),false,3)
 await frames()
 require_it(desk._scroll.scroll_vertical>0,"Swipe can begin from the pinned PC header")
 var exit:=button(desk,"Закрыть ПК")
 var at:=exit.get_global_rect().get_center()
 mouse(at,MOUSE_BUTTON_LEFT,true);mouse(at,MOUSE_BUTTON_LEFT,false)
 await frames()
 require_it(not desk.visible,"Physical mouse close remains wired")

 root.size=Vector2i(832,378)
 await frames(8)
 desk.open_page("gear")
 await frames(10)
 var rail:=desk._rail.get_parent() as ScrollContainer
 var ra:=rail.get_v_scroll_bar()
 var main:=desk._scroll.get_v_scroll_bar() as VScrollBar
 var on_rail:Vector2=rail.get_global_rect().get_center()
 require_it(ra.max_value-ra.page>0,"Short layout really has a scrollable PC rail")
 touch(on_rail,true,3);drag(on_rail,on_rail-Vector2(0,93),3);touch(on_rail-Vector2(0,93),false,3)
 await frames()
 require_it(ra.value>0 and is_zero_approx(main.value),"Short PC rail scrolls independently of content")
 desk.queue_free();phone.queue_free()
 await frames()
 print("SWIPE57_RESULT ",checks," checks, failures: ",failures)
 quit(0 if failures.is_empty() else 1)
