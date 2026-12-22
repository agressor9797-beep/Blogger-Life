extends SceneTree
# Original studio.tscn, actual HUD and smartphone, isolated test profile.
# Staged HUD + game glue are required. The Life implementation is not mocked;
# fixture assignments cover absent/malformed legacy values and real UI refresh.
var stage
var game
var failures: Array[String] = []
var output := OS.get_environment("HYGIENE_CAPTURE_OUT")
var capture_label := OS.get_environment("HYGIENE_CAPTURE_LABEL")

func _initialize() -> void:
	call_deferred("_run")

func verify(label: String, result: bool) -> bool:
	print("HYGIENE_HUD ", result, " ", label)
	if not result: failures.append(label)
	return result

func frames(n := 3):
	for _i in range(n): await process_frame

func shot(name: String) -> void:
	if output.is_empty() or DisplayServer.get_name() == "headless": return
	DirAccess.make_dir_recursive_absolute(output)
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	verify("capture "+name,frame != null and frame.save_png(output+"/"+capture_label+"-"+name+".png")==OK)

func tap(target: Control):
	var p := target.get_global_transform_with_canvas() * (target.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = p
	move.global_position = p
	root.push_input(move,true)
	for held in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = p
		click.global_position = p
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = held
		root.push_input(click,true)
		await frames(1)
	await frames(8)

func _run():
	if not verify("real scene opens",change_scene_to_file("res://studio.tscn")==OK): quit(1);return
	await scene_changed
	stage = current_scene
	game = stage.career_game
	game.life.save_path = "user://hygiene-hud-qa-" + str(Time.get_ticks_usec())
	await frames(4)
	game.audio_session.title.play_requested.emit()
	await frames(4)
	game.confirm_creation()
	await frames(2)
	if game.has_method("_select_start_mode"):game._select_start_mode("sandbox")
	game.start_dialog.confirmed.emit()
	await frames(6)
	if not verify("real apartment created",is_instance_valid(game.roam)): quit(1);return
	game.life.autosave = false
	var hud = game.roam.hud
	var skin = hud.hud_skin57
	var hud_bounds := Rect2(Vector2.ZERO,hud.size)
	print("HYGIENE_LAYOUT window=",root.size," effective_hud=",hud.size)
	var rect: Rect2 = skin.hygiene_rect(hud.gutter())
	verify("compact 224×32 below previous need without collision",rect.size==Vector2(224,32) and rect.position.y>=184)
	var controls := [hud.phone_button.get_rect(),hud.game_menu_button.get_rect(),hud.action_button.get_rect(),Rect2(hud.stick_center()-Vector2.ONE*hud.touch_radius,Vector2.ONE*2.0*hud.touch_radius)]
	for control:Rect2 in controls:
		verify("gauge inside VIEW and outside existing hit area",hud_bounds.encloses(rect) and not control.intersects(rect))
	verify("safe-gutter placement encloses simulated cutout",hud_bounds.encloses(skin.hygiene_rect(Vector2(90,28))))
	verify("glyph widths fit gauge rail",skin.bold.get_string_size("Гигиена",HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<=69 and skin.bold.get_string_size("100",HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=32)
	verify("water icon loaded from actual import",skin.icons.has("hygiene"))
	game.life.s.erase("hygiene")
	game._refresh_hud(true)
	verify("legacy state defaults to 90",skin.hygiene==90 and hud.stats.text.contains("Гигиена 90"))
	game.life.s.hygiene = 72.6
	game._refresh_hud(false)
	verify("hygiene-only change reaches HUD and rounds",skin.hygiene==73 and hud.stats.text.contains("Гигиена 73"))
	verify("prior controls stayed same size and place",hud.phone_button.get_rect()==controls[0] and hud.game_menu_button.get_rect()==controls[1])
	await shot("hud")
	await tap(hud.phone_button)
	var phone=game.phone
	if not verify("real smartphone opens from HUD tap",phone.visible and phone.app=="home"): quit(1);return
	var row:=phone.find_child("PhoneHygiene",true,false) as HBoxContainer
	verify("phone renders separate named hygiene row",is_instance_valid(row) and row.is_visible_in_tree())
	if is_instance_valid(row):
		var meter:ProgressBar = phone._vital_bars["hygiene"]
		var number:Label = phone._vital_labels["hygiene"]
		verify("clear phone label and value",row.get_child(1).text=="Гигиена" and number.text=="73" and is_equal_approx(meter.value,73.))
		verify("phone row fits inside scroller width",row.get_global_rect().size.x<=phone._scroll.get_global_rect().size.x and number.get_global_rect().end.x<=phone._scroll.get_global_rect().end.x+.5)
		verify("old satiety/energy controls still present",phone._vital_labels.has("satiety") and phone._vital_labels.has("energy"))
		phone._scroll.ensure_control_visible(row)
	await shot("phone")
	game.life.s.hygiene = 114.0
	game._refresh_hud(true)
	phone._refresh_live()
	verify("gameplay and phone both clamp highs",skin.hygiene==100 and phone._vital_labels["hygiene"].text=="100" and is_equal_approx(phone._vital_bars["hygiene"].value,100.0))
	game.life.s.hygiene = -12.0
	game._refresh_hud(true)
	phone._refresh_live()
	verify("gameplay and phone both clamp lows",skin.hygiene==0 and phone._vital_labels["hygiene"].text=="0" and is_equal_approx(phone._vital_bars["hygiene"].value,0.0))
	print("HYGIENE_HUD_RESULT ",failures)
	game.audio_session.director.shutdown()
	stage.queue_free()
	stage = null
	game = null
	var stop := Time.get_ticks_msec()+570
	while Time.get_ticks_msec()<stop:
		OS.delay_msec(12)
		await process_frame
	quit(0 if failures.is_empty() else 1)
