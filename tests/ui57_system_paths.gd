extends SceneTree

var stage: Node
var ui: Node
var game: Node
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, test: String) -> bool:
	checks += 1
	print(("PASS " if ok else "FAIL ") + test)
	if not ok:
		quit(1)
	return ok

func wait_ui() -> void:
	for i in 4:
		await process_frame

func press_text(root_node: Node, caption: String) -> bool:
	for n in root_node.find_children("*", "Button", true, false):
		if n.text == caption and n.is_visible_in_tree() and not n.disabled:
			n.pressed.emit()
			return true
	return false

func run() -> void:
	if OS.get_environment("ATELIER_UI_QA") != "1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Set ATELIER_UI_QA=1 with a fresh XDG_DATA_HOME.")
		quit(2)
		return
	for path in ["one-look.json", "atelier_life56.a", "atelier_life56.b", "audio57.cfg"]:
		if FileAccess.file_exists("user://" + path):
			printerr("System UI QA requires a disposable, empty save directory.")
			quit(2)
			return
	root.size = Vector2i(1280,720)
	stage = load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await wait_ui()
	game = stage.get("career_game")
	if not require(is_instance_valid(game), "career stage loaded"): return
	ui = game.get("audio_session")
	var title: Control = ui.get("title")
	var menu: Control = ui.get("menu")
	if not require(title.visible and paused, "title appears with paused simulation"): return
	if not require(press_text(title,"Настройки"), "title settings caption remains actionable"): return
	await wait_ui()
	if not require(menu.visible and menu.get("_page") == "settings", "title settings modal opens"): return
	if not require(press_text(menu,"Звук"), "settings routes to sound"): return
	await wait_ui()
	var sliders := menu.find_children("*","HSlider",true,false)
	if not require(sliders.size()==5, "five original audio channels"): return
	var music: HSlider = sliders[1]
	music.value = 25.0
	if not require(is_equal_approx(ui.get("director").get_level("music"), .25), "sound change updates director"): return
	menu.back()
	await wait_ui()
	if not require(press_text(menu,"Графика"), "settings routes to graphics"): return
	await wait_ui()
	var graphics: Node = stage.get("graphics")
	var gfx_panel := graphics.get("panel") as Control
	if not require(is_instance_valid(gfx_panel) and gfx_panel.visible and paused,"graphics modal is interactive while paused"): return
	if not require(press_text(gfx_panel,"Готово"),"graphics done button stays actionable"): return
	await wait_ui()
	if not require(menu.visible and menu.get("_page")=="settings","graphics returns to settings"): return
	menu.back()
	await wait_ui()
	if not require(title.visible and not menu.visible and paused,"closing title settings restores title"): return
	if not require(press_text(title,"Начать игру"),"title starts from an unmodified new profile"): return
	await wait_ui()
	var editor: Node = stage.get("panel")
	if not require(editor.get("root").visible and not title.visible and not paused,"create character screen opens"): return
	if not require(press_text(editor.get("root"),"Далее · Лицо") and int(editor.get("page"))==1,"creation preserves next-tab navigation"): return
	editor.call("navigate",0)
	await wait_ui()
	game.call("confirm_creation")
	await wait_ui()
	var confirm_dialog: Node = game.get("start_dialog")
	if not require(is_instance_valid(confirm_dialog),"creation still opens native confirmation"):return
	confirm_dialog.get_ok_button().pressed.emit()
	await wait_ui()
	var roam: Node = game.get("roam")
	if not require(is_instance_valid(roam),"profile reaches apartment"): return
	ui.call("open_menu")
	await wait_ui()
	if not require(paused and menu.visible and press_text(menu,"Настройки"),"pause still opens settings"):return
	await wait_ui()
	if not require(press_text(menu,"Управление"),"apartment settings routes to touch controls"):return
	await wait_ui()
	var hud: Node = roam.get("hud")
	var touch_controls := hud.get("controls_panel") as Control
	if not require(is_instance_valid(touch_controls) and touch_controls.visible,"native touch controls present"):return
	touch_controls.get("mode").pressed.emit()
	if not require(touch_controls.get("mode").text == "Под пальцем","stick setting remains live"):return
	touch_controls.get("done_button").pressed.emit()
	await wait_ui()
	if not require(menu.visible and menu.get("_page")=="settings","controls returns to settings"):return
	menu.back()
	await wait_ui()
	if not require(press_text(menu,"Продолжить"),"main pause screen resumes via its original button"):return
	await wait_ui()
	if not require(not paused and not menu.visible,"game resumes and modal is gone"):return
	print("SYSTEM_UI: ", checks, " checks passed")
	stage.queue_free()
	await wait_ui()
	quit()
