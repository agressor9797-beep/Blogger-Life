extends SceneTree
# Test through the real career scene and the native mouse click handling of
# Blogger Studio. Requires isolated disposable profile; never uses user's data.
const Life := preload("res://career/life.gd")
const Live := preload("res://career/live_audience.gd")
const FIXTURE := "user://live_audience57_test"
var checks := 0
var bad: Array[String] = []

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

func finish_stage(channel, life, name: String) -> void:
	var started: Dictionary=channel.start_stage(name)
	check(bool(started.ok),"normal "+name+" stage starts")
	if started.ok:
		life.advance_minutes(int(life.s.career.work.end)-int(life.s.minute))

func choose_focus(channel, life, value: String) -> void:
	if channel.has_method("set_vlog_focus"):
		var response: Dictionary=channel.call("set_vlog_focus",value)
		check(bool(response.get("ok",false)),"real vlog recording choice "+value)
	else:
		# Standalone patch receives this same immutable snapshot field from
		# the companion studio implementation. Integrated runs use the API.
		life.s.career.draft["vlog_focus"]=value

func mouse_click(btn: Button) -> void:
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

func seen(owner: Node, words: String) -> bool:
	for label in owner.find_children("*","Label",true,false):
		if String(label.text).contains(words) and label.is_visible_in_tree():
			return true
	return false

func run() -> void:
	if OS.get_environment("ATELIER_LIVE_AUDIENCE_QA")!="1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Set ATELIER_LIVE_AUDIENCE_QA=1 and a fresh XDG_DATA_HOME.")
		quit(2)
		return
	for path in [FIXTURE+".a",FIXTURE+".b","user://atelier_life56.a","user://atelier_life56.b","user://one-look.json"]:
		if FileAccess.file_exists(path):
			printerr("Audience test requires an empty disposable save directory.")
			quit(2)
			return
	var before := {"id":5,"topic":"vlog","title":"Первая съёмка","comments":4,"comment_samples":["Уютно!"]}
	var known := {"id":6,"topic":"vlog","vlog_focus":"desk"}
	var old := Live.compose([before],{"id":6,"topic":"vlog"},"Эфир")
	var desk := Live.compose([before],known,"Эфир")
	var host := Live.compose([before],{"id":6,"topic":"vlog","vlog_focus":"presenter"},"Вечер")
	check(old.vlog_focus=="" and not str(old.posts[0].text).contains("рабочий стол"),"no invented camera report for compatible legacy records")
	check(desk.posts[0].author==host.posts[0].author and desk.posts[0].text!=host.posts[0].text,"recognizable recurring author with distinct comments")
	check(String(desk.posts[0].text).contains("рабочий стол") and String(host.posts[0].text).contains("осталась в кадре"),"exact two camera observations")
	check(String(desk.posts[0].text).contains("Первая съёмка") and desk.posts[0].reference_id==5,"literal reference to a past video")
	check(desk.request.name!=host.request.name and desk.request.subject!=host.request.subject,"requests reflect observed content")
	check(Live.digest([before],{}).posts.is_empty() and Live.digest([before],{}).requests.is_empty(),"old snapshots do not acquire fake authored history")
	root.size=Vector2i(1280,720)
	var stage: Node=load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await frames()
	var game: Node=stage.get("career_game")
	if not is_instance_valid(game):
		check(false,"Real career scene exists")
		quit(1)
		return
	var life=game.get("life")
	var channel=game.get("channel")
	var audio=game.get("audio_session")
	life.save_path=FIXTURE
	life.autosave=false
	life.real_seconds_per_game_hour=1.0e8
	audio.title.play_requested.emit()
	await frames()
	game.confirm_creation()
	await frames()
	game.get("start_dialog").get_ok_button().pressed.emit()
	await frames(8)
	var pc: Control=game.get("pc")
	if not is_instance_valid(pc):
		check(false,"Create profile opens apartment and installs actual PC")
		quit(1)
		return
	game.update_nearby("desk")
	game.use_nearby()
	await frames()
	check(pc.visible,"same desk entry opens actual PC as in the game")
	check(channel.create_channel("Открытый объектив").ok,"normal channel creation")
	check(channel.start_video("vlog","morning").ok,"normal vlog chosen")
	finish_stage(channel,life,"prepare")
	choose_focus(channel,life,"desk")
	finish_stage(channel,life,"record")
	finish_stage(channel,life,"edit")
	check(channel.publish("У окна","mint").ok,"normal publication follows the rebuilt comment pipeline")
	var first: Dictionary=channel.summary().publications[0]
	check(first.live_audience.vlog_focus=="desk","published data captures real recording decision")
	check(channel.summary().live_audience.posts.is_empty() and channel.summary().live_audience.requests.is_empty(),"no comments or requests invented before engagement")
	life.advance_minutes(1440*2)
	var engaged: Dictionary=channel.summary().live_audience
	check(not engaged.posts.is_empty() and not engaged.requests.is_empty(),"normal audience accrues a named reader and request")
	if engaged.requests.is_empty():
		stage.queue_free()
		await frames()
		quit(1)
		return
	var request: Dictionary=engaged.requests[0]
	check(String(engaged.posts[0].text).contains("рабочий стол"),"real first publication reacts specifically to desk")
	check(String(engaged.posts[0].author)==Live.LEAD and request.source_title=="У окна","first viewer request names correct source")
	check(channel.ideas("vlog").any(func(e: Dictionary)->bool:return e.id==request.id),"same optional idea visible from Studio")
	check(life.save_game(),"save with live audience")
	var reloaded=Life.new()
	reloaded.autosave=false
	reloaded.save_path=FIXTURE
	check(reloaded.load_game() and Live.digest(reloaded.s.career.publications,reloaded.s.career.draft)==engaged,"same author, reference, and offer after restart")
	pc.open_page("stats")
	await frames()
	check(seen(pc,"КОММЕНТАРИИ ЗРИТЕЛЕЙ") and seen(pc,Live.LEAD),"real PC analytics displays named comments")
	var button:=pc.find_child("ViewerRequest",true,false) as Button
	check(is_instance_valid(button) and not button.disabled and button.text=="Снять по просьбе","real analytics CTA is available")
	if not is_instance_valid(button):
		stage.queue_free()
		await frames()
		quit(1)
		return
	var list: ScrollContainer=pc.get("_scroll")
	list.ensure_control_visible(button)
	await frames()
	await mouse_click(button)
	var picked: Dictionary=channel.summary().draft
	check(not picked.is_empty() and picked.get("viewer_request",{}).get("id","")==request.id and picked.get("stage","")=="prepare","native click creates requested draft, no automatic production")
	check(pc.get("_page")=="create","accepted request routes to the existing video workflow")
	check(not channel.start_viewer_request(request.id).ok,"an accepted request can't duplicate the current draft")
	finish_stage(channel,life,"prepare")
	choose_focus(channel,life,"presenter")
	finish_stage(channel,life,"record")
	finish_stage(channel,life,"edit")
	check(channel.publish("Подготовка на камеру","sun").ok,"follow-up passes every normal stage")
	var second: Dictionary=channel.summary().publications[0]
	check(second.live_audience.answered==request.id and second.live_audience.vlog_focus=="presenter","request resolved and real presenter decision frozen")
	check(not channel.start_viewer_request(request.id).ok,"published reply consumes the old request")
	life.advance_minutes(1440*2)
	var later: Dictionary=channel.summary().live_audience
	check(String(later.posts[0].author)==Live.LEAD and String(later.posts[0].text).contains("У окна"),"same named viewer recognizes the old episode after response")
	check(String(later.posts[0].text).contains("осталась в кадре"),"real second release reflects presenter rather than desk")
	check(later.posts[0].reference_id==first.id and later.requests[0].source_id==second.id,"authored reference points to original publication, now offers new optional subject")
	print("LIVE_AUDIENCE57_RESULT ",checks," checks, ",bad.size()," failures ",bad)
	stage.queue_free()
	await frames()
	quit(0 if bad.is_empty() else 1)
