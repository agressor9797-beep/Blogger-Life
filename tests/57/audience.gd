extends SceneTree
# Audience regression harness. Never run against the player's actual profile.
const Life := preload("res://career/life.gd")
const Channel := preload("res://career/channel.gd")
const Audience := preload("res://career/audience.gd")
const FIXTURE := "user://audience57_fixture"
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, test: String) -> void:
	checks+=1
	if not ok:
		failures.append(test)
		printerr("FAIL: ",test)

func frames(n := 4) -> void:
	for i in n:
		await process_frame

func launch(ch, life, topic: String, idea: String, title: String) -> Dictionary:
	if not ch.start_video(topic,idea).ok:
		check(false, "Start video "+idea)
		return {}
	for step in ["prepare","record","edit"]:
		if not ch.start_stage(step).ok:
			check(false, "Start stage "+step)
			return {}
		life.advance_minutes(int(life.s.career.work.end)-int(life.s.minute))
	if not ch.publish(title,"mint").ok:
		check(false, "Publish "+title)
		return {}
	return ch.summary().publications[0]

func has_text(owner: Node, exact: String) -> bool:
	for label in owner.find_children("*","Label",true,false):
		if label.text == exact and label.is_visible_in_tree():
			return true
	return false

func run() -> void:
	if OS.get_environment("ATELIER_AUDIENCE_QA")!="1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Set ATELIER_AUDIENCE_QA=1 and a fresh XDG_DATA_HOME.")
		quit(2)
		return
	for path in [FIXTURE+".a",FIXTURE+".b","user://atelier_life56.a","user://atelier_life56.b","user://one-look.json"]:
		if FileAccess.file_exists(path):
			printerr("Audience test requires an empty disposable save directory.")
			quit(2)
			return
	var zero: Array[Dictionary] = []
	var one: Array[Dictionary] = [{"topic":"talk","idea":"start"}]
	var sample: Array[Dictionary] = [{"topic":"talk","idea":"habit"},{"topic":"talk","idea":"start"}]
	var varied: Array[Dictionary] = [{"topic":"talk","idea":"habit"},{"topic":"games","idea":"tips"}]
	var mix: Array[Dictionary] = [{"topic":"talk","idea":"habit"},{"topic":"vlog","idea":"shoot"},{"topic":"talk","idea":"start"},{"topic":"vlog","idea":"morning"}]
	var trend := Audience.plan(zero,"vlog","morning",95)
	var neutral := Audience.plan(zero,"vlog","morning",60)
	check(trend.discovery_boost>0 and trend.factor>neutral.factor and trend.return_share==0,"First release can boost discovery from trend, never invents returners.")
	var follow := Audience.plan(sample,"talk","questions",57)
	var change := Audience.plan(sample,"vlog","morning",57)
	check(follow.return_boost>0 and follow.return_share>change.return_share,"New installment helps attract returning viewers.")
	check(change.discovery_boost>0 and change.factor>=1.,"Switching topics boosts new reach and has no new penalty.")
	check(Audience.plan(one,"vlog","morning",57).factor==1.,"A normal unfamiliar release does not lose reach.")
	check(Audience.plan(varied,"react","trend",91).discovery_boost>change.discovery_boost,"Trend and fresh direction can boost discovery together.")
	check(String(Audience.reputation(sample,Channel.TOPIC_NAMES).name)=="Разговорные видео","Recent releases establish a niche.")
	check(String(Audience.reputation(mix,Channel.TOPIC_NAMES).focus).is_empty(),"Ties are explicitly mixed, not resolved in favor of one topic.")
	var window := Audience.recent([{"topic":"reviews"}]+mix)
	check(window.size()==4 and window[0].idea=="morning" and window[3].idea=="habit","Only the most recent four releases count.")
	root.size=Vector2i(1280,720)
	var stage: Node = load("res://studio.tscn").instantiate()
	root.add_child(stage)
	await frames(5)
	var game: Node = stage.get("career_game")
	if not is_instance_valid(game):
		check(false,"Real career scene loaded")
		quit(1)
		return
	var audio = game.get("audio_session")
	audio.title.play_requested.emit()
	await frames()
	var life = game.get("life")
	var ch = game.get("channel")
	life.autosave=false
	life.real_seconds_per_game_hour=1.0e8
	life.save_path=FIXTURE
	life.s.profile={"created":true,"name":"Тест"}
	check(ch.create_channel("Утренний кадр").ok,"Channel setup uses current profile semantics.")
	var first := launch(ch,life,"talk","habit","Тихий разговор")
	check(first.has("audience") and first.audience.return_share==0,"First genuine publication stores optional metadata.")
	life.advance_minutes(1440)
	var second := launch(ch,life,"talk","start","Начинаю с малого")
	check(second.has("audience") and second.audience.return_boost>0,"Real follow-up publication obtains loyalty.")
	life.advance_minutes(1440)
	# Delete the new optional keys to model old #57 archives. Keep the existing
	# stored per-video projections, all counters, and sparse outer metadata.
	for archived in life.s.career.publications:
		archived.erase("audience")
	var legacy: Dictionary=life.s.duplicate(true)
	check(life.save_game(),"Write legacy-shaped save through existing save method.")
	var restored=Life.new()
	restored.autosave=false
	restored.save_path=FIXTURE
	check(restored.load_game() and restored.s==legacy,"Legacy archive reloads byte-equivalent state without migration.")
	var restored_channel=Channel.new(restored)
	check(restored_channel.summary().audience.name=="Разговорные видео" and not restored_channel.summary().audience.latest.tracked,"Backfilled identity without fabricated historical counts.")
	check(is_equal_approx(ch._repeat_idea(life.s.career.publications,"talk","habit",life.s.minute),0.89/1.14),"Original duplicate idea fatigue, relative to its original base, is retained.")
	check(ch._repeat_idea(life.s.career.publications,"vlog","morning",life.s.minute)==1.,"New topic does not inherit duplicate-idea fatigue.")
	var notice_count:int=life.s.notices.size()
	var third := launch(ch,life,"vlog","morning","Спокойное утро")
	check(third.has("audience") and third.audience.discovery_boost>=12,"Fresh direction boosts an actual publication.")
	check(life.s.notices.size()>=notice_count+4,"Existing notice feed carries the publication and phase notifications.")
	check(String(life.s.notices.back().get("text","")).contains("охват"),"Publication includes one short discovery explanation.")
	life.advance_minutes(1440*2)
	var market: Dictionary = ch.summary()
	var new_read: Dictionary=market.audience.latest
	var actual: Dictionary=market.publications[0]
	check(new_read.tracked and new_read.new>0 and new_read.returning>0 and new_read.new+new_read.returning==actual.views,"Analytics presents two modeled cohorts that sum to actual earned views.")
	check(ch.summary().audience.name=="Разговорные видео","One new topic does not erase the existing identity.")
	game.open_world()
	await frames(6)
	var pc: Control=game.get("pc")
	if not is_instance_valid(pc):
		check(false,"Normal apartment startup creates the real desktop.")
		quit(1)
		return
	pc.open_page("stats")
	await frames()
	check(pc.visible and has_text(pc,"ХАРАКТЕР КАНАЛА") and has_text(pc,"Разговорные видео"),"Real PC analytics renders the current identity.")
	check(has_text(pc,"Новые зрители") and has_text(pc,"Вернулись") and has_text(pc,String(new_read.reason)),"Actual PC page renders split and explanation.")
	pc.open_page("create")
	await frames()
	var studio_hint := ""
	for topic in ch.topics():
		if str(topic.id)=="talk":
			studio_hint=String(topic.audience_hint)
	check(not studio_hint.is_empty() and has_text(pc,studio_hint),"Real Studio exposes the forecast before the selected idea.")
	pc.close_panel()
	check(life.save_game(),"New optional publication record persists via same save driver.")
	check(restored.load_game() and restored_channel.summary().audience.latest==new_read,"Tracked cohorts and numbers match after reloading.")
	print("AUDIENCE57_RESULT ",checks," checks, failures: ",failures)
	stage.queue_free()
	await frames()
	quit(0 if failures.is_empty() else 1)
