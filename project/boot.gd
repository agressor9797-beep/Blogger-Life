extends ColorRect

const PATH = "res://studio.tscn"
var label := Label.new()
var bar := ProgressBar.new()
var started := 0

func _ready():
 set_process(false)
 color = Color("#101b2c")
 var box := VBoxContainer.new()
 add_child(box)
 box.set_anchors_preset(Control.PRESET_CENTER)
 box.offset_left = -300
 box.offset_right = 300
 box.offset_top = -85
 box.offset_bottom = 85
 box.add_theme_constant_override("separation", 20)
 var title := Label.new()
 title.text = "Blogger Life Atelier"
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_size_override("font_size", 42)
 title.modulate = Color("#88f6dc")
 box.add_child(title)
 box.add_child(bar)
 box.add_child(label)
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 label.add_theme_font_size_override("font_size", 23)
 label.text = "Загружаем студию…"
 await get_tree().process_frame
 await get_tree().process_frame
 var err := ResourceLoader.load_threaded_request(PATH, "PackedScene")
 if err != OK:
  failed("Запрос", err)
  return
 started = Time.get_ticks_msec()
 set_process(true)

func failed(step: String, code: int):
 set_process(false)
 label.text = "Ошибка загрузки · %s (%d)" % [step, code]
 push_error(label.text)
 var button := Button.new()
 button.text = "Повторить"
 label.get_parent().add_child(button)
 button.pressed.connect(func(): get_tree().reload_current_scene())

func _process(_delta):
 var progress := []
 var status := ResourceLoader.load_threaded_get_status(PATH, progress)
 if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
  if progress.size(): bar.value = minf(95, progress[0]*95)
  if Time.get_ticks_msec()-started > 30000:
   label.text = "Загрузка студии · %d с" % int((Time.get_ticks_msec()-started)/1000)
  return
 set_process(false)
 if status != ResourceLoader.THREAD_LOAD_LOADED:
  failed("Ресурсы", status)
  return
 var scene := ResourceLoader.load_threaded_get(PATH) as PackedScene
 if not scene or not scene.can_instantiate():
  failed("Студия", ERR_CANT_CREATE)
  return
 bar.value = 100
 label.text = "Подготавливаем персонажа…"
 await get_tree().process_frame
 await get_tree().process_frame
 var err := get_tree().change_scene_to_packed(scene)
 if err != OK: failed("Запуск", err)
