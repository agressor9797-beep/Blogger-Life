extends SceneTree
## Integration probe for the gameplay HUD only. Use a fresh XDG_DATA_HOME and
## set ATELIER_HUD_QA=1. Never run this script against a player's save data.
const SAVE_FIXTURE := "user://hud57_qa_profile"
const PLAYER_SAVE := "user://atelier_life56"

var game
var roam
var hud
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("HUD57_FAIL: ", label, " ", detail)

func frames(n: int = 4) -> void:
	for i in n:
		await process_frame

func slots(base: String) -> Dictionary:
	var found: Dictionary = {}
	for suffix in [".a", ".b", ".a.writing", ".b.writing"]:
		var path: String = base + suffix
		if FileAccess.file_exists(path):
			found[suffix] = FileAccess.get_file_as_bytes(path)
	return found

func touch(p: Vector2, down: bool, canceled: bool = false, finger: int = 7) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = p
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)

func tap(p: Vector2) -> void:
	touch(p, true)
	await frames(1)
	touch(p, false)
	await frames()

func click(p: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = p
	motion.global_position = p
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.global_position = p
		event.pressed = down
		root.push_input(event, true)
		await frames(1)
	await frames()

func test_layout(target: Vector2i) -> void:
	root.size = target
	await frames(5)
	var view: Rect2 = root.get_visible_rect()
	var size_name := "%dx%d" % [target.x, target.y]
	check(absf(view.size.x - float(target.x)) < 1.0 and absf(view.size.y - float(target.y)) < 1.0,
		"actual logical viewport " + size_name, view.size)
	var hitboxes: Dictionary = {}
	for pair in [[hud.game_menu_button, "menu"], [hud.phone_button, "phone"], [hud.action_button, "desk"]]:
		var button: Button = pair[0]
		var role: String = pair[1]
		var rect := button.get_global_rect()
		check(button.is_visible_in_tree() and view.grow(0.5).encloses(rect) and rect.size.x >= 44.0 and rect.size.y >= 44.0,
			"visible bounded tap target " + role + " at " + size_name, rect)
		check(hud.available_button(rect.get_center()) == role, "touch targets visual button " + role + " at " + size_name)
		hitboxes[role] = rect
	var touch_radius: float = hud.touch_radius
	var stick_rect := Rect2(hud.stick_center() - Vector2.ONE * touch_radius, Vector2.ONE * touch_radius * 2.0)
	check(view.grow(0.5).encloses(stick_rect), "joystick remains inside the viewport " + size_name, stick_rect)
	var roles: Array = hitboxes.keys()
	for i in roles.size():
		check(not stick_rect.intersects(hitboxes[roles[i]]), "joystick does not cover " + str(roles[i]) + " at " + size_name)
		for j in range(i + 1, roles.size()):
			var first: Rect2 = hitboxes[roles[i]]
			check(not first.intersects(hitboxes[roles[j]]), "buttons do not overlap " + str([roles[i], roles[j]]) + " at " + size_name)
	var blockers: Array[String] = []
	for item in hud.find_children("*", "Control", true, false):
		var control := item as Control
		# Godot embeds a button's native tooltip as a separate PopupPanel Window.
		# Its internal Panel belongs to that Window's viewport, not to the HUD.
		if control.get_viewport() != hud.get_viewport():
			continue
		if control.is_visible_in_tree() and not control is BaseButton and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			blockers.append("%s (%s %s rect=%s filter=%d)" % [
				str(control.get_path()), control.get_class(), str(control.get_script()),
				str(control.get_global_rect()), control.mouse_filter])
	check(hud.mouse_filter == Control.MOUSE_FILTER_IGNORE and blockers.is_empty(),
		"passive HUD art does not capture mouse " + size_name, blockers)

func run() -> void:
	if OS.get_environment("ATELIER_HUD_QA") != "1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Set ATELIER_HUD_QA=1 and a fresh XDG_DATA_HOME before running.")
		quit(2)
		return
	if not slots(PLAYER_SAVE).is_empty() or not slots(SAVE_FIXTURE).is_empty() or FileAccess.file_exists("user://one-look.json"):
		printerr("HUD fixture requires an empty save directory.")
		quit(2)
		return
	root.size = Vector2i(1280, 720)
	var stage = load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await frames(6)
	game = stage.career_game
	if not is_instance_valid(game) or not is_instance_valid(game.audio_session):
		check(false, "real №57 game and audio session boot")
		await finish()
		return
	game.life.save_path = SAVE_FIXTURE
	game.life.autosave = false
	game.life.real_seconds_per_game_hour = 1.0e8
	game.audio_session.title.play_requested.emit()
	await frames()
	game.confirm_creation()
	if not is_instance_valid(game.start_dialog):
		check(false, "standard profile creation prompt")
		await finish()
		return
	game.start_dialog.get_ok_button().pressed.emit()
	await frames(10)
	roam = game.roam
	if not is_instance_valid(roam) or not is_instance_valid(roam.hud):
		check(false, "normal profile creation opens real apartment HUD")
		await finish()
		return
	hud = roam.hud
	var skin = hud.get("hud_skin57")
	if skin == null:
		check(false, "modern gameplay HUD skin is active")
		await finish()
		return
	var saved_before := slots(SAVE_FIXTURE)
	check(saved_before.has(".a") or saved_before.has(".b"), "normal creation writes one eligible QA profile")

	game.life.s.cash = 12345
	game.life.s.satiety = 67.0
	game.life.s.energy = 42.0
	game.life.s.career["subscribers"] = 91
	game.life.s.minute = 1439
	await frames()
	check(skin.cash == 12345 and skin.satiety == 67 and skin.energy == 42 and skin.subscribers == 91,
		"new HUD reads structured current career values")
	check(skin.clock_text == "23:59" and skin.day_index == 1, "current clock before midnight",
		[str(skin.clock_text), str(skin.day_index)])
	check(hud.stats.text.contains("12345") and hud.hint.text.contains("23:59"), "legacy HUD text compatibility")
	game.life.s.minute = 1440
	await frames()
	check(skin.clock_text == "00:00" and skin.day_index == 2 and skin.cash == 12345 and skin.satiety == 67
		and skin.energy == 42 and skin.subscribers == 91 and hud.hint.text.contains("День 2"),
		"midnight advances clock and day while all counters stay unchanged",
		[str(skin.clock_text), str(skin.day_index), hud.hint.text])

	roam.body.position = roam.career_actions.SITES["closet"][0]
	roam.body.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	check(game.nearby == "closet" and hud.action_caption == "Гардероб", "real proximity exposes closet action", game.nearby)
	await test_layout(Vector2i(1280, 720))
	await test_layout(Vector2i(1600, 720))

	var phone_center: Vector2 = hud.phone_button.get_global_rect().get_center()
	touch(phone_center, true)
	await frames(1)
	touch(phone_center, false, true)
	await frames()
	check(not game.phone.visible and hud.buttons_held.is_empty(), "canceled touch does not open phone or retain ownership")
	await click(phone_center)
	check(game.phone.is_visible_in_tree() and game.phone.app == "home" and hud.modal_input,
		"native mouse click opens the actual career phone")
	game.phone.close_phone()
	await frames()
	check(not game.phone.visible and not hud.modal_input, "phone dismissal returns HUD input")

	await tap(hud.game_menu_button.get_global_rect().get_center())
	check(paused and game.audio_session.menu.visible, "native-style HUD touch opens the real pause menu")
	var pause_minute: int = game.life.s.minute
	await frames(8)
	check(game.life.s.minute == pause_minute and not game.can_process(), "pause suspends career processing")
	game.audio_session.resume()
	await frames()
	check(not paused and not game.audio_session.menu.visible, "resume returns to the game")

	await tap(hud.action_button.get_global_rect().get_center())
	check(game.closet.is_visible_in_tree() and hud.modal_input, "native-style context tap opens the real closet")
	game.closet.close_closet(false)
	await frames()
	check(not game.closet.visible and not hud.modal_input, "cancel closet leaves gameplay input usable")
	check(slots(PLAYER_SAVE).is_empty() and not FileAccess.file_exists("user://one-look.json"),
		"original save names remain untouched")
	check(slots(SAVE_FIXTURE) == saved_before, "passive HUD and opening or canceling overlays preserve saved bytes")
	await finish()

func finish() -> void:
	print("HUD57_RESULT ", checks, " checks, failures: ", failures)
	if is_instance_valid(game) and is_instance_valid(game.audio_session) and is_instance_valid(game.audio_session.director):
		game.audio_session.director.shutdown()
		for i in 4:
			OS.delay_msec(12)
			await process_frame
	paused = false
	quit(0 if failures.is_empty() else 1)
