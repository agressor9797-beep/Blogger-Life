extends SceneTree
# Run with Godot 4.5.1 --headless --path project --script ../tests/channel56_godot.gd
const Life = preload("res://career/life.gd")
const Channel = preload("res://career/channel.gd")
var failures:Array=[]
var checks:int=0
var life
var channel
func expect(value:bool,description:String):
	checks+=1
	if not value:
		failures.append(description)
		printerr("FAIL: ",description)

func complete():
	var w:Dictionary=life.s.career.work
	if w.is_empty():
		expect(false,"Attempt to complete absent work")
		return
	life.advance_minutes(int(w.end)-int(life.s.minute))

func exercise(minute:int=0):
	for stage in ["prepare","record","edit"]:
		var o:Dictionary=channel.start_stage(stage,1)
		expect(o.ok,"Start "+stage)
		expect(not channel.start_job(channel.jobs()[0].id).ok,"Concurrent job rejected")
		expect(not life.begin_sleep(4),"Sleeping while working rejected")
		complete()
	if minute>0: life.advance_minutes(minute)


# Direct comparison from a copied test state (the production tuning stays untouched).
func sample_stage(k:String, gear:Dictionary, healthy:bool, effort:int, skill:String="") -> Dictionary:
	var x=Life.new()
	x.autosave=false
	x.s.profile={"created":true}
	var drv=Channel.new(x)
	x.minute_hook=drv.on_time_advanced
	drv.create_channel("Проверка")
	drv.start_video("vlog","morning")
	x.s.career.draft.stage=k
	x.s.career.draft.prep_score=66
	x.s.energy=100 if healthy else 0
	x.s.satiety=100 if healthy else 0
	for key in gear: x.s.gear[key]=gear[key]
	if skill!="": x.s.career.skills[skill]=750
	drv.start_stage(k,effort)
	return x.s.career.work.duplicate(true)

func _initialize():
	life=Life.new()
	life.s.profile={"created":true,"name":"Тест"}
	life.save_path="user://channel56_integration_test"
	life.autosave=false
	channel=Channel.new(life)
	life.minute_hook=channel.on_time_advanced
	expect(channel.topics().size()==5,"Five categories")
	for t in channel.topics():
		expect(channel.ideas(t.id).size()==3,"Three ideas for "+t.id)
	expect(not channel.start_video("games","tips").ok,"No unsigned channel")
	expect(not channel.create_channel("  ").ok,"No blank channel")
	expect(channel.create_channel("Студия One").ok,"Create channel")
	expect(not channel.create_channel("Переименовать").ok,"No duplicate channel")
	expect(not channel.start_video("games","bogus").ok,"Reject unknown idea")
	expect(channel.start_video("games","tips").ok,"Create ordered draft")
	expect(not channel.start_stage("edit").ok,"No skipped stage")
	expect(not channel.publish("Монтаж пропущен","mint").ok,"Cannot skip production")
	expect(channel.start_stage("prepare").ok,"Start timed prep")
	var pre:Dictionary=life.s.career.work
	life.advance_minutes(int(pre.end)-int(life.s.minute)-1)
	expect(life.s.career.draft.stage=="prepare","Last minute still required")
	expect(life.save_game(),"Save active timed phase")
	var start_state:Dictionary=life.s.duplicate(true)
	var restored=Life.new()
	restored.autosave=false
	restored.save_path=life.save_path
	expect(restored.load_game(),"Load active timed phase")
	expect(start_state==restored.s,"Full snapshot roundtrip")
	life=restored
	channel=Channel.new(life)
	life.minute_hook=channel.on_time_advanced
	life.advance_minutes(1)
	expect(life.s.career.draft.stage=="record" and life.s.career.work.is_empty(),"Restored prep completes once")
	for stage in ["record","edit"]:
		expect(channel.start_stage(stage).ok,"Start "+stage)
		complete()
	expect(not channel.publish(" ","sun").ok,"Empty title rejected")
	expect(not channel.publish("Новая история","wrong").ok,"Invalid cover rejected")
	expect(channel.publish("Новая история","sun").ok,"Publish complete production")
	expect(channel.summary().views==0,"Audience not instant")
	expect(not channel.publish("Новая история","sun").ok,"No replay publishing")
	life.advance_minutes(380)
	var s1:Dictionary=channel.summary()
	expect(s1.views>0 and s1.likes>0 and s1.subscribers>0 and s1.income>0,"Progressive counters and paid royalties")
	var cash1:int=life.s.cash
	for i in 12: channel.tick()
	expect(life.s.cash==cash1,"Same-tick replay has zero payout")
	var snapshot:Dictionary=life.s.duplicate(true)
	life.advance_minutes(1440)
	var long1:Dictionary=channel.summary()
	expect(long1.views>s1.views,"Old video audience grows")
	var single_cash:int=life.s.cash
	life.s=snapshot
	for i in 1440: life.advance_minutes(1)
	expect(channel.summary()==long1 and life.s.cash==single_cash,"1440 short intervals equal one long interval")
	var archived:Dictionary=channel.summary()
	archived.publications[0].views=9000000
	expect(channel.summary().views==long1.views,"UI snapshot is immutable to caller")
	var j:Dictionary=channel.jobs()[0]
	var before:int=life.s.cash
	expect(channel.start_job(j.id).ok,"Freelance starter available")
	expect(not channel.start_job(j.id).ok,"No duplicate job start")
	complete()
	expect(life.s.cash>=before+int(j.pay),"Job paid")
	var paid:int=life.s.cash
	channel.tick()
	expect(life.s.cash==paid and not channel.start_job(j.id).ok,"No replay completion")
	expect(not channel.start_job("invalid").ok,"Unknown job blocked")
	expect(not channel.start_job(channel.jobs().back().id).ok,"Skilled job gated")
	life.s.energy=100
	life.s.satiety=100
	var ordinary:int=channel.stage_minutes("edit")
	for key in ["cpu","gpu","ram","disk"]:
		life.s.gear[key]=1
		expect(channel.stage_minutes("edit")<ordinary,"Hardware speeds editing: "+key)
		life.s.gear[key]=0
	life.s.energy=0
	life.s.satiety=0
	expect(channel.stage_minutes("edit")>ordinary,"Needs slow editing")
	life.s.energy=100
	life.s.satiety=100
	expect(life.begin_sleep(1),"Start personal activity")
	expect(not channel.start_video("talk","habit").ok and not channel.start_job(channel.jobs()[1].id).ok,"Personal action blocks new work")
	life.advance_minutes(60)
	expect(channel.start_video("talk","habit").ok,"Start different topic")
	exercise()
	expect(channel.publish("Честный разговор","night").ok,"Second publication")
	var first_day:int=int(life.s.minute)
	life.advance_minutes(1440*91)
	var saturated:Dictionary=channel.summary()
	var final_cash:int=life.s.cash
	life.advance_minutes(1440*365)
	expect(channel.summary()==saturated and life.s.cash==final_cash,"Finite lifetime audience cap; no infinite money")
	expect(saturated.publications.size()==2 and saturated.publications[0].id>saturated.publications[1].id,"Publish order for UI")
	for v in saturated.publications:
		expect(v.views==v.potential and v.comment_samples.size()>0,"Comments and lifetime reach")
	var normal_record:Dictionary=sample_stage("record",{},true,1)
	var normal_edit:Dictionary=sample_stage("edit",{},true,1)
	for gear in ["camera","mic","light"]:
		var better:Dictionary=sample_stage("record",{gear:1},true,1)
		expect(better.quality>normal_record.quality, "Recording equipment individually raises quality: "+gear)
	expect(sample_stage("edit",{"monitor":1},true,1).quality>normal_edit.quality, "Monitor affects editing quality")
	var rushed:Dictionary=sample_stage("edit",{},true,0)
	var patient:Dictionary=sample_stage("edit",{},true,2)
	expect(rushed.quality<normal_edit.quality and patient.quality>normal_edit.quality and rushed.end<patient.end,"Time/quality choice matters")
	var tired:Dictionary=sample_stage("record",{},false,1)
	expect(tired.quality<normal_record.quality and tired.end>normal_record.end,"Condition changes actual quality, not just label")
	var proficient:Dictionary=sample_stage("edit",{},true,1,"editing")
	expect(proficient.end<normal_edit.end and proficient.quality>normal_edit.quality,"Editing experience affects longevity and quality")
	expect(sample_stage("record",{},true,1,"camera").quality>normal_record.quality,"Camera skill raises capture quality")
	print(JSON.stringify({"checks":checks,"failures":failures,"first_period_stats":s1,"settled_income":saturated.income,"first_simulation_minute":first_day}))
	quit(1 if failures.size() else 0)
