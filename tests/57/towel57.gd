extends SceneTree
# Towel presentation and closet integration in the actual game scene.
const PROFILE := "user://atelier_life56"
var stage
var game
var life
var checks := 0
var bad: Array[String] = []
var image_dir := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, test: String) -> void:
	checks+=1
	if not ok:
		bad.append(test)
		printerr("FAIL: ",test)

func frames(n := 4) -> void:
	for i in n:
		await process_frame

func shot(name: String) -> void:
	if image_dir.is_empty() or DisplayServer.get_name()=="headless":
		return
	await frames(2)
	RenderingServer.force_draw()
	var image:=root.get_texture().get_image()
	check(image!=null and image.save_png(image_dir.path_join(name+".png"))==OK,"captured "+name)

func fitted_view(name: String, lateral: float=0.) -> void:
	if image_dir.is_empty() or DisplayServer.get_name()=="headless":
		return
	var photo := Camera3D.new()
	game.roam.add_child(photo)
	var center: Vector3=stage.pivot.global_position
	var rotation: float=stage.pivot.rotation.y
	photo.environment=game.roam.cam.environment
	photo.global_position=center+Vector3(lateral,1.30,1.55).rotated(Vector3.UP,rotation)
	photo.look_at(center+Vector3.UP*1.03)
	photo.fov=39.
	photo.make_current()
	await shot(name)
	game.roam.cam.make_current()
	photo.queue_free()

func physical_click(btn: Button) -> void:
	var mouse_at := btn.get_global_rect().get_center()
	var movement := InputEventMouseMotion.new()
	movement.position=mouse_at;movement.global_position=mouse_at
	root.push_input(movement,true)
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT;click.pressed=pressed
		click.position=mouse_at;click.global_position=mouse_at
		root.push_input(click,true)
		await frames(1)
	await frames()

func boot(existing: bool) -> void:
	stage=load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await frames()
	game=stage.career_game
	life=game.life
	life.real_seconds_per_game_hour=1.0e8
	game.audio_session.title.play_requested.emit()
	await frames()
	if not existing:
		game.confirm_creation()
		await frames()
		game.start_dialog.get_ok_button().pressed.emit()
	await frames(10)

func cover() -> MeshInstance3D:
	return stage.find_child("BathTowel",true,false) as MeshInstance3D

func dress_screen() -> void:
	for i in 45:
		if game.last_pose!="closet_exit":break
		await physics_frame
	game.update_nearby("closet")
	game.use_nearby()
	await frames()

func run() -> void:
	if OS.get_environment("ATELIER_TOWEL_QA")!="1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Use ATELIER_TOWEL_QA=1 and a fresh XDG_DATA_HOME.")
		quit(2)
		return
	for p in [PROFILE+".a",PROFILE+".b","user://one-look.json"]:
		if FileAccess.file_exists(p):
			printerr("Towel test requires a disposable empty profile.")
			quit(2)
			return
	image_dir=OS.get_environment("ATELIER_TOWEL_CAPTURE")
	root.size=Vector2i(1280,720)
	await boot(false)
	if not is_instance_valid(game.roam):
		check(false,"Real first startup reaches the apartment"); quit(1);return
	var original: Dictionary=life.s.wardrobe.wear.duplicate(true)
	var foot:int=int(stage.state.foot)
	check(not is_instance_valid(cover()),"old profile uses no towel mesh until needed")
	if life.has_method("begin_shower"):
		var shower_started: Variant=life.call("begin_shower")
		check(bool(shower_started),"shower starts in real Life")
		life.advance_minutes(60)
		await frames()
		check(bool(life.s.get("towel_mode",false)),"actual shower completion enters towel mode")
	else:
		# Standalone wardrobe patch can test the finished-shower input bit.
		life.s["towel_mode"]=true
		check(life.save_game(),"model post-shower state is saved")
	await frames()
	if not is_instance_valid(cover()):
		check(false,"completed shower outfits the avatar");quit(1);return
	var wrapped:=cover()
	check(stage.towel_visible and wrapped.visible and wrapped.skin==stage.parts.body.skin,"live towel uses the avatar's own skin rig")
	check(wrapped.mesh.get_surface_count()==1 and wrapped.mesh.surface_get_array_len(0)==720,"single low-poly cloth surface")
	check(stage.visible_footwear()==0 and stage.state.foot==foot,"bare feet without losing the saved shoes")
	check(not stage.parts.shirt.visible and not stage.parts.shorts.visible and not stage.parts.sneakers.visible,"cover is applied, not layered over everyday clothes")
	check(original==life.s.wardrobe.wear,"stored clothing was not changed by shower")
	var reset_mocap=stage.rig.get_bone_global_pose(stage.rig.find_bone("Thigh.L"))
	await shot("towel-idle")
	await fitted_view("towel-fit-front")
	var extreme_keys := ["height","legLength","torso","weight","muscle","waist","hip","shoulder","chest","thighs"]
	var remembered: Dictionary = {}
	for key in extreme_keys:
		if stage.state.has(key): remembered[key]=stage.state[key];stage.state[key]=100
	stage.apply()
	await fitted_view("towel-fit-max",.65)
	for key in remembered:stage.state[key]=0
	stage.apply()
	await fitted_view("towel-fit-min",-.58)
	stage.state.merge(remembered,true)
	stage.apply()
	var pos: Vector3=game.roam.body.position
	game.roam.hud.stick=Vector2(-1,0)
	for i in 12:
		await physics_frame
	await shot("towel-moving")
	await fitted_view("towel-fit-moving",-.72)
	game.roam.hud.stick=Vector2.ZERO
	check(game.roam.body.position.distance_to(pos)>.03 and wrapped.visible,"towel stays on while using ordinary movement")
	check(stage.rig.get_bone_global_pose(stage.rig.find_bone("Thigh.L"))!=reset_mocap,"avatar rig has actually animated")
	game.open_phone("home")
	await frames()
	game.phone.close_phone()
	await frames()
	check(bool(life.s.towel_mode) and wrapped.visible,"phone cannot remove the towel")
	check(life.save_game(),"normal save accepts towel mode")
	stage.queue_free()
	await frames(10)
	await boot(true)
	check(is_instance_valid(game.roam) and is_instance_valid(cover()) and cover().visible and life.s.towel_mode,"normal reload returns to apartment in towel")
	check(life.s.wardrobe.wear==original,"saved outfit still identical after reload")
	await dress_screen()
	check(game.closet.visible and game.closet.restore_button.visible and game.closet.accept_button.disabled,"real closet offers explicit restore, no accidental save")
	var fit:Dictionary={}
	for q in game._clothes(true):
		if q.id=="Noir":fit=q;break
	check(not fit.is_empty(),"known owned fit is available")
	if not fit.is_empty():
		game.closet._try_on(fit)
		check(life.s.towel_mode and not cover().visible and not game.closet.accept_button.disabled,"real fitting previews an owned item but preserves the save flag")
	game.go_back()
	await frames()
	check(life.s.towel_mode and cover().visible and life.s.wardrobe.wear==original,"cancel returns towel and original still stored")
	await dress_screen()
	life.save_path="user://nonexistent-dir/towel-test"
	await physical_click(game.closet.restore_button)
	check(game.closet.visible and life.s.towel_mode and cover().visible and life.s.wardrobe.wear==original,"save failure rolls back towel and wearer atomically")
	life.save_path=PROFILE
	await physical_click(game.closet.restore_button)
	check(not game.closet.visible and not life.s.towel_mode and not cover().visible and life.s.wardrobe.wear==original,"native prior-outfit button restores clothing and saves")
	check(stage.visible_footwear()==foot and stage.parts.shirt.visible,"previous footwear and top appear normally")
	await shot("towel-restored")
	# The other valid exit dresses in one selected owned outfit, not only restore.
	life.s["towel_mode"]=true
	game.apply_towel_mode()
	await dress_screen()
	if not fit.is_empty():
		game.closet._try_on(fit)
		await physical_click(game.closet.accept_button)
		check(not life.s.towel_mode and int(life.s.wardrobe.wear.vest)==int(fit.value) and not cover().visible,"native selected outfit button saves a different owned top")
	print("TOWEL57_RESULT ",checks," checks, failures: ",bad)
	stage.queue_free()
	await frames()
	quit(1 if not bad.is_empty() else 0)
