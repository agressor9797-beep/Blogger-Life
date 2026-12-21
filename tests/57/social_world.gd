extends SceneTree
## Tests the production Game gateway, exact clock hook, own-channel settlement,
## A/B version-1 compatibility and existing offline transfer, with disposable files.
const Game=preload("res://career/game.gd")
const Life=preload("res://career/life.gd")
const Channel=preload("res://career/channel.gd")
const Social=preload("res://career/social_platforms57.gd")
var g
var failures:PackedStringArray=[]
var count:=0
var paths:PackedStringArray=[]

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->bool:
	count+=1
	if not ok:
		failures.append(label)
		printerr("SOCIAL_WORLD: ",label)
	return ok

func apply(id:String,action:String,value:Variant=null)->Dictionary:
	var r:Dictionary=g.social_action(id,action,value)
	check(bool(r.get("ok",false)), "%s/%s: %s"%[id,action,r.get("message","")])
	return r

func finish()->void:
	g.free()
	g=null
	for stem in paths:
		for ext in [".a",".b",".a.writing",".b.writing"]:
			DirAccess.remove_absolute(stem+ext)
	print("SOCIAL_WORLD57_RESULT ",count," checks, failures=",failures)
	quit(0 if failures.is_empty() else 1)

func slot(label:String)->String:
	var path:="user://social_world57_%s_%d_%d"%[label,OS.get_process_id(),Time.get_ticks_usec()]
	paths.append(path)
	return path

func run()->void:
	g=Game.new()
	g.life.save_path=slot("source")
	g.life.s.profile={"created":true,"appearance":{"name":"One"}}
	g.channel=Channel.new(g.life)
	g.social=Social.new(g.life)
	g.life.minute_hook=g._on_career_minute
	# Save a clean pre-social checkpoint, with an ordinary old-studio draft.
	check(bool(g.channel.create_channel("Утро в Ателье").ok),"create existing main channel")
	check(bool(g.channel.start_video("vlog","morning").ok),"open an original editor draft")
	var old_draft:Dictionary=g.life.s.career.draft.duplicate(true)
	var old_stamp:int=g.life.s.minute
	g.life.s.erase("social")
	check(g.life.save_game(),"version 1 with no social key still saves")
	check(g.life.load_game() and g.life.s.get("social") is Dictionary,"legacy version 1 loads social defaults")
	check(g.life.s.career.draft==old_draft and int(g.life.s.minute)==old_stamp,"original data preserved during migration")
	if g.life.begin_rest(20):
		check(not g.social_action("kadr","capture","intro").ok and int(g.life.s.minute)==old_stamp,"creative actions cannot advance locked rest")
		g.life.advance_minutes(20)
	else:
		check(false,"fixture starts a real rest")
	test_publication(old_draft)
	finish()

func test_publication(legacy:Dictionary)->void:
	var author_clock:int=g.life.s.minute
	# Native app used to run the same gateway; use three unique approved choice IDs.
	for choice in ["intro","process","ending"]:
		apply("kadr","capture",choice)
	check(int(g.life.s.minute)>author_clock,"shooting consumes career minutes")
	apply("kadr","assemble")
	apply("kadr","cover","mint")
	var publication:=apply("kadr","publish","Три сцены в Ателье")
	if not bool(publication.get("ok",false)):return
	check(g.life.s.career.draft==legacy,"new vlog leaves original editor draft untouched")
	var records:Array=g.life.s.career.publications
	if not check(records.size()==1,"vlog added exactly once to author publications"):return
	var row:Dictionary=records[0]
	check(row.title=="Три сцены в Ателье" and row.topic=="vlog" and row.cover=="mint","title, genre and actual selected cover preserved")
	check(not g.social_action("kadr","publish","Тот же черновик").ok and records.size()==1,"repeated Publish cannot create a second release")
	check(g.life._valid_state(g.life.s),"post-publication snapshot passes authoritative validator")
	var disk=Life.new()
	disk.save_path=g.life.save_path
	check(disk.load_game() and disk.s.social==g.life.s.social and disk.s.career.publications.size()==1,"A/B reload includes both histories, not just one")
	g.life.s.career.subscribers=99999
	g._sync_phone_messages(true)
	check(g.life.sms_thread("collab").is_empty(),"main channel invitation remains exclusive at 99,999")
	g.life.advance_minutes(1440)
	g._sync_phone_messages(true)
	check(int(row.views)>0 and int(g.life.s.career.subscribers)>=100000,"actual old settlement credits the new long-form cohort")
	var stats:Dictionary=g.social_snapshot("kadr").history[0]
	check(stats.views==row.views and stats.channel_id==row.id and not stats.audience_pending,"Kadr report reads the same audience cohort")
	check(stats.scenes[0].entered==row.views and stats.scenes[0].continued==stats.scenes[1].entered and stats.scenes[0].cumulative>stats.scenes[2].cumulative,"native views and cumulative graph agree by scene")
	check(not g.life.sms_thread("collab").is_empty(),"100k creator invite still comes via SMS")
	var result:Dictionary=g.life.export_portable_save()
	if check(bool(result.get("ok",false)),"export with a long vlog, original draft and SMS"):
		var other=Life.new();other.save_path=slot("target")
		check(bool(other.import_portable_save(result.text).get("ok",false)),"same portable version imports")
		check(other.load_game() and other.s.social==g.life.s.social and other.s.career.draft==legacy and other.s.sms==g.life.s.sms,"restore has social history, main draft and original inbox")
	# Old draft reserved its smaller ID before the new app published its vlog.
	for phase in ["prepare","record","edit"]:
		var work:Dictionary=g.channel.start_stage(phase,1)
		if not check(bool(work.get("ok",false)),"legacy studio can still complete "+phase):return
		g.life.advance_minutes(int(g.life.s.career.work.end)-int(g.life.s.minute))
	check(bool(g.channel.publish("Старый черновик","sun").get("ok",false)),"existing draft can publish after Kadr")
	check(records.size()==2 and records[0].id>records[1].id,"two author pipelines can publish IDs out of order")
	g._linked_videos.clear()
	var reopen:Dictionary=g.social_snapshot("kadr").history[0]
	check(reopen.channel_id==row.id and reopen.views==row.views,"Kadr still links to its release when an earlier ID publishes later")
