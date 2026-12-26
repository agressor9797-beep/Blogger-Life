extends SceneTree
# PNGs directly from the game viewport. Use a disposable XDG_DATA_HOME and
# set BLA63_CAPTURE to an explicitly chosen existing output directory.
var out:String
func _initialize():call_deferred("run")
func shot(id:String):
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im==null or im.is_empty() or im.save_jpg(out+"/"+id+".jpg",.9)!=OK:push_error("Capture failed: "+id)
func run():
	out=OS.get_environment("BLA63_CAPTURE")
	if out.is_empty() or not DirAccess.dir_exists_absolute(out):quit(1);return
	var stage=load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	var g=stage.career_game
	g.life.save_path="user://capture63-"+str(Time.get_ticks_usec());g.life.autosave=false
	g.confirm_creation()
	await shot("01-start-career-or-sandbox")
	g.start_dialog.find_child("CareerMode",true,false).pressed.emit()
	g.start_dialog.confirmed.emit()
	await process_frame
	g.nearby="desk";g.use_nearby()
	g.pc._navigate("create")
	await create_timer(2.).timeout
	await shot("02-first-release-studio")
	g.channel.create_channel("Будни One")
	g.channel.start_video("vlog","morning")
	for step:String in ["prepare","record","edit"]:
		g.channel.start_stage(step,1);g.life.advance_minutes(int(g.life.activity().end)-int(g.life.s.minute))
	g.channel.publish("Знакомство в Ателье","mint")
	g.life.advance_minutes(130);g.pc._content()
	await shot("03-first-release-feedback")
	stage.free()
	quit()
