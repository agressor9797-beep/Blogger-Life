extends SceneTree
## Run on Godot 4.5.1 with a fresh XDG_DATA_HOME and ATELIER_FULL_UI_QA=1.
## This exercises actual controls in studio.tscn, not screenshots or signal stubs.
const QA_SAVE := "user://full_ui57_qa"
const PLAYER_SAVE := "user://atelier_life56"
var stage
var game
var session
var roam
var hud
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String, detail: Variant = "") -> bool:
	checks += 1
	if not ok:
		failures.append(label)
		print("FULL_UI57_FAIL: ", label, " ", detail)
	return ok

func frames(n: int = 4) -> void:
	for i in n:
		await process_frame

func wait_for_world_input() -> void:
	# Closing the desktop starts a short in-world stand-up transition; gameplay
	# intentionally keeps movement blocked until the character leaves that pose.
	for i in 90:
		if not game.phone.visible and not hud.modal_input:
			return
		await process_frame

func resize_window(target: Vector2i) -> void:
	root.size = target
	await frames(7)
	var actual: Vector2 = root.get_visible_rect().size
	check(actual.distance_to(Vector2(target)) < 1.0, "logical viewport %s" % str(target), actual)

func find_button(base: Node, choices: Array) -> Button:
	if not is_instance_valid(base):
		return null
	for node in base.find_children("*", "Button", true, false):
		var b := node as Button
		if not b.is_visible_in_tree() or b.disabled or b.get_viewport() != root:
			continue
		var title := b.text.strip_edges()
		var tooltip := b.tooltip_text.strip_edges()
		if str(b.name) in choices or title in choices or tooltip in choices:
			return b
		for candidate in choices:
			var prefix := str(candidate)
			if title.begins_with(prefix + " ·") or title.begins_with(prefix + " (") or tooltip.begins_with(prefix + " ·"):
				return b
	return null

func inside(control: Control, label: String) -> void:
	if not check(is_instance_valid(control) and control.is_visible_in_tree(), label + " visible"):
		return
	var rect := control.get_global_rect()
	if not check(root.get_visible_rect().grow(1.0).encloses(rect) and rect.size.x > 40 and rect.size.y > 30, label + " fits viewport", rect):
		var height := root.get_visible_rect().size.y
		for node in control.find_children("*", "Control", true, false):
			var child := node as Control
			if child.get_viewport() == root and child.is_visible_in_tree() and (child.size.y > height or child.get_combined_minimum_size().y > height):
				print("  oversized ", child.get_class(), " ", child.name, " ", child.size, ", minimum ", child.get_combined_minimum_size())

func click_at(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	for down in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.position = position
		button.global_position = position
		button.pressed = down
		root.push_input(button, true)
		await frames(1)
	await frames()

func press(base: Node, choices: Array, label: String) -> bool:
	var b := find_button(base, choices)
	if not check(b != null, "button reachable: " + label, choices):
		return false
	var ancestor := b.get_parent()
	while ancestor != null and ancestor != base:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(b)
		ancestor = ancestor.get_parent()
	await frames(3)
	if not is_instance_valid(b):
		b = find_button(base, choices)
		if not check(b != null, "button survived refresh: " + label):
			return false
	var hit := b.get_global_rect().get_center()
	var reach := root.get_visible_rect().has_point(hit)
	ancestor = b.get_parent()
	while ancestor != null and ancestor != base:
		if ancestor is ScrollContainer:
			reach = reach and ancestor.get_global_rect().has_point(hit)
		ancestor = ancestor.get_parent()
	if not check(reach, "button has visible click point: " + label, hit):
		return false
	await click_at(hit)
	return true

func step_to(id: String, label: String) -> bool:
	# Fixture placement isolates UI/actual reachability from the existing gait tests.
	roam.body.position = roam.career_actions.SITES[id][0]
	roam.body.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	if not check(game.nearby == id, "apartment context at " + id, game.nearby):
		return false
	return await press(hud, [label, "DeskAction"], label)

func creator() -> bool:
	if not check(session.title.visible and paused and not game.is_created(), "clean install starts on title"):
		return false
	inside(session.title.get("_art"), "title panel 1280×720")
	if not await press(session.title, ["Настройки"], "title settings"):
		return false
	check(session.menu.visible and paused, "settings overlay keeps title paused")
	if not await press(session.menu, ["Закрыть", "Назад"], "close title settings"):
		return false
	if not check(session.title.visible and not session.menu.visible and paused, "title returns without starting a profile"):
		return false
	if not await press(session.title, ["Начать игру"], "start from title"):
		return false
	if not check(not paused and session.context == "editor" and stage.panel.root.visible, "first launch opens creator"):
		return false
	for i in 5:
		var page: String = ["Общее", "Лицо", "Волосы", "Тело", "Стиль"][i]
		if not await press(stage.panel.root, [page], "creator / " + page):
			return false
		check(int(stage.panel.page) == i, "creator page changed to " + page, stage.panel.page)
		inside(stage.panel.save_btn, "creator primary action / " + page)
	if not await press(stage.panel.root, ["Начать игру"], "request locked creator transition"):
		return false
	if not check(is_instance_valid(game.start_dialog) and game.start_dialog.visible, "creation confirmation is visible"):
		return false
	# The native Window has its own viewport; use its actual buttons here.
	game.start_dialog.get_cancel_button().pressed.emit()
	await frames()
	check(not game.is_created() and stage.roam == null and stage.panel.root.visible, "cancel remains in creator")
	if not await press(stage.panel.root, ["Начать игру"], "reopen confirmation"):
		return false
	if not check(is_instance_valid(game.start_dialog), "confirmation can reopen"):
		return false
	game.start_dialog.get_ok_button().pressed.emit()
	await frames(12)
	roam = stage.roam
	if not check(game.is_created() and is_instance_valid(roam) and not stage.panel.root.visible and session.context == "world", "confirm enters actual apartment"):
		return false
	hud = roam.hud
	return true

func phone() -> bool:
	if not await press(hud, ["CareerPhone", "Смартфон"], "open phone from HUD"):
		return false
	await frames(15)
	if not check(game.phone.visible and game.phone.app == "home" and hud.modal_input, "phone owns input over apartment"):
		return false
	inside(game.phone.get("_panel"), "phone panel 1280×720")
	await resize_window(Vector2i(1600, 720))
	inside(game.phone.get("_panel"), "phone panel 1600×720")
	for pair in [["food", "Доставка еды"], ["gear", "Электроника"], ["clothes", "Одежда"], ["bank", "Банк"], ["stats", "Мой канал"], ["notifications", "Уведомления"]]:
		if not await press(game.phone, [pair[1]], "phone / " + str(pair[0])):
			return false
		if not check(game.phone.app == pair[0] and hud.modal_input, "phone app changed: " + str(pair[0]), game.phone.app):
			return false
		if pair[0] == "food":
			if not await press(game.phone, ["Добавить одну порцию"], "phone add food"):
				return false
			if not await press(game.phone, ["Корзина"], "phone open populated cart"):
				return false
			check(game.phone.app == "cart" and not game.phone.cart.is_empty(), "cart updates without payment")
			if not await press(game.phone, ["Назад"], "cart returns to food"):
				return false
			check(game.phone.app == "food", "food context restored from cart")
		if not await press(game.phone, ["Назад"], "phone back from " + str(pair[0])):
			return false
		if not check(game.phone.app == "home", "back restores phone home from " + str(pair[0])):
			return false
	if not await press(game.phone, ["Закрыть смартфон", "Закрыть"], "close phone"):
		return false
	await create_timer(.24).timeout
	return check(not game.phone.visible and not hud.modal_input, "phone dismissal returns movement controls")

func home_and_pc() -> bool:
	if not await step_to("closet", "Гардероб"):
		return false
	if not check(game.closet.visible and hud.modal_input, "closet is a real modal"):
		return false
	inside(game.closet.get("panel"), "closet panel 1600×720")
	if not await press(game.closet, ["Отмена"], "cancel closet"):
		# Preserve the failed UI assertion but leave the modal to test later screens.
		game.closet.close_closet(false)
		await frames()
	for i in 45:
		if game.last_pose!="closet_exit":break
		await physics_frame
	check(not game.closet.visible and not hud.modal_input, "closet cancellation returns gameplay")

	if not await step_to("bed", "Кровать"):
		return false
	check(game.overlay.visible and game.current_panel == "bed" and hud.modal_input, "bed sheet opens with correct context")
	check(find_button(game.overlay, ["2 ч · Спать"]) != null, "bed sheet exposes sleep option")
	if not await press(game.overlay, ["Назад", "Закрыть"], "close bed sheet"):
		return false
	check(not game.overlay.visible and not hud.modal_input, "bed close releases gameplay")

	if not await step_to("fridge", "Холодильник"):
		return false
	check(game.overlay.visible and game.current_panel == "fridge" and hud.modal_input, "fridge sheet opens with correct context")
	if not await press(game.overlay, ["Открыть доставку"], "fridge opens shared delivery app"):
		return false
	check(game.phone.visible and game.phone.app == "food" and not game.overlay.visible, "single overlay after fridge→delivery")
	if not await press(game.phone, ["Закрыть смартфон", "Закрыть"], "close delivery from fridge"):
		return false
	await create_timer(.24).timeout

	if not await step_to("desk", "Компьютер"):
		return false
	if not check(game.pc.visible and roam.cam.current and hud.modal_input, "PC opens without leaving the 3D room"):
		return false
	inside(game.pc.get("_frame"), "PC panel 1600×720")
	for pair in [["create", "Видеостудия"], ["jobs", "Биржа монтажа"], ["stats", "Аналитика"], ["gear", "Мой компьютер"], ["home", "Обзор"]]:
		if not await press(game.pc, [pair[1]], "PC / " + str(pair[0])):
			return false
		check(game.pc.get("_page") == pair[0] and game.pc.visible, "PC switched page: " + str(pair[0]), game.pc.get("_page"))
	if not await press(game.pc, ["Доставка еды"], "PC opens delivery without overlap"):
		return false
	check(not game.pc.visible and game.phone.visible and game.phone.app == "food", "single overlay after PC→delivery")
	if not await press(game.phone, ["Закрыть смартфон", "Закрыть"], "close delivery from PC"):
		return false
	await wait_for_world_input()
	return check(not game.phone.visible and not hud.modal_input, "PC-to-phone round trip releases gameplay",
		[game.phone.visible, hud.modal_input, roam.career_actions.posing(), game.last_pose])

func settings() -> bool:
	await resize_window(Vector2i(1280, 720))
	if not await press(hud, ["GameMenu", "Меню игры"], "gameplay pause button"):
		return false
	if not check(paused and session.menu.visible and not game.can_process(), "pause stops the actual career"):
		return false
	inside(session.menu.get("_panel"), "pause card 1280×720")
	if not await press(session.menu, ["Настройки"], "pause settings"):
		return false
	if not await press(session.menu, ["Звук"], "open volume controls"):
		return false
	var n := 0
	for v in session.menu.find_children("*", "HSlider", true, false):
		if v.is_visible_in_tree():
			n += 1
	check(n == 5, "five visible independent volume sliders", n)
	var volume: HSlider = session.menu.find_child("music", true, false) as HSlider
	if not check(is_instance_valid(volume), "music slider retains its public identity"):
		return false
	var old := float(session.director.get_level("music"))
	var track := volume.get_global_rect()
	await click_at(Vector2(track.position.x + track.size.x * .27, track.get_center().y))
	check(absf(float(session.director.get_level("music")) - old) > .05, "pointer changes actual audio bus")
	if not await press(session.menu, ["Назад"], "back from volume controls"):
		return false
	if not await press(session.menu, ["Графика"], "open graphics"):
		return false
	if not check(stage.graphics.is_menu_open() and paused and not session.menu.visible, "graphics replaces pause card without resuming"):
		return false
	inside(stage.graphics.panel.get("card"), "graphics card 1280×720")
	var old_fps: int = int(stage.graphics.values.fps)
	if not await press(stage.graphics.panel, ["GraphicsOption_fps", "30 к/с", "60 к/с"], "graphics FPS toggle"):
		return false
	check(int(stage.graphics.values.fps) != old_fps, "FPS control still changes underlying graphics settings")
	if not await press(stage.graphics.panel, ["GraphicsDone", "Готово"], "close graphics"):
		return false
	check(paused and session.menu.visible and not stage.graphics.is_menu_open(), "graphics returns to paused settings")
	if not await press(session.menu, ["Управление"], "open controls"):
		return false
	if not check(hud.controls_open() and paused and not session.menu.visible, "controls replace pause card without resuming"):
		return false
	inside(hud.controls_panel.get("card"), "controls card 1280×720")
	var was_floating: bool = hud.profile.floating
	if not await press(hud.controls_panel, ["TouchMode", "Под пальцем", "Фиксированный"], "toggle joystick mode"):
		return false
	check(hud.profile.floating != was_floating, "joystick mode affects active touch profile")
	if not await press(hud.controls_panel, ["TouchReset", "Сбросить"], "reset controls"):
		return false
	check(not hud.profile.floating, "controls reset restores fixed stick")
	if not await press(hud.controls_panel, ["TouchDone", "Готово"], "close controls"):
		return false
	check(paused and session.menu.visible and not hud.controls_open(), "controls return to paused settings")
	if not await press(session.menu, ["Назад"], "settings to pause home"):
		return false
	if not paused:
		return check(not session.menu.visible and not hud.modal_input, "return route resumes cleanly")
	if not await press(session.menu, ["Продолжить"], "resume from pause home"):
		return false
	return check(not paused and not session.menu.visible and not hud.modal_input and hud.is_visible_in_tree(),
		"pause and both settings panels release apartment input")

func slots(base: String) -> Dictionary:
	var out: Dictionary = {}
	for suffix in [".a", ".b", ".a.writing", ".b.writing"]:
		var f: String = base + suffix
		if FileAccess.file_exists(f):
			out[suffix] = FileAccess.get_file_as_bytes(f)
	return out

func run() -> void:
	if OS.get_environment("ATELIER_FULL_UI_QA") != "1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Set ATELIER_FULL_UI_QA=1 and a fresh XDG_DATA_HOME.")
		quit(2)
		return
	if not slots(PLAYER_SAVE).is_empty() or not slots(QA_SAVE).is_empty() or FileAccess.file_exists("user://one-look.json"):
		printerr("Full UI test refuses to load existing player data.")
		quit(2)
		return
	await resize_window(Vector2i(1280, 720))
	stage = load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await frames(7)
	game = stage.career_game
	if not check(is_instance_valid(game) and is_instance_valid(game.audio_session), "real career and audio UI start"):
		await finish()
		return
	session = game.audio_session
	game.life.save_path = QA_SAVE
	game.life.autosave = false
	game.life.real_seconds_per_game_hour = 1.0e8
	if (await creator()):
		var save_before := slots(QA_SAVE)
		if (await phone()) and (await home_and_pc()):
			await settings()
		check(not save_before.is_empty() and slots(QA_SAVE) == save_before, "navigation, cart preview and preferences leave career save unchanged")
		check(slots(PLAYER_SAVE).is_empty(), "normal save filename remains untouched")
	await finish()

func finish() -> void:
	print("FULL_UI57_RESULT ", checks, " checks, failures: ", failures)
	if is_instance_valid(session) and is_instance_valid(session.director):
		session.director.shutdown()
		for i in 4:
			OS.delay_msec(12)
			await process_frame
	paused = false
	quit(0 if failures.is_empty() else 1)
