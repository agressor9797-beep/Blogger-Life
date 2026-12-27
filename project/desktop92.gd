extends Node
## Fullscreen must also work in the paused settings and title menus.
var previous_mode := Window.MODE_WINDOWED
var previous_rect := Rect2i()

static func enabled() -> bool:
 return OS.get_name() in ["Windows","Linux","macOS"]

func _ready():
 if not enabled() or DisplayServer.get_name()=="headless":
  set_process_input(false)
  return
 process_mode=Node.PROCESS_MODE_ALWAYS
 var window:=get_window()
 var usable:=DisplayServer.screen_get_usable_rect(window.current_screen)
 window.min_size=Vector2i(854,480).min(usable.size)
 if window.mode==Window.MODE_WINDOWED and (window.size.x>usable.size.x or window.size.y+44>usable.size.y):
  window.mode=Window.MODE_MAXIMIZED

func _input(event):
 if not (event is InputEventKey and event.pressed and not event.echo):return
 if event.keycode!=KEY_F11 and not (event.keycode==KEY_ENTER and event.alt_pressed):return
 get_viewport().set_input_as_handled()
 var window:=get_window()
 if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
  window.mode=previous_mode
  if previous_mode==Window.MODE_WINDOWED and previous_rect.has_area():
   window.size=previous_rect.size
   window.position=previous_rect.position
 else:
  previous_mode=window.mode
  previous_rect=Rect2i(window.position,window.size)
  window.mode=Window.MODE_FULLSCREEN
