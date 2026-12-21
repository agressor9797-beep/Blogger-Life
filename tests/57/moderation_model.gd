extends SceneTree
## Standalone 4.5.1 regression from the repo root:
## godot --headless --path project --script "$PWD/tests/57/moderation_model.gd"
const LIFE := preload("res://career/life.gd")
const SOCIAL := preload("res://career/social_platforms57.gd")
const MOD := preload("res://career/live_moderation57.gd")
const PORTABLE := preload("res://career/portable_save.gd")
const EFIR := "efir"
const START := 480
const TERM := 7 * 1440
# Synthetic fixture exported by the unmodified c78e8e9b build: live camera
# off, old host/chat, archived session, paid+unwithdrawn donations and SMS.
const LEGACY := "BLA57-SAVE-1:15308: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"

var checks := 0
var failures: PackedStringArray = []
var save_prefix := "user://qa_mod57_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
var slots: PackedStringArray = []

class StageProbe extends Node:
	var state: Dictionary = {"name":"", "height":50}
	func apply() -> void: pass

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String, data: Variant = "") -> bool:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("MODERATION57_FAIL ",label," | ",data)
	return ok

func model(label: String, created := true) -> Dictionary:
	var life := LIFE.new()
	life.save_path = save_prefix + "_" + label
	life.autosave = false
	for suffix in [".a",".b"]:
		slots.append(life.save_path+suffix)
	if created:
		life.s.profile = {"created":true,"appearance":{"name":"Гость QA"}}
		life.s.wardrobe = {"owned":["shirt","Noir","shorts","sneakers"],"wear":{"vest":2,"foot":2}}
	return {"life":life,"social":SOCIAL.new(life)}

func host(f: Dictionary) -> Node:
	var game: Node = load("res://career/game.gd").new()
	var stage := StageProbe.new()
	f["host_stage"] = stage
	game.life = f.life
	game.setup(stage)
	f["social"] = game.social
	return game

func release_host(f: Dictionary, game: Node) -> void:
	f.life.minute_hook = Callable()
	game.free()
	f.host_stage.free()
	f.erase("host_stage")

func event(box: Dictionary, now: int, session := START, followers := 20000, previous := -1, allowed := true) -> Dictionary:
	return MOD.advance(box,now,{"session":session,"followers":followers,"eligible":allowed,
		"previous_minute":now-2 if previous<0 else previous})

func next_incident(box: Dictionary, start := START, session := START, followers := 20000, excluded := "") -> Dictionary:
	for t in range(start+2,start+900,2):
		var row := event(box,t,session,followers)
		if not row.is_empty() and (excluded.is_empty() or row.get("nick_id") != excluded):
			return row
	return {}

func cadence() -> void:
	var totals: Array[int] = []
	for followers: int in [0,9999,10000,19999,20000,160000]:
		var box := MOD.fresh()
		var count := 0
		var ok := true
		var audited: Dictionary = {}
		# Same game clock and qualification at every tier; no dependence on
		# visibility, local wall time, or fake main-channel subscriptions.
		for now in range(START+2,START+2880,2):
			var row := event(box,now,START,followers)
			if row.is_empty():
				continue
			count += 1
			if row.get("kind") != "offensive" or row.get("status") != "visible" or int(row.get("session",-1)) != START:
				ok = false
			if not (row.get("nick_id") is String and row.get("author") is String
					and row.get("text") is String and not row.text.is_empty() and row.get("id") is int):
				ok = false
			if not audited.is_empty() and (int(row.id) <= int(audited.id) or int(row.at)-int(audited.at) < 10):
				ok = false
			audited = row
		check(ok,"incidents are typed, chronological and capped at one per 10 game min for %d followers" % followers)
		check(count > 0 and count < 174,"insults do not dominate the clock at %d Efir followers" % followers,count)
		check(MOD.fields_are_valid(box,START+2880),"long live incident history remains bounded and valid")
		totals.append(count)
	check(totals[0] == totals[1] and totals[2] == totals[3] and totals[4] == totals[5]
		and totals[0] < totals[2] and totals[2] < totals[4],
		"incident rate steps exactly at 10k/20k and caps thereafter",totals)
	print("MODERATION57_CADENCE ",totals)
	var box := MOD.fresh()
	check(event(box,START+2,START,20000,START-2).is_empty(),"fresh live cannot produce immediate flagged traffic")
	check(event(box,START+TERM,START,20000,START).is_empty(),"clock skip must not replay all missed abuse")
	var copy := box.duplicate(true)
	check(event(box,START+TERM,START,20000,START+TERM-2).is_empty() and box==copy,
		"same slot cannot reroll a rejected large-skip interval")
	for now in range(START+TERM+2,START+TERM+180,2):
		if not event(box,now,START,20000,-1,false).is_empty():
			check(false,"ineligible paused/non-live advance unexpectedly emitted incident")
			return
	check(MOD.view_events(box,START,START+TERM+180).is_empty(),"ineligible context produces no chat")

func ids(rows: Array) -> Array:
	var result := []
	for row: Dictionary in rows:
		result.append(row.get("id"))
	return result

func blocked_nick(view: Dictionary, nick: String, list: String = "blocked") -> bool:
	for item: Variant in view.get(list,[]):
		if item is String and item == nick:return true
		if item is Dictionary and str(item.get("nick_id",item.get("id",""))) == nick:return true
	return false

func block_rules() -> void:
	var box := MOD.fresh()
	var row := next_incident(box)
	if not check(not row.is_empty(),"real deterministic live yields a tappable incident"):
		return
	var initial := box.duplicate(true)
	check(not MOD.block(box,int(row.id),START+1,int(row.at)).get("ok",false)
		and not MOD.block(box,int(row.id)+999999,START,int(row.at)).get("ok",false)
		and box == initial,"wrong session or invented event ID cannot block anyone")
	check(int(row.id) in ids(MOD.view_events(box,START,int(row.at))),"unmoderated incident is visible to the player")
	var done := MOD.block(box,int(row.id),START,int(row.at))
	var nick := str(row.nick_id)
	check(done.get("ok",false) and blocked_nick(MOD.snapshot(box,int(row.at)),nick)
		and int(row.id) not in ids(MOD.view_events(box,START,int(row.at))),
		"blocking explicitly targets stable identity and removes flagged line",done)
	var saved := box.duplicate(true)
	check(not MOD.block(box,int(row.id),START,int(row.at)).get("ok",false) and box==saved,
		"repeated tap on removed line cannot double block")
	var new_session := int(row.at)+35
	var other := next_incident(box,new_session,new_session,20000,nick)
	check(not other.is_empty() and other.get("nick_id") != nick,"other identities still show up in the next broadcast")
	var none := true
	var final := new_session+1100
	for now in range(new_session+900,final,2):
		var emitted := event(box,now,new_session)
		if not emitted.is_empty() and emitted.get("nick_id")==nick and emitted.get("status")=="visible":
			none = false
	check(none and blocked_nick(MOD.snapshot(box,final),nick),"manual suppression persists across streams")
	check(not MOD.unblock(box,"not_a_canonical_viewer",final).get("ok",false),"arbitrary unblock payload rejected")
	check(MOD.unblock(box,nick,final).get("ok",false)
		and not blocked_nick(MOD.snapshot(box,final),nick)
		and int(row.id) not in ids(MOD.view_events(box,START,final)),
		"unblock restores future eligibility without reviving old removed lines")
	check(MOD.fields_are_valid(box,final),"moderation state after block/unblock stays saveable")

func terms() -> void:
	var box := MOD.fresh()
	var before := MOD.snapshot(box,START)
	check(before.get("active")==false and int(before.get("fee",-1))==140,"moderator starts inactive and advertises ₽140")
	var result := MOD.hire(box,START)
	var hired := MOD.snapshot(box,START)
	var expiry := START+TERM
	if not check(result.get("ok",false) and int(result.get("cost",-1))==140
			and hired.get("active")==true and int(hired.get("started",-1))==START
			and int(hired.get("until",-1))==expiry and int(hired.get("remaining",-1))==TERM,
			"hire service duration is exactly 10080 game minutes",hired):
		return
	check(not MOD.hire(box,START+1).get("ok",false),"active term cannot be renewed early")
	var automatic := next_incident(box)
	if check(not automatic.is_empty() and automatic.get("status")=="auto","automatic moderator removes new offensive events"):
		check(int(automatic.id) not in ids(MOD.view_events(box,START,int(automatic.at)))
			and not MOD.block(box,int(automatic.id),START,int(automatic.at)).get("ok",false),
			"automatically suppressed row never becomes a manually tappable item")
		check(int(MOD.snapshot(box,int(automatic.at)).get("auto_count",0)) > 0,
			"automatic removal counted once")
	check(MOD.snapshot(box,expiry-1).get("active")==true
		and int(MOD.snapshot(box,expiry-1).get("remaining",-1))==1,"service covers the final minute before deadline")
	event(box,expiry+600,START,20000,START+20)
	var expired := MOD.snapshot(box,expiry+600)
	check(MOD.snapshot(box,expiry).get("active")==false and expired.get("active")==false
		and int(expired.get("until",-1))==expiry and int(expired.get("remaining",-1))==0,
		"clock skip over exact exclusive expiry cannot extend/restart service",expired)
	check(expired.get("auto_blocked",[]).is_empty(),"automatic-only bans expire with their term")
	var after := next_incident(box,expiry+600,START)
	check(not after.is_empty() and after.get("status")=="visible","post-expiry abuse resumes filtered-only-by-manual rules")
	check(not MOD.hire(box,expiry+1200,-555).get("ok",false),"stale moderator quote cannot renew")
	var later := MOD.hire(box,expiry+1200,expiry)
	check(later.get("ok",false) and int(MOD.snapshot(box,expiry+1200).get("until",-1))==expiry+1200+TERM,
		"expired term can be renewed explicitly for one new term")
	var max_clock := 2147483647
	check(not MOD.hire(MOD.fresh(),max_clock-TERM+1).get("ok",false),
		"end of supported game clock cannot silently truncate paid service")

func old_visible_cleanup() -> void:
	var box := MOD.fresh()
	var old := next_incident(box)
	if not check(not old.is_empty(),"old unmoderated incident exists before hire"):
		return
	var started := int(old.at)+1
	var before := MOD.view_events(box,START,started)
	check(int(old.id) in ids(before),"flagged row visible before moderator is hired")
	var result := MOD.hire(box,started)
	var during := MOD.snapshot(box,started)
	check(result.get("ok",false) and blocked_nick(during,str(old.nick_id),"auto_blocked")
		and int(old.id) not in ids(MOD.view_events(box,START,started)),
		"paid moderator cleans up already visible offensive messages")
	var until := started+TERM
	MOD.advance(box,until,{})
	check(not blocked_nick(MOD.snapshot(box,until),str(old.nick_id),"auto_blocked")
		and int(old.id) not in ids(MOD.view_events(box,START,until)),
		"expiry removes auto mute but never restores a deleted message")
	var reappeared := false
	var new_session := until+20
	for now in range(new_session+2,new_session+3500,2):
		var row := event(box,now,new_session)
		if row.get("nick_id")==old.nick_id and row.get("status")=="visible":
			reappeared = true
			break
	check(reappeared,"temporarily muted identity can post again after expiry")

func incident(game: Node, life, limit := 260) -> Dictionary:
	for i in range(limit):
		life.advance_minutes(2,"idle")
		var active: Dictionary = game.social_snapshot(EFIR).active
		for row: Dictionary in active.get("chat",[]):
			if row.get("kind") == "offensive":
				return row
	return {}

func normal_unchanged(game: Node, life) -> bool:
	var ordinary: Array = life.s.social.efir.active.chat
	var shown: Array = game.social_snapshot(EFIR).active.chat
	for row: Dictionary in shown:
		if row.get("kind") == "offensive":continue
		if row not in ordinary:return false
	return true

func legacy_data(f: Dictionary, game: Node) -> bool:
	var life = f.life
	var stream: Dictionary = game.social_snapshot(EFIR)
	var saved_chat: Array = stream.active.get("chat",[])
	var has_original := false
	for row: Dictionary in saved_chat:
		if row.get("kind") == "host" and row.get("text") == "Старый чат жив.":
			has_original = true
	var donation: Dictionary = game.donation_snapshot()
	var mod: Dictionary = game.moderation_snapshot()
	return (life.s.minute == 1954 and life.s.cash == 507 and life.s.towel_mode and life.s.career.subscribers == 50000
		and life.s.social.lenta.stats.followers == 23 and life.s.social.iskra.stats.followers == 59
		and life.sms_inbox().size() == 2 and stream.active.get("webcam")==false and has_original
		and stream.history.size()==1 and int(donation.get("balance",-1))==43
		and int(donation.get("withdrawn",-1))==7 and int(life.s.ledger.back().amount)==7
		and mod.get("active")==false and mod.get("blocked",[]).is_empty() and int(mod.get("until",0)) == -1)

func open_phone(game: Node, life) -> Control:
	var phone: Control = load("res://career/phone.gd").new()
	game.phone = phone
	phone.setup(life,game.channel)
	phone.setup_social(game.social_snapshot,game.social_action_from_phone)
	phone.setup_donations(game.donation_snapshot,game.donation_action)
	root.add_child(phone)
	return phone

func buy(game: Node, payload: Variant) -> Dictionary:
	return game.social_action_from_phone(EFIR,"moderation_hire",payload)

func quote(game: Node) -> Dictionary:
	var s: Dictionary = game.moderation_snapshot()
	return {"price":s.fee,"revision":s.revision}

func game_paths() -> void:
	var f := model("game")
	var game := host(f)
	var life = f.life
	life.s.career["subscribers"] = 700000
	life.s.social.efir.stats.followers = 20000
	var balance: int = life.s.cash
	var base_ledger: Array = life.s.ledger.duplicate(true)
	var r: Dictionary = game.social_action(EFIR,"start","setup")
	if not check(r.get("ok",false),"actual Game starts the Efir stream"):
		release_host(f,game)
		return
	var flag := incident(game,life)
	if not check(not flag.is_empty() and flag.get("moderation_id") is int and int(flag.id)<0
			and flag.get("nick_id") is String and normal_unchanged(game,life),
			"actual Game merges a tagged flagged row without reclassifying ordinary chat",flag):
		release_host(f,game)
		return
	var original: Dictionary = life.s.social.duplicate(true)
	var base_donations: Dictionary = life.s.donations.duplicate(true)
	var req := {"id":flag.moderation_id,"session":flag.session}
	check(not game.social_action(EFIR,"moderation_block",{"id":req.id,"session":int(req.session)+1}).get("ok",false),
		"stale earlier-stream block action rejected at Game boundary")
	check(not game.social_action(EFIR,"moderation_block",{"id":flag.id,"session":req.session}).get("ok",false),
		"only actual offense identity, not generic display ID, can be blocked")
	check(game.social_action(EFIR,"moderation_block",req).get("ok",false),"real Game block action accepts exact flagged identity")
	check(normal_unchanged(game,life) and life.s.social==original
		and blocked_nick(game.moderation_snapshot(),str(flag.nick_id)) and life.s.cash==balance
		and life.s.donations==base_donations,"block does not change ordinary stream saves, donations or bank")
	check(not game.social_action(EFIR,"moderation_block",req).get("ok",false),"second tap on minute's removed row is harmless")
	check(not buy(game,quote(game)).get("ok",false),"phone route cannot purchase without an actual visible phone")
	var phone := open_phone(game,life)
	phone.open_app("home")
	check(not buy(game,quote(game)).get("ok",false),"another phone screen cannot authorize Efir purchase")
	phone.open_app(EFIR)
	check(phone.app==EFIR and phone.is_visible_in_tree(),"real Phone has its actual Efir app open")
	var q := quote(game)
	check(not game.social_action(EFIR,"moderation_hire",q).get("ok",false),
		"desktop/shared action cannot hire even while phone Efir is open")
	check(not buy(game,{"price":140,"revision":int(q.revision)-1}).get("ok",false)
		and not buy(game,{"price":139,"revision":q.revision}).get("ok",false)
		and not buy(game,{"price":140.0,"revision":q.revision}).get("ok",false),
		"wrong amount, stale quote, and non-integer price cannot authorize debit")
	phone.close_phone()
	check(not buy(game,q).get("ok",false),"closing phone cannot authorize debit")
	phone.open_app(EFIR)
	var before_box: Dictionary = life.s.moderation.duplicate(true)
	life.s.cash=139
	check(not buy(game,q).get("ok",false) and life.s.cash==139 and life.s.moderation==before_box and life.s.ledger==base_ledger,
		"insufficient funds leaves identical activity and ledger")
	life.s.cash=balance
	life.autosave=true
	var path: String = life.save_path
	life.save_path=save_prefix+"_uncreated_dir/sub/saved"
	check(not buy(game,q).get("ok",false) and life.s.cash==balance and life.s.moderation==before_box and life.s.ledger==base_ledger,
		"failed save rolls back both charge and hired state")
	life.save_path=path
	var when: int = life.s.minute
	if not check(buy(game,q).get("ok",false),"valid purchase accepted from actual visible phone Efir"):
		phone.free()
		release_host(f,game)
		return
	var hired: Dictionary = game.moderation_snapshot()
	check(life.s.cash==balance-140 and life.s.ledger.size()==base_ledger.size()+1 and int(life.s.ledger.back().amount)==-140
		and hired.active and hired.started==when and hired.until==when+TERM and life.s.minute==when,
		"one in-game debit and exactly seven days from purchase without advancing clock",hired)
	check(not buy(game,q).get("ok",false) and not buy(game,quote(game)).get("ok",false)
		and life.s.cash==balance-140 and life.s.ledger.size()==base_ledger.size()+1,
		"same tap and refreshed quote cannot double-charge an active moderator")
	check(blocked_nick(hired,str(flag.nick_id)) and life.s.donations==base_donations,
		"paid tool does not clear manual blocks or alter wallet")
	var critique := false
	var quiet := true
	for i in range(330):
		life.advance_minutes(2,"idle")
		var view: Dictionary = game.social_snapshot(EFIR)
		for row: Dictionary in view.active.get("chat",[]):
			var text := str(row.get("text","")).to_lower()
			if row.get("kind")=="offensive":quiet=false
			if row.get("kind")=="viewer" and (text.contains("не хватает") or text.contains("чуть медлен") or text.contains("попробуй сначала")):
				critique=true
		if critique and int(view.moderation.get("auto_count",0)) > 0:
			break
	check(critique and quiet and normal_unchanged(game,life)
		and int(game.moderation_snapshot().get("auto_count",0)) > 0,
		"actual auto moderation removes authored abuse but leaves constructive ordinary suggestions")
	check(life.save_game(),"save active paid term, manual block, and live viewer state together")
	var box: Dictionary = life.s.moderation.duplicate(true)
	var reopened := model("native_reopened",false)
	reopened.life.save_path = path
	var new_game := host(reopened)
	check(reopened.life.s.cash==balance-140 and reopened.life.s.ledger==life.s.ledger
		and reopened.life.s.moderation==box and new_game.moderation_snapshot()==game.moderation_snapshot(),
		"ordinary A/B reload restores exact paid/manual state without new debit")
	var exported: Dictionary = life.export_portable_save()
	if check(exported.get("ok",false),"paid term with gameplay and separate donations can export",exported.get("message","")):
		var importer := model("modern",false)
		if check(importer.life.import_portable_save(exported.text).get("ok",false)
				and not importer.life.save_game(),"portable commit writes atomically and old Life cannot clobber it"):
			var restored := model("portable_reopened",false)
			restored.life.save_path=importer.life.save_path
			var new_portable := host(restored)
			check(restored.life.s.moderation==box and restored.life.s.donations==life.s.donations
				and restored.life.s.ledger==life.s.ledger and restored.life.s.cash==life.s.cash
				and new_portable.social_snapshot(EFIR).active==game.social_snapshot(EFIR).active,
				"portable restore retains paid term, cash/ledger, manual ban, donations and active chat")
			release_host(restored,new_portable)
	life.advance_minutes(when+TERM-int(life.s.minute)-1,"idle")
	check(game.moderation_snapshot().get("active")==true,"Game clock one minute before expiry still has moderation")
	life.advance_minutes(1,"idle")
	check(game.moderation_snapshot().get("active")==false and life.s.cash==balance-140
		and blocked_nick(game.moderation_snapshot(),str(flag.nick_id)) and game.moderation_snapshot().auto_blocked.is_empty(),
		"Game expiry is exact, does not auto-renew/debit and retains manual ban")
	check(game.social_action(EFIR,"moderation_unblock",{"author":flag.nick_id}).get("ok",false)
		and not blocked_nick(game.moderation_snapshot(),str(flag.nick_id)),"Game unblock uses explicit canonical viewer choice")
	release_host(reopened,new_game)
	phone.free()
	release_host(f,game)

func actual_follower_source() -> void:
	var observed: Array[int] = []
	for pair: Array in [[0,0],[0,700000],[20000,0]]:
		var f := model("source_%d_%d" % [pair[0],pair[1]])
		var game := host(f)
		f.life.s.social.efir.stats.followers = pair[0]
		f.life.s.career.subscribers = pair[1]
		if not check(game.social_action(EFIR,"start","setup").get("ok",false),"source comparison actual Game starts"):
			release_host(f,game)
			return
		for i in range(420):
			f.life.advance_minutes(2,"idle")
		observed.append(int(f.life.s.moderation.sequence))
		release_host(f,game)
	check(observed[0] == observed[1] and observed[2] > observed[0],
		"actual Game takes risk from Efir followers only, independent of Kadr subscribers",
		observed)

func migration() -> void:
	var decoded := PORTABLE.decode(LEGACY)
	if not check(decoded.get("ok",false),"genuine previous-release fixture decodes"):
		return
	var native := model("legacy_native",false)
	var sink := FileAccess.open(native.life.save_path+".a",FileAccess.WRITE)
	if not check(sink!=null,"write synthetic previous-release native A/B fixture"):
		return
	sink.store_buffer(decoded.snapshot)
	sink.close()
	var inbox := model("legacy_portable",false)
	if not check(inbox.life.inspect_portable_save(LEGACY).get("ok",false)
			and inbox.life.import_portable_save(LEGACY).get("ok",false),"version-1 portable missing moderation accepts"):
		return
	var restored := model("legacy_restore",false)
	restored.life.save_path = inbox.life.save_path
	for f: Dictionary in [native,restored]:
		var game := host(f)
		check(legacy_data(f,game),"old save: hold donations, settled ledger, archive, old host line, webcam-off and hidden social data")
		var row := incident(game,f.life)
		check(not row.is_empty() and int(row.get("session",-1))==int(f.life.s.social.efir.active.at)
			and f.life.s.cash==507 and int(f.life.s.donations.get("balance",0))>=43,
			"moderation starts in the resumed stream on new ticks, without debiting existing money",row)
		release_host(f,game)

func shapes() -> void:
	var box := MOD.fresh()
	var row := next_incident(box)
	if not check(not row.is_empty() and MOD.fields_are_valid({},START) and MOD.fields_are_valid(box,int(row.at)),
		"version-1 omission and populated new moderation both valid"):
		return
	var later := int(row.at)+2
	MOD.hire(box,later)
	check(MOD.fields_are_valid(box,later),"active purchased state is valid")
	check(not MOD.fields_are_valid(true,later) and not MOD.fields_are_valid("not_state",later),"invalid optional container types rejected")
	var rejected := {}
	for name: String in ["bool_schema","short_term","future_block","unknown_identity","false_identity","bad_kind","future_event","oversize","bad_count","bad_rev"]:
		var corrupt := box.duplicate(true)
		match name:
			"bool_schema": corrupt.schema=true
			"short_term": corrupt.staff.until-=1
			"future_block": corrupt.blocked[row.nick_id]=later+1
			"unknown_identity": corrupt.events[0].nick_id="not_registered"
			"false_identity": corrupt.events[0].nick_id=true
			"bad_kind": corrupt.events[0].status="viewer"
			"future_event": corrupt.events[0].at=later+1
			"oversize": corrupt.events.resize(25)
			"bad_count": corrupt.auto_count=false
			"bad_rev": corrupt.rev=-1
		rejected[name]=not MOD.fields_are_valid(corrupt,later)
		check(rejected[name],"malformed persisted moderation rejected: "+name)
	var f := model("bad_shape")
	f.life.s.minute = later
	f.life.s.moderation = box.duplicate(true)
	f.life.s.moderation.events[0].nick_id = "not_registered"
	var code := PORTABLE.encode(f.life._pack_snapshot(1))
	check(code.get("ok",false) and not f.life.inspect_portable_save(code.text).get("ok",false),
		"bad moderation cannot bypass save checks via a valid portable envelope")

func run() -> void:
	cadence()
	block_rules()
	terms()
	old_visible_cleanup()
	game_paths()
	actual_follower_source()
	migration()
	shapes()
	for path: String in slots:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
		if FileAccess.file_exists(path+".writing"):DirAccess.remove_absolute(path+".writing")
	print("MODERATION57_RESULT ",{"checks":checks,"failures":failures})
	quit(0 if failures.is_empty() else 1)
