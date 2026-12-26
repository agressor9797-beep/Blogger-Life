extends SceneTree
## Actual model + desktop integration. Run with a fresh XDG_DATA_HOME.
const Life = preload("res://career/life.gd")
const Channel = preload("res://career/channel.gd")
const MID := "0:rush-morning"
const MODEL_SAVE := "user://rush57_model"
const UI_SAVE := "user://rush57_ui"
var checks := 0
var failed: Array[String] = []
var game

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String, data: Variant = "") -> bool:
	checks += 1
	if not ok:
		failed.append(label)
		print("JOBS57_FAIL ",label," ",data)
	return ok

func fixture(path: String) -> Array:
	var life=Life.new()
	life.save_path=path
	life.autosave=false
	life.s.profile={"created":true}
	life.s.energy=100.
	life.s.satiety=100.
	var channel=Channel.new(life)
	life.minute_hook=channel.on_time_advanced
	return [life,channel]

func offer(channel,id: String) -> Dictionary:
	for job in channel.jobs():
		if job.id==id:return job
	return {}

func model() -> void:
	var f:=fixture(MODEL_SAVE)
	var life=f[0]
	var channel=f[1]
	life.s.minute=479
	var waiting:Dictionary=offer(channel,MID)
	ck(waiting.status=="upcoming" and not channel.start_job(MID).ok,"offer cannot be taken before opening")
	ck(int(life.s.cash)==Life.START_CASH and life.s.career.job_claims.is_empty(),"inspecting or skipping does not touch cash or claims")
	life.s.minute=480
	var quoted:Dictionary=offer(channel,MID)
	ck(quoted.available and quoted.deadline==720 and quoted.pay>channel.jobs()[0].pay,"rush opens with a premium alongside ordinary work")
	ck(quoted.minutes>channel.jobs()[0].minutes and quoted.energy_cost==ceili(float(quoted.minutes)*5.70/60.0),"rush spending is longer and quote reflects existing energy rate")
	var ordinary:Array=[]
	for j in channel.jobs():
		if not j.get("rush",false):ordinary.append(j.id)
	ck(ordinary==["0:clip","0:interview","0:story","0:lecture","0:campaign"],"all original work preserved")
	life.s.minute=720-int(quoted.minutes)+1
	var before:Dictionary=life.s.duplicate(true)
	ck(offer(channel,MID).status=="late" and not channel.start_job(MID).ok and life.s==before,"one minute too late cannot start; rejection is side-effect-free")
	life.s.minute=720-int(quoted.minutes)
	ck(channel.start_job(MID).ok,"acceptance can finish exactly at deadline")
	var work:Dictionary=life.s.career.work
	ck(work.end==720 and work.deadline==720 and work.pay==quoted.pay,"stored work locks exact validated finish, deadline and premium")
	ck(life.save_game(),"in-flight rush job saves via original save format")
	var saved:Dictionary=life.s.duplicate(true)
	life.minute_hook=Callable()
	var reloaded=Life.new()
	reloaded.autosave=false
	reloaded.save_path=MODEL_SAVE
	if not ck(reloaded.load_game() and reloaded.s==saved,"rush snapshot reloads without a save migration"):return
	var resumed=Channel.new(reloaded)
	reloaded.minute_hook=resumed.on_time_advanced
	var cash:int=reloaded.s.cash
	reloaded.advance_minutes(int(quoted.minutes)-1)
	ck(int(reloaded.s.cash)==cash and not reloaded.s.career.work.is_empty(),"no pay before simulated completion")
	reloaded.advance_minutes(1)
	ck(int(reloaded.s.cash)==cash+int(quoted.pay) and reloaded.s.career.work.is_empty(),"premium paid once at deadline")
	ck(is_equal_approx(float(reloaded.s.energy),100.-float(quoted.minutes)*5.70/60.),"actual energy charge follows quote")
	resumed.tick()
	ck(int(reloaded.s.cash)==cash+int(quoted.pay) and not resumed.start_job(MID).ok,"no replay payout");
	var skipped:=fixture("user://rush57_skipped")
	var skip_life=skipped[0]
	var skip_channel=skipped[1]
	var starts:Array=[skip_life.s.cash,skip_life.s.career.skills.duplicate(true),skip_life.s.career.draft.duplicate(true),skip_life.s.notices.size()]
	skip_life.advance_minutes(241)
	var ending:Array=[skip_life.s.cash,skip_life.s.career.skills,skip_life.s.career.draft,skip_life.s.notices.size()]
	ck(offer(skip_channel,MID).status=="expired" and starts==ending and skip_life.s.career.job_claims.is_empty(),"ignoring until expiration starts nothing, not even a penalty notice")
	reloaded.minute_hook=Callable()
	skip_life.minute_hook=Callable()

func frames(n: int=4) -> void:
	for i in n:await process_frame

func find_button(from:Node,title:String)->Button:
	for node in from.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and (node.text==title or str(node.name)==title):return node
	return null

func press(from:Node,title:String)->bool:
	var btn:=find_button(from,title)
	if not ck(is_instance_valid(btn) and not btn.disabled,"clickable real control: "+title):return false
	var q:=btn.get_parent()
	while q!=null and q!=from:
		if q is ScrollContainer:q.ensure_control_visible(btn)
		q=q.get_parent()
	await frames(3)
	var p:Vector2=btn.get_global_rect().get_center()
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT;event.position=p;event.global_position=p;event.pressed=down
		root.push_input(event,true)
		await frames(2)
	await frames(4)
	return true

func copy_visible(host:Node)->String:
	var out:=""
	for label in host.find_children("*","Label",true,false):
		if label.is_visible_in_tree():out+="\n"+label.text
	return out

func ui()->void:
	root.size=Vector2i(1280,720)
	var stage=load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await frames(7)
	game=stage.career_game
	game.life.save_path=UI_SAVE
	game.life.autosave=false
	game.life.real_seconds_per_game_hour=1.0e8
	game.audio_session.title.play_requested.emit()
	await frames()
	game.confirm_creation()
	game.start_dialog.get_ok_button().pressed.emit()
	await frames(12)
	var roam=game.roam
	if not ck(is_instance_valid(roam),"normal entry reaches live apartment"):return
	game.life.s.minute=575
	roam.body.position=roam.career_actions.SITES["desk"][0]
	for i in 12:await physics_frame
	if not await press(roam.hud,"DeskAction"):return
	if not await press(game.pc,"Биржа монтажа"):return
	ck(find_button(game.pc,"Условия заказа")!=null,"ordinary jobs remain visible on actual desktop")
	if not await press(game.pc,"Условия срочного заказа"):return
	var words:=copy_visible(game.pc)
	ck(words.contains("365") and words.contains("игр. мин.") and words.contains("Расход энергии") and words.contains("Сдать до 12:00") and words.contains("Свой ролик подождёт"),
		"review reveals premium, duration, energy, deadlines and channel opportunity",words)
	game.life.s.minute=703
	await frames(50)
	var accept:=find_button(game.pc,"Начать заказ")
	ck(accept!=null and accept.disabled and copy_visible(game.pc).contains("До срока уже не успеть"),"open review refreshes when its deadline no longer fits")
	if not await press(game.pc,"Назад"):return
	ck(game.life.s.career.work.is_empty() and game.life.s.career.job_claims.is_empty() and int(game.life.s.cash)==Life.START_CASH,
		"backing out of review makes no commitment")
	game.life.s.minute=575
	await frames(50)
	if not await press(game.pc,"Условия срочного заказа"):return
	if not await press(game.pc,"Начать заказ"):return
	ck(game.life.s.career.work.get("job_id","")==MID and copy_visible(game.pc).contains("Сдать до 12:00"),
		"confirmed real UI starts rush and active order keeps the deadline")

func run()->void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Use a fresh XDG_DATA_HOME.");quit(2);return
	for save in ["user://atelier_life56",MODEL_SAVE,UI_SAVE]:
		if FileAccess.file_exists(save+".a") or FileAccess.file_exists(save+".b"):
			printerr("This test requires empty career saves.");quit(2);return
	model()
	await ui()
	if is_instance_valid(game) and is_instance_valid(game.audio_session.director):
		game.audio_session.director.shutdown()
		game.life.minute_hook=Callable()
		for i in 4:
			OS.delay_msec(12)
			await process_frame
	print("JOBS57_RESULT ",checks," checks, failures: ",failed)
	quit(0 if failed.is_empty() else 1)
