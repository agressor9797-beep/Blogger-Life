extends SceneTree
## Disposable actual-apartment scene. Run on a Compatibility renderer for
## real pixel checks; a headless run still verifies shared-world ownership,
## camera lifecycle, launch routes and avatar-motion tracking.
var stage
var game
var failures:PackedStringArray=[]
var count:=0

func _initialize()->void:_run.call_deferred()

func _frames(n:int)->void:
	for _i in n:await process_frame

func _check(ok:bool,label:String)->bool:
	count+=1
	if not ok:
		failures.append(label)
		printerr("STREAM_WEBCAM_FAIL ",label)
	return ok

func _finish()->void:
	if is_instance_valid(game) and is_instance_valid(game.audio_session):game.audio_session.director.shutdown()
	# The audio mixer retires ordinary apartment loops asynchronously.
	await _frames(8)
	OS.delay_msec(100)
	await _frames(8)
	if is_instance_valid(stage):stage.queue_free()
	stage=null
	game=null
	await _frames(8)
	print("STREAM_WEBCAM_WORLD57_RESULT ",count," checks failures=",failures)
	quit(0 if failures.is_empty() else 1)

func _run()->void:
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
		printerr("STREAM_WEBCAM_WORLD57 requires a clean disposable XDG_DATA_HOME.")
		quit(2)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	stage=load("res://studio.tscn").instantiate()
	root.add_child(stage);await _frames(8)
	game=stage.career_game
	game.audio_session.title.play_requested.emit();await _frames(7)
	game.confirm_creation();await _frames(5)
	if game.has_method("_select_start_mode"):game._select_start_mode("sandbox")
	game.start_dialog.confirmed.emit();await _frames(20)
	if not _check(is_instance_valid(game.roam),"real apartment opened"):
		await _finish();return
	game.life.real_seconds_per_game_hour=1.0e8
	game.open_phone("iskra")
	await _frames(20)
	_check(game.phone.app=="home" and not is_instance_valid(game.phone.find_child("SocialPhone_iskra",true,false)) and not is_instance_valid(game.phone.find_child("SocialPhone_lenta",true,false)),"only two social launcher icons and no hidden direct route")
	_check(is_instance_valid(game.phone.find_child("SocialPhone_kadr",true,false)) and is_instance_valid(game.phone.find_child("SocialPhone_efir",true,false)),"Kadr and Efir both remain")
	game.open_phone("efir")
	await _frames(8)
	_check(not is_instance_valid(game.stream_webcam),"offline studio allocates no 3D stream renderer")
	if not _check(bool(game.social_action("efir","start","setup").get("ok",false)),"start through the actual shared Game gateway"):
		await _finish();return
	game.phone.open_app("efir")
	await _frames(32)
	var cam=game.stream_webcam
	if not _check(is_instance_valid(cam),"active virtual webcam instantiates only now"):
		await _finish();return
	var view:=game.phone.find_child("SocialEfirWebcamFeed",true,false) as TextureRect
	_check(is_instance_valid(view) and view.texture==cam.texture(),"real phone displays the game ViewportTexture")
	_check(cam.viewport.size==Vector2i(384,216) and cam.viewport.world_3d==game.roam.get_world_3d(),"low-resolution view shares the apartment World3D")
	_check(root.get_camera_3d()==game.roam.cam,"main room camera is still current in its own viewport")
	_check(cam.active and cam.rendered_frames>3 and cam.rendered_frames<19,"secondary camera rendered at a limited rate")
	var rig:=stage.rig as Skeleton3D
	var head:=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
	var point:Vector2=cam.camera.unproject_position(head)
	_check(Rect2(54,22,276,150).has_point(point) and not cam.camera.is_position_behind(head),"real head projects inside safe webcam framing")
	if DisplayServer.get_name()!="headless":
		RenderingServer.force_draw()
		var img:Image=cam.texture().get_image()
		var varying:=false
		if not img.is_empty():
			var first:=img.get_pixel(10,10)
			for p in [Vector2i(192,75),Vector2i(203,109),Vector2i(238,172),Vector2i(182,140)]:
				if not img.get_pixelv(p).is_equal_approx(first):varying=true
		_check(img.get_size()==Vector2i(384,216) and varying,"GPU rendered actual scene, not empty texels")
	var current:Vector3=cam.camera.global_position
	game.phone.close_phone();await _frames(22)
	var paused_frames:int=cam.rendered_frames
	await _frames(8)
	_check(not cam.active and paused_frames==cam.rendered_frames,"closed phone does not render a second view")
	_check(not game.social_snapshot("efir").active.is_empty(),"closing studio does not kill the live chat")
	game.roam.body.position+=Vector3(.32,0,-.36)
	await _frames(14)
	game.open_phone("efir");await _frames(28)
	_check(cam.active and cam.camera.global_position.distance_to(current)>.10,"reopened camera follows the actual moved actor")
	_check(bool(game.social_action("efir","webcam",false).get("ok",false)),"camera off accepted through Game")
	await _frames(80)
	paused_frames=cam.rendered_frames
	await _frames(8)
	_check(not cam.active and paused_frames==cam.rendered_frames and not game.social_snapshot("efir").has("webcam_texture"),"camera off stops rendering and withholds texture")
	_check(bool(game.social_action("efir","webcam",true).get("ok",false)),"camera can be restored in the same broadcast")
	await _frames(82)
	_check(cam.active and cam.rendered_frames>paused_frames,"camera reactivates without replacing the active session")
	game.life.advance_minutes(5)
	_check(int(game.social_snapshot("efir").active.viewer_messages)>0,"passive chat progresses while the real studio is open")
	_check(bool(game.social_action("efir","end").get("ok",false)),"end broadcast through real Game")
	await _frames(76)
	_check(not cam.active and game.social_snapshot("efir").active.is_empty(),"end stops preview and empties active session")
	await _finish()
