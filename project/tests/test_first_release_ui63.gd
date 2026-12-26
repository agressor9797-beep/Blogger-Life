extends SceneTree
const Game=preload("res://career/game.gd")
var checks:=0
var bad:Array=[]
func ck(value:bool,what:String):
	checks+=1
	if not value:bad.append(what);printerr("FAIL: ",what)
func _initialize():call_deferred("run")
func run():
	var stage=load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	var g=stage.career_game
	g.life.autosave=false
	g.life.save_path="user://ui63-"+str(Time.get_ticks_usec())
	g.confirm_creation()
	await process_frame
	ck(is_instance_valid(g.start_dialog),"actual confirmation")
	var dialog_bounds:=Rect2(Vector2.ZERO,Vector2(g.start_dialog.size))
	ck(dialog_bounds.size.y<=720 and dialog_bounds.encloses(g.start_dialog.get_ok_button().get_global_rect()),"confirmation within landscape area, buttons not pushed below screen")
	ck(g.start_dialog.get_ok_button().disabled and g.start_dialog.find_child("SandboxMode",true,false)!=null,"actual selector both buttons before commit")
	g._finish_creation()
	ck(not g.is_created(),"cannot commit without a mode")
	var pick:Button=g.start_dialog.find_child("CareerMode",true,false)
	pick.pressed.emit()
	ck(g.start_mode63=="career" and not g.start_dialog.get_ok_button().disabled,"career chosen through button")
	g.start_dialog.confirmed.emit()
	await process_frame
	ck(g.is_created() and g.life.s.cash==1200 and g.roam!=null,"real new game apartment")
	g.nearby="desk";g.use_nearby()
	await process_frame
	ck(g.pc.visible and g.pc._page=="home","at real physical desk")
	var box=g.pc.find_child("FirstReleaseGuide",true,false)
	ck(box!=null,"guide on desktop overview")
	var open:Button
	if box:
		for b in box.find_children("*","Button",true,false):
			if b.text=="Открыть видеостудию":open=b
	if open:open.pressed.emit()
	await process_frame
	ck(g.pc._page=="create" and g.pc.find_child("FirstReleaseTitle",true,false).text=="Первый выпуск · 1/6","guide opens actual studio and reflects current stage")
	var skip:Button=g.pc.find_child("FirstReleaseSkip",true,false);skip.pressed.emit()
	await process_frame
	ck(not g.life.s.profile.guide63 and g.pc.find_child("FirstReleaseGuide",true,false)==null,"no guide after dismissal")
	g.pc._navigate("home")
	await process_frame
	g.pc.find_child("FirstReleaseShow",true,false).pressed.emit()
	await process_frame
	ck(g.life.s.profile.guide63,"can opt back in")
	g.pc._navigate("create");g.channel.create_channel("Будни");g.pc._content()
	ck(g.pc.find_child("FirstReleaseTitle",true,false).text=="Первый выпуск · 2/6","real account advances checklist")
	g.channel.start_video("talk","habit");g.pc._content()
	ck(g.pc.find_child("FirstReleaseTitle",true,false).text=="Первый выпуск · 3/6","real idea advances checklist")
	for phase:String in ["prepare","record","edit"]:
		g.channel.start_stage(phase,1);g.life.advance_minutes(int(g.life.activity().end)-int(g.life.s.minute))
	g.channel.publish("Первая история","sun")
	g.pc._content()
	ck(g.pc.find_child("FirstReleaseTitle",true,false).text.contains("Первая история"),"publication feedback reads real title")
	g.life.autosave=true
	var backup:Dictionary=g.life.export_portable_save()
	ck(backup.ok and g.life.inspect_portable_save(backup.text).ok,"portable save after new UI")
	var target=Game.Life.new()
	target.save_path="user://ui63-restored-"+str(Time.get_ticks_usec())
	ck(target.import_portable_save(backup.text).ok and target.load_game(),"portable import and load")
	ck(target.s.profile.economy63=="career" and target.s.profile.debut63 and target.s.cash==g.life.s.cash and target.s.career.publications.size()==1,"mode, fee and real publication retained")
	g.get_parent().free()
	print("FIRST_RELEASE_UI63 ",checks-bad.size(),"/",checks)
	quit(0 if bad.is_empty() else 1)
