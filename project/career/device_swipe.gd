extends Node
## ScrollContainer's native finger drag consumes emulated mouse events; nested
## button/card controls can stop those before the scroller receives them.
## In one modal, own raw screen gestures and turn only a tap into a GUI click.
const TAP_RADIUS:=8.0
const IDLE:=-1
const PENDING:=0
const VERTICAL:=1
const REJECTED:=2

var _modal:Control
var _panel:Control
var _main:ScrollContainer
var _side:ScrollContainer
var _target:ScrollContainer
var _nested:=Callable()
var _finger:=IDLE
var _axis:=PENDING
var _origin:=Vector2.ZERO
var _previous:=Vector2.ZERO
var _generation:=0
var _press_generation:=0
var _double_click:=false

func setup(modal:Control,panel:Control,main:ScrollContainer,side:ScrollContainer=null,nested:=Callable()) -> void:
 _modal=modal
 _panel=panel
 _main=main
 _side=side
 _nested=nested
 _modal.visibility_changed.connect(cancel)

func invalidate_taps() -> void:
 # A live data refresh or page switch may replace the button under a finger.
 # A moving finger can still scroll, but must not tap the replacement.
 _generation+=1

func cancel() -> void:
 invalidate_taps()
 _reset_pointer()

func _reset_pointer() -> void:
 _finger=IDLE
 _axis=PENDING
 _target=null

func _notification(what:int) -> void:
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  cancel()

func _input(e:InputEvent) -> void:
 if not is_instance_valid(_modal) or not _modal.is_visible_in_tree():
  return
 var viewport:=get_viewport()
 # Godot sends the touch-generated mouse event before the original touch.
 # Suppressing those here prevents both accidental button activation and
 # duplicate motion. Physical mouse clicks, wheel and keyboard are unchanged.
 if e is InputEventMouse:
  if e.device==InputEvent.DEVICE_ID_EMULATION:
   viewport.set_input_as_handled()
  return
 if e is InputEventScreenTouch:
  viewport.set_input_as_handled()
  if e.pressed and not e.canceled:
   if _finger!=IDLE:
    if e.index!=_finger:invalidate_taps()
    return
   _finger=e.index
   _origin=e.position
   _previous=e.position
   _double_click=e.double_tap
   _press_generation=_generation
   _target=_pick_scroller(e.position)
  elif e.index==_finger:
   var tap:bool=not e.canceled and _axis==PENDING and _press_generation==_generation and e.position.distance_squared_to(_origin)<TAP_RADIUS*TAP_RADIUS
   if tap:
    _send_tap.call_deferred(_origin,e.position,_double_click,_generation)
   _reset_pointer()
 elif e is InputEventScreenDrag:
  viewport.set_input_as_handled()
  if e.index!=_finger:return
  var displacement:Vector2=e.position-_origin
  if _axis==PENDING:
   if displacement.length_squared()<TAP_RADIUS*TAP_RADIUS:return
   # Lock orientation until release; a horizontal swipe is neither a tap nor
   # a room-camera movement. There is no cross-finger transfer.
   _axis=VERTICAL if absf(displacement.y)>absf(displacement.x) else REJECTED
  if _axis==VERTICAL and is_instance_valid(_target) and _target.is_visible_in_tree():
   var inverse:=_target.get_global_transform_with_canvas().affine_inverse()
   var dy:float=((inverse * _previous)-(inverse * e.position)).y
   var bar:=_target.get_v_scroll_bar()
   bar.value=clampf(bar.value+dy,bar.min_value,maxf(bar.min_value,bar.max_value-bar.page))
  _previous=e.position

func _contains(control:Control,at:Vector2) -> bool:
 return is_instance_valid(control) and control.is_visible_in_tree() and Rect2(Vector2.ZERO,control.size).has_point(control.get_global_transform_with_canvas().affine_inverse()*at)

func _pick_scroller(at:Vector2) -> ScrollContainer:
 if not _contains(_panel,at):return null
 if _contains(_side,at) and _overflow(_side):return _side
 # The nested chat is only interactive within the parent clip. A chat row
 # scrolled behind headers/footers must not take over a drag in that region.
 if _nested.is_valid() and _contains(_main,at):
  var inner:=_nested.call() as ScrollContainer
  if _contains(inner,at) and _overflow(inner):return inner
 # Headers, cards and footer can start a scroll, not just empty content.
 return _main

func _overflow(scroller:ScrollContainer) -> bool:
 var bar:=scroller.get_v_scroll_bar()
 return bar.max_value-bar.page>bar.min_value+.5

func _send_tap(from:Vector2,to:Vector2,double_click:bool,generation:int) -> void:
 if generation!=_generation or not is_instance_valid(_modal) or not _modal.is_visible_in_tree():
  return
 # Native GUI dispatch preserves focus, text editing, actual target hit
 # testing, button states and all existing callbacks. This is not passed
 # through Input (and therefore can't create another screen-touch event).
 var vp:=get_viewport()
 var down:=InputEventMouseButton.new()
 down.position=from;down.global_position=from
 down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
 down.button_mask=MOUSE_BUTTON_MASK_LEFT;down.double_click=double_click
 vp.push_input(down,true)
 var up:=InputEventMouseButton.new()
 up.position=to;up.global_position=to
 up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false;up.button_mask=0
 vp.push_input(up,true)
