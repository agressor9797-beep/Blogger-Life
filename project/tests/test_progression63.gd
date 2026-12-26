extends SceneTree
# Project-native, repeatable offline model test. No real user save is touched.
const Game=preload("res://career/game.gd")
const Life=preload("res://career/life.gd")
const Channel=preload("res://career/channel.gd")
const Social=preload("res://career/social_platforms57.gd")
const Guide=preload("res://career/first_release63.gd")
var checks:=0
var broken:Array=[]
var samples:={}
var prefix:String
func ck(value:bool,what:String):
	checks+=1
	if not value:broken.append(what);printerr("FAIL: ",what)
func _initialize():call_deferred("run")
func fixture(mode:String,tag:String):
	var g=Game.new()
	g.life.save_path=prefix+tag
	g.life.autosave=false
	g.channel=Channel.new(g.life);g.social=Social.new(g.life);g.life.minute_hook=g._on_career_minute
	if mode!="old":
		ck(g.life.create_profile63(mode,{"name":"Тест","preset":"One"},{"owned":["shirt"],"wear":{"vest":2}}),"created "+tag)
	return g
func restart(g):
	var life=Life.new();life.save_path=g.life.save_path;life.autosave=false
	ck(life.load_game(),"reload "+g.life.save_path)
	g.life=life;g.channel=Channel.new(life);g.social=Social.new(life);life.minute_hook=g._on_career_minute
func make_video(g,idx:int):
	if g.life.s.career.name=="":
		ck(g.channel.create_channel("Будни").ok,"name")
	var topic:String=["talk","games","reviews","react","vlog"][idx%5]
	ck(g.channel.start_video(topic,g.channel.ideas(topic)[0].id).ok,"start video")
	for stage:String in ["prepare","record","edit"]:
		ck(g.channel.start_stage(stage,1).ok,"start "+stage)
		g.life.advance_minutes(int(g.life.activity().end)-int(g.life.s.minute))
	ck(g.channel.publish("Будни %d" % (idx+1),"mint").ok,"publish")
	var cash:int=g.life.s.cash
	ck(not g.channel.publish("Повтор","mint").ok and cash==int(g.life.s.cash),"no double publish")
func post_feed(g):
	ck(g.social_action("lenta","photo","workspace").ok,"real main controller: photo")
	var active:Dictionary=g.social.snapshot("lenta").active
	if not active.is_empty() and int(active.until)>int(g.life.s.minute):
		g.life.advance_minutes(int(active.until)-int(g.life.s.minute))
	var choices:Array=g.social.snapshot("lenta").choices.story
	var r:Dictionary=g.social_action("lenta","story",choices[0].id)
	ck(r.ok,"real story")
func test_routes():
	for route:String in ["content","collab","freelance","mixed"]:
		var g=fixture("career",route)
		ck(g.life.s.cash==1200 and g.life.s.ledger[0].balance==1200,"1200 "+route)
		var food_spend:=0
		var fee_count:=0
		var jobs:=0
		for i in 7:
			var first:int=g.life.s.minute
			if route in ["content","mixed"]:make_video(g,i)
			if route in ["freelance","mixed"]:
				var j:Dictionary=g.channel.jobs()[0]
				ck(g.channel.start_job(j.id).ok,"accept job")
				g.life.advance_minutes(int(g.life.activity().end)-int(g.life.s.minute))
				jobs+=1
			if route in ["collab","mixed"]:
				post_feed(g)
				if g.social_snapshot("lenta").sponsor.available:
					ck(g.social_action("lenta","claim_ad").ok,"earn real sponsorship")
					fee_count+=1
					var cash:int=g.life.s.cash
					ck(not g.social_action("lenta","claim_ad").ok and g.life.s.cash==cash,"cannot withdraw twice")
			# Regular grocery costs and sleep use the same public commands as the phone.
			ck(g.life.order_food({"oats":2}),"2 meals affordable "+route)
			food_spend+=160;g.life.advance_minutes(33)
			for meal in 2:
				ck(g.life.eat("oats"),"eat "+route)
			ck(g.life.begin_sleep(8),"sleep")
			g.life.advance_minutes(int(g.life.activity().end)-int(g.life.s.minute))
			g.life.advance_minutes(maxi(0,first+1440-int(g.life.s.minute)))
			ck(g.life.save_game(),"daily snapshot")
			var prior:Dictionary=g.life.s.duplicate(true);restart(g)
			ck(g.life.s.profile==prior.profile and g.life.s.cash==prior.cash,"no duplicate after reload")
		var archive:Array=g.life.s.career.publications
		ck(g.life.s.cash>=0,"never negative "+route)
		var fees:int=g.life.s.ledger.filter(func(row):return row.label=="Редакция · первый авторский выпуск").size()
		ck(fees==int(route in ["content","mixed"]),"debut only once")
		if route in ["collab","mixed"]:ck(fee_count>=3,"repeat collaboration by playing")
		if route in ["content","mixed"]:ck(g.life.s.career.income>=food_spend and g.life.s.career.views>0,"real view income can sustain route")
		samples[route]={"end_balance":g.life.s.cash,"videos":archive.size(),"views":g.life.s.career.views,"income_from_views":g.life.s.career.income,"jobs":jobs,"partners":fee_count,"groceries":food_spend}
		g.free()
func run():
	prefix="user://progress63_"+str(Time.get_ticks_usec())+"_"
	var old=fixture("old","old")
	old.life.s.profile={"created":true,"appearance":{"name":"Старый профиль"}}
	old.life.s.cash=8382;old.life.s.wardrobe={"owned":["rehearsal62"],"wear":{"rehearsal62":true}}
	ck(old.life.save_game(),"legacy checkpoint")
	var before:Dictionary=old.life.s.duplicate(true);restart(old)
	ck(not old.life.is_career63() and not old.life.s.profile.has("economy63") and old.life.s.wardrobe==before.wardrobe and old.life.s.cash==8382,"legacy mode balance and entire wardrobe are kept")
	ck(not old.life.create_profile63("career",{},{}),"cannot replace existing")
	old.free()
	var sandbox=fixture("sandbox","sandbox");make_video(sandbox,0)
	ck(sandbox.life.s.cash==100000 and sandbox.life.s.career.publications[0].cents_per_view==2 and sandbox.life.s.profile.debut63==false,"sandbox has original budget, old rate and no signing fee")
	sandbox.free()
	var k=fixture("career","kadr")
	ck(k.social_action("kadr","name_channel","Имя").ok,"actual social channel")
	for clip in ["intro","process","ending"]:ck(k.social_action("kadr","capture",clip).ok,"captures "+clip)
	ck(k.social_action("kadr","assemble").ok and k.social_action("kadr","cover","sun").ok,"real social edit and cover")
	var post:Dictionary=k.social_action("kadr","publish","Первый влог")
	ck(post.ok and k.life.s.cash>=1520 and k.life.s.profile.debut63 and k.life.s.career.publications.size()==1,"Kadr release triggers shared debut")
	ck(k.life.save_game(),"save social payout");restart(k)
	ck(not k.social_action("kadr","publish","Дубликат").ok,"social publish cannot replay")
	make_video(k,1)
	ck(k.life.s.ledger.filter(func(row):return row.label=="Редакция · первый авторский выпуск").size()==1,"shared studio and Kadr cannot double debut")
	k.free()
	test_routes()
	print("PROGRESSION63 ",checks-broken.size(),"/",checks," ",JSON.stringify(samples))
	quit(0 if broken.is_empty() else 1)
