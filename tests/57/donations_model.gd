extends SceneTree
## Standalone deterministic economy/old-save regression. Use a fresh HOME when practical:
## godot --headless --path project --script ../tests/57/donations_model.gd
const LIFE := preload("res://career/life.gd")
const CHANNEL := preload("res://career/channel.gd")
const SOCIAL := preload("res://career/social_platforms57.gd")
const DONATIONS := preload("res://career/donations57.gd")
const CHAT := preload("res://career/live_chat_library57.gd")
const PORTABLE := preload("res://career/portable_save.gd")
const EFIR := "efir"
const START := 480
const DAY := 1440
# Synthetic code exported with unmodified 2d0c0b7 (4.5.1), not a user save.
const LEGACY := "BLA57-SAVE-1:10820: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"

var checks := 0
var failures: PackedStringArray = []
var save_prefix := "user://qa_donations57_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
var files: PackedStringArray = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String, detail: Variant = "") -> bool:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("DONATIONS57_FAIL ", label, " | ", detail)
	return ok

func model(label: String, created := true) -> Dictionary:
	var life := LIFE.new()
	life.save_path = save_prefix + "_" + label
	life.autosave = false
	files.append(life.save_path + ".a")
	files.append(life.save_path + ".b")
	if created:
		life.s.profile = {"created":true,"appearance":{"name":"Гость QA"}}
		life.s.wardrobe = {"owned":["shirt","Noir","shorts","sneakers"],"wear":{"vest":2,"foot":2}}
	return {"life":life,"social":SOCIAL.new(life)}

func step(f: Dictionary, minutes: int) -> void:
	f.life.advance_minutes(minutes, "work")
	f.social.advance(int(f.life.s.minute))

func action(f: Dictionary, id: String, value: Variant = null, apply_time := true) -> Dictionary:
	var minute: int = f.life.s.minute
	var result: Dictionary = f.social.action(EFIR, id, value)
	if bool(result.get("ok", false)):
		if not check(f.life.s.minute == minute, "Efir model leaves minute ownership with game adapter: " + id):
			return result
		if apply_time and int(result.get("minutes", 0)) > 0:
			step(f, int(result.minutes))
	return result

func wallet(box: Dictionary, followers: int, now: int = START) -> Dictionary:
	return DONATIONS.snapshot(box, followers, now)

func fire(box: Dictionary, session: int, now: int, followers := 0, eligible := true, previous := -1) -> Dictionary:
	return DONATIONS.refresh(box, now, {"session":session, "followers":followers, "viewers":180,
		"topic":"setup", "eligible":eligible, "previous_minute":now - 2 if previous < 0 else previous})

func prime(box: Dictionary, session: int, now: int) -> void:
	DONATIONS.note_activity(box, session, now - 4, "demo")
	DONATIONS.note_activity(box, session, now - 2, "reply")

func first_tip(box: Dictionary, followers: int, session: int = START) -> Dictionary:
	for now in range(session + 10, session + 65, 2):
		prime(box, session, now)
		var row := fire(box, session, now, followers)
		if not row.is_empty():
			return row
	return {}

func limits() -> void:
	var box := DONATIONS.fresh()
	var below := wallet(box, 9999)
	var middle := wallet(box, 10000)
	var before_top := wallet(box, 19999)
	var top := wallet(box, 20000)
	check(below.get("tier_floor") == 0 and below.get("next_threshold") == 10000
		and middle.get("tier_floor") == 10000 and middle.get("next_threshold") == 20000
		and before_top.get("tier_floor") == 10000 and top.get("tier_floor") == 20000,
		"exact thresholds are Efir follower numbers", [below, middle, before_top, top])
	check(int(below.get("day_cap", -1)) == 30 and int(middle.get("day_cap", -1)) == 150
		and int(top.get("day_cap", -1)) == 260, "visible daily cash limits bounded across progression")
	check(wallet(box, 0).get("balance") == 0 and wallet(box, 0).get("received") == 0
		and wallet(box, 0).get("withdrawn") == 0, "fresh wallet empty at all tiers")
	var young := DONATIONS.fresh()
	prime(young, START, START + 8)
	check(fire(young, START, START + 8, 20000).is_empty(), "fresh live time floor blocks quick income")
	var same := DONATIONS.fresh()
	for now in range(START + 10, START + 61, 2):
		DONATIONS.note_activity(same, START, now - 2, "reply")
		fire(same, START, now, 20000)
	check(wallet(same, 20000, START + 60).get("received") == 0, "repeated same intent alone cannot generate income")
	var inactive := DONATIONS.fresh()
	prime(inactive, START, START + 14)
	check(fire(inactive, START, START + 14, 20000, false).is_empty(), "inactive/suspended minute cannot award")
	check(fire(inactive, START, START + DAY, 20000, true, START + 14).is_empty(),
		"AFK game-clock skip cannot backfill money")
	check(fire(inactive, START, START + DAY + 2, 20000).is_empty(),
		"expired activity cannot pay once a long idle period ends")
	var swap := DONATIONS.fresh()
	DONATIONS.note_activity(swap, START, START + 10, "demo")
	DONATIONS.note_activity(swap, START + 12, START + 16, "reply")
	for now in range(START + 22, START + 62, 2):
		fire(swap, START + 12, now, 20000)
	check(wallet(swap, 20000, START + 60).get("received") == 0, "two different streams cannot pool engagement")
	for followers: int in [0, 9999, 10000, 19999, 20000]:
		var data := DONATIONS.fresh()
		var row := first_tip(data, followers)
		if not check(not row.is_empty(), "first engaged live can receive a tip at %d" % followers):
			continue
		var amount := int(row.get("amount", -1))
		check(amount >= 4 and amount <= 12, "first tip is tiny at %d" % followers, row)
		check(wallet(data, followers, int(row.at)).get("balance") == amount, "tip lands in internal wallet, not payout")
		var before := data.duplicate(true)
		check(fire(data, START, int(row.at), followers).is_empty() and data == before,
			"retry identical minute cannot duplicate a tip at %d" % followers)
		check(fire(data, START, int(row.at), followers, true, int(row.at)).is_empty(),
			"zero elapsed time cannot award")

func economy() -> void:
	var job_model := model("rate")
	var channel := CHANNEL.new(job_model.life)
	channel.create_channel("Проверка темпа")
	var normal_pay_rate := 0.0
	for job: Dictionary in channel.jobs():
		if bool(job.get("available", false)) and not bool(job.get("rush", false)):
			normal_pay_rate = maxf(normal_pay_rate, float(job.pay)/float(job.minutes))
	check(normal_pay_rate > 1.0, "comparison uses actual available novice montage work", normal_pay_rate)
	var revenues: Array[int] = []
	for followers: int in [0, 10000, 20000]:
		var box := DONATIONS.fresh()
		var previous_total := 0
		var watched_days := 18
		for i in range(watched_days):
			var session := START + i * DAY
			for now in range(session + 10, session + 361, 2):
				prime(box, session, now)
				fire(box, session, now, followers)
			var view := wallet(box, followers, session + 360)
			var same_day := int(view.get("received", -1)) - previous_total
			if not check(same_day >= 0 and same_day <= int(view.get("day_cap", -1))
					and same_day == int(view.get("today", -1)),
					"day cap includes all tips even after rollover at %d day %d" % [followers, i+1], view):
				break
			previous_total = int(view.received)
		revenues.append(previous_total)
		check(previous_total > 0 and float(previous_total) / (watched_days * 360)
			< normal_pay_rate * 0.45, "active broadcast is a bonus, not a faster job at %d" % followers,
			{"income":previous_total,"minutes":watched_days*360,"job_per_minute":normal_pay_rate})
		check(DONATIONS.fields_are_valid(box, START + (watched_days-1)*DAY + 360),
			"bounded wallet remains saveable after many days")
	check(revenues[0] < revenues[1] and revenues[1] < revenues[2], "multi-day earnings progress at both thresholds", revenues)
	print("DONATIONS57_ECONOMY ", {"earned_over_6480_minutes":revenues,"best_novice_job_per_minute":normal_pay_rate})

func chat_diversity() -> void:
	var all := {}
	for theme: String in ["chat","vlog","setup","milestone","challenge"]:
		var bank := {}
		for i in range(CHAT.message_count(theme)):
			var line := CHAT.message_at(i,theme).strip_edges().to_lower()
			if not line.is_empty():
				bank[line] = true
				all[line] = true
		check(bank.size() == CHAT.message_count(theme) and bank.size() >= 230, "topic's catalog entries are actual different texts: " + theme, bank.size())
	check(all.size() >= 1000 and all.size() == CHAT.message_count(), "combined catalog has 1000+ globally distinct texts", all.size())
	var text_seen := {}
	var authors := {}
	var questions := {}
	var topics := ["chat","setup","challenge"]
	var buckets := [0,0,0]
	for index in range(48):
		var f := model("variety_" + str(index))
		f.life.s.minute = START + index * 1491
		f.life.s.social.efir.stats.followers = 20000 if index % 8 else 0
		var t := index % topics.size()
		var started: Dictionary = f.social.action(EFIR, "start", topics[t])
		if not check(bool(started.get("ok", false)), "variety stream starts"):
			return
		var latest := 0
		for span in range(40):
			if span == 9 and index % 2:
				f.social.action(EFIR, "webcam", false)
			step(f, 2)
			for row: Dictionary in f.life.s.social.efir.active.chat:
				if int(row.id) <= latest:
					continue
				latest = int(row.id)
				if row.kind != "viewer":
					continue
				var words := String(row.text).strip_edges().to_lower()
				if words.is_empty():
					continue
				if not text_seen.has(words):buckets[t] += 1
				text_seen[words] = true
				authors[String(row.author)] = true
				if words.contains("?"):
					questions[words] = true
	check(text_seen.size() >= 1000 and questions.size() >= 100 and authors.size() >= 20,
		"real chat renders 1000+ distinct mixed viewers' texts, not just author combinations",
		{"texts":text_seen.size(),"questions":questions.size(),"authors":authors.size(),"topic_discovery":buckets})
	print("DONATIONS57_CHAT ", {"texts":text_seen.size(),"questions":questions.size(),"authors":authors.size(),"topic_discovery":buckets})

class StageProbe extends Node:
	var state: Dictionary = {"name":"", "height":50}
	func apply() -> void: pass

func host(f: Dictionary) -> Node:
	var g: Node = load("res://career/game.gd").new()
	var stage := StageProbe.new()
	f["host_stage"] = stage
	g.life = f.life
	g.setup(stage)
	f["social"] = g.social
	return g

func release_host(f: Dictionary, g: Node) -> void:
	f.life.minute_hook = Callable()
	g.free()
	f.host_stage.free()
	f.erase("host_stage")

func earn(g: Node) -> Dictionary:
	for i in range(18):
		var r: Dictionary = g.social_action(EFIR, "respond", "demo" if i % 2 == 0 else "answer")
		if not bool(r.get("ok", false)):
			return {}
		var view: Dictionary = g.donation_snapshot()
		if int(view.get("balance", 0)) > 0 and not view.get("history", []).is_empty():
			return view.history[0]
	return {}

func contains_line(chat: Array, needle: String, kind: String = "") -> bool:
	for row: Dictionary in chat:
		if String(row.text).contains(needle) and (kind.is_empty() or row.get("kind") == kind):
			return true
	return false

func good_result(result: Dictionary, label: String) -> bool:
	return check(bool(result.get("ok", false)), label, result)

func wallet_contract() -> void:
	var box := DONATIONS.fresh()
	var row := first_tip(box, 0)
	if not check(not row.is_empty() and not row.get("options", []).is_empty(), "first receipt asks a question with answer choices"):
		return
	var before := wallet(box, 0, int(row.at))
	var opt := str(row.options[0].get("id"))
	check(not DONATIONS.answer(box, int(row.id), "not_an_option", int(row.at)).get("ok", false),
		"unknown response fails closed")
	check(DONATIONS.answer(box, int(row.id), opt, int(row.at)).get("ok", false),
		"one valid answer marks a wallet message")
	var answered := wallet(box, 0, int(row.at))
	check(answered.get("balance") == before.get("balance") and answered.get("received") == before.get("received")
		and answered.get("withdrawn") == 0 and answered.history[0].get("answer") == opt,
		"reply bookkeeping does not issue or transfer any money", answered)
	check(not DONATIONS.answer(box, int(row.id), opt, int(row.at)).get("ok", false)
		and wallet(box, 0, int(row.at)) == answered, "repeat reply is a no-op")
	var rev := int(answered.wallet_revision)
	var amount := int(answered.balance)
	for invalid: int in [0, -2, amount + 1]:
		check(not DONATIONS.withdraw(box, invalid, rev).get("ok", false), "invalid payout amount refused: "+str(invalid))
	check(not DONATIONS.withdraw(box, amount, rev+1).get("ok", false)
		and wallet(box, 0, int(row.at)) == answered, "incorrect revision cannot debit wallet")
	var paid := DONATIONS.withdraw(box, amount, rev)
	check(paid.get("ok", false) and paid.get("rub", -1) == amount, "valid wallet request returns the exact fictional roubles", paid)
	var emptied := wallet(box, 0, int(row.at))
	check(emptied.get("balance") == 0 and emptied.get("received") == amount and emptied.get("withdrawn") == amount,
		"empty wallet and cumulative counters agree with transaction", emptied)
	check(not DONATIONS.withdraw(box, amount, rev).get("ok", false) and wallet(box, 0, int(row.at)) == emptied,
		"repeat payout cannot return the same balance")
	check(wallet(box, 0, START + DAY).get("today") == 0 and wallet(box, 0, START + DAY).get("received") == amount,
		"new calendar day clears cap counter without erasing cumulative amounts")
	var next_tip := first_tip(box, 20000, START + DAY)
	if check(not next_tip.is_empty(), "normal new-session activity next day restores a positive balance"):
		var fresh_request := wallet(box, 20000, int(next_tip.at))
		check(not DONATIONS.withdraw(box, -1, rev).get("ok", false)
			and wallet(box, 20000, int(next_tip.at)) == fresh_request,
			"previous payout revision cannot cash out a different positive balance")

func real_game() -> void:
	var f := model("game")
	var g := host(f)
	var cash: int = f.life.s.cash
	var ledger: Array = f.life.s.ledger.duplicate(true)
	f.life.s.career["subscribers"] = 20000
	f.life.s.social.efir.stats.followers = 9999
	check(g.donation_snapshot().get("tier_floor") == 0, "real Game uses Efir followers, not 20k main-channel subscribers")
	f.life.s.social.efir.stats.followers = 10000
	check(g.donation_snapshot().get("tier_floor") == 10000, "real Game upgrades on exactly 10k Efir followers")
	if not good_result(g.social_action(EFIR,"start","setup"), "Game launches a real stream"):
		release_host(f,g)
		return
	var burn_session: int = f.life.s.social.efir.active.at
	f.life.advance_minutes(75,"idle")
	check(g.donation_snapshot().get("balance") == 0, "leaving a real stream AFK never deposits a tip")
	if not good_result(g.social_action(EFIR, "end"), "close AFK stream"):
		release_host(f,g)
		return
	for i in range(6):
		if not good_result(g.social_action(EFIR,"start","chat"), "start/end cycling starts"):
			break
		f.life.advance_minutes(2,"idle")
		if not good_result(g.social_action(EFIR,"end"), "start/end cycling ends"):
			break
	check(g.donation_snapshot().get("balance") == 0, "repeated minimum-duration streams cannot be cashed out")
	if not good_result(g.social_action(EFIR,"start","setup"), "open engaged live"):
		release_host(f,g)
		return
	var tip := earn(g)
	if not check(not tip.is_empty() and int(tip.session)>burn_session and not tip.get("options", []).is_empty(),
			"actual Game callbacks earn one new-session tip and a question", tip):
		release_host(f,g)
		return
	var view: Dictionary = g.donation_snapshot()
	var amount: int = view.balance
	check(amount >= 4 and amount <= 12 and f.life.s.cash == cash and f.life.s.ledger == ledger,
		"engaged tip goes in internal wallet only: main balance/ledger stay untouched", view)
	var live: Dictionary = g.social_snapshot(EFIR).active
	check(contains_line(live.chat, str(tip.donor), "system"), "receipt announcement appears in matching live chat")
	var payload := {"id":tip.id, "option":tip.options[0].id}
	var minute: int = f.life.s.minute
	check(good_result(g.social_action(EFIR,"donation_answer",payload), "actual stream donation reply routes through Game")
		and contains_line(g.social_snapshot(EFIR).active.chat, str(tip.options[0].text), "host"),
		"reply is mirrored once into matching fictional stream as a host line")
	var after_reply: Dictionary = g.social_snapshot(EFIR).active
	check(f.life.s.minute == minute and f.life.s.cash == cash and g.donation_snapshot().get("balance") == amount
		and after_reply.get("round") == live.get("round") and after_reply.get("viewer_messages") == live.get("viewer_messages"),
		"mirroring does not advance time/earning activity, increase viewers, or pay out")
	check(not g.social_action(EFIR,"donation_answer",payload).get("ok", false)
		and g.social_snapshot(EFIR).active == after_reply, "stale reply does not post duplicate chat")
	var request := {"amount": amount, "revision": int(g.donation_snapshot().wallet_revision)}
	var box: Dictionary = f.life.s.donations.duplicate(true)
	check(not g.donation_action("withdraw", {"amount":amount,"revision":request.revision-1}).get("ok", false)
		and not g.donation_action("withdraw", {"amount":float(amount),"revision":request.revision}).get("ok", false),
		"wrong revision and non-integer request denied at entry point")
	f.life.s.cash = 9000000000000
	check(not g.donation_action("withdraw", request).get("ok", false) and f.life.s.donations == box and f.life.s.ledger == ledger,
		"full career bank refuses without losing wallet balance")
	f.life.s.cash = cash
	var path: String = f.life.save_path
	f.life.save_path = save_prefix + "_nonexistent_dir/sub/saved"
	f.life.autosave = true
	check(not g.donation_action("withdraw", request).get("ok", false) and f.life.s.donations == box
		and f.life.s.cash == cash and f.life.s.ledger == ledger, "disk error atomically rolls back debit and credit")
	f.life.save_path = path
	if not good_result(g.donation_action("withdraw", request), "explicit valid transfer persists transaction"):
		release_host(f,g)
		return
	check(f.life.s.cash == cash+amount and f.life.s.ledger.size() == ledger.size()+1 and f.life.s.ledger.back().amount == amount
		and g.donation_snapshot().get("balance") == 0 and g.donation_snapshot().get("withdrawn") == amount,
		"exactly one in-game bank ledger credit and no lingering wallet balance")
	var reload := model("game_reload", false)
	reload.life.save_path = path
	var new_game := host(reload)
	check(reload.life.s.cash == cash + amount and new_game.donation_snapshot() == g.donation_snapshot()
		and not new_game.donation_action("withdraw", request).get("ok", false),
		"normal A/B reload retains paid receipt and refuses previous transfer")
	var before: Dictionary = new_game.donation_snapshot()
	check(not new_game.donation_action("withdraw", request).get("ok", false) and new_game.donation_snapshot() == before,
		"double-click/replay after reload leaves payable state unchanged")
	var packet: Dictionary = f.life.export_portable_save()
	if check(packet.get("ok",false), "paid wallet and bank entry export together"):
		var inbox := model("paid_portable", false)
		if check(inbox.life.import_portable_save(packet.text).get("ok", false), "paid wallet portable import succeeds"):
			var restored := model("paid_reopened", false)
			restored.life.save_path = inbox.life.save_path
			var restored_game := host(restored)
			check(restored.life.s.ledger == f.life.s.ledger and restored.life.s.cash == cash + amount
				and restored_game.donation_snapshot() == g.donation_snapshot()
				and not restored_game.donation_action("withdraw", request).get("ok", false),
				"portable restore retains the paid ledger and refuses the historical transfer")
			release_host(restored,restored_game)
	release_host(reload,new_game)
	release_host(f,g)

func old_reply_does_not_cross_streams() -> void:
	var f := model("old_reply")
	var g := host(f)
	if not good_result(g.social_action(EFIR,"start","setup"), "old donation session starts"):
		release_host(f,g)
		return
	var tip := earn(g)
	if not check(not tip.is_empty() and not tip.get("options", []).is_empty(), "old session left an unanswered question"):
		release_host(f,g)
		return
	if good_result(g.social_action(EFIR,"end"), "close question's original stream") and good_result(g.social_action(EFIR,"start","chat"), "start another stream before replying"):
		var active: Dictionary = g.social_snapshot(EFIR).active.duplicate(true)
		var history: Array = g.social_snapshot(EFIR).history.duplicate(true)
		var view: Dictionary = g.donation_snapshot()
		var cash: int = f.life.s.cash
		var request := {"id":tip.id, "option":tip.options[0].id}
		check(good_result(g.donation_action("answer", request), "phone wallet can answer an old donation")
			and g.social_snapshot(EFIR).active == active and g.social_snapshot(EFIR).history == history,
			"old session answer cannot appear in unrelated live chat or rewrite the archive")
		check(f.life.s.cash == cash and g.donation_snapshot().get("balance") == view.get("balance")
			and g.donation_snapshot().get("wallet_revision") == view.get("wallet_revision"),
			"answering from wallet alters no money on either side")
	release_host(f,g)

func migration() -> void:
	var transfer := PORTABLE.decode(LEGACY)
	if not check(transfer.get("ok", false), "genuine prior fixture decodes"):
		return
	var f := model("legacy_portable", false)
	if not check(f.life.inspect_portable_save(LEGACY).get("ok", false) and f.life.import_portable_save(LEGACY).get("ok", false),
			"version-1 portable missing donations accepted natively"):
		return
	var native := model("legacy_native", false)
	var sink := FileAccess.open(native.life.save_path+".a", FileAccess.WRITE)
	if not check(sink != null, "write isolated authentic old A/B generation"):
		return
	sink.store_buffer(transfer.snapshot)
	sink.close()
	var portable := model("legacy_reopen", false)
	portable.life.save_path = f.life.save_path
	for loaded: Dictionary in [native, portable]:
		var g := host(loaded)
		var view: Dictionary = g.donation_snapshot()
		check(view.get("balance") == 0 and view.get("received") == 0 and view.get("tier_floor") == 10000,
			"old live gets its real tier but no retroactive gifts")
		var active: Dictionary = g.social_snapshot(EFIR).active
		check(active.get("webcam") == false and contains_line(active.get("chat",[]), "Я всё ещё в старом эфире.", "host")
			and g.social_snapshot(EFIR).history.size() == 1, "old active and archived chat survive verbatim")
		check(loaded.life.s.career.subscribers == 50000 and loaded.life.s.social.lenta.stats.followers == 23
			and loaded.life.s.social.iskra.stats.followers == 59 and loaded.life.s.towel_mode
			and float(loaded.life.s.hygiene) > 65.0 and loaded.life.sms_inbox().size() == 2,
			"unrelated saves, messages, and hidden platform stats survive")
		var row := earn(g)
		if check(not row.is_empty(), "real resumed old stream can earn its first new tip"):
			var box: Dictionary = loaded.life.s.donations.duplicate(true)
			var modern: Dictionary = loaded.life.export_portable_save()
			if check(modern.get("ok", false), "version-1 active live plus positive donation wallet remains exportable", modern.get("message", "")):
				var target := model("modern_" + str(loaded.life.save_path.get_file()), false)
				if check(target.life.import_portable_save(modern.text).get("ok", false) and not target.life.save_game(),
						"modern wallet imports and pre-import Life cannot overwrite it"):
					var resumed := model("fresh_" + str(loaded.life.save_path.get_file()), false)
					resumed.life.save_path = target.life.save_path
					if check(resumed.life.load_game() and resumed.life.s.donations == box,
							"wallet balance, permitted reply, engagement and cap survive portable roundtrip"):
						check(fire(resumed.life.s.donations, int(row.session), int(row.at), 10000).is_empty(),
							"portable load cannot replay the last received donation slot")
		release_host(loaded,g)

func validation() -> void:
	var box := DONATIONS.fresh()
	var row := first_tip(box, 20000)
	if not check(not row.is_empty() and DONATIONS.fields_are_valid({}, START)
			and DONATIONS.fields_are_valid(box, int(row.get("at", START))), "valid save check accepts absent and actual populated wallet"):
		return
	check(not DONATIONS.fields_are_valid("bad", int(row.at)), "reject invalid wallet container")
	for key in ["balance","received","withdrawn","history"]:
		if not check(box.has(key), "new version has bounded " + key):
			continue
		var corrupt := box.duplicate(true)
		corrupt[key] = true
		check(not DONATIONS.fields_are_valid(corrupt, int(row.at)), "reject boolean as persisted " + key)
	var bad_record := box.duplicate(true)
	bad_record.history[0].amount = -500
	check(not DONATIONS.fields_are_valid(bad_record, int(row.at)), "negative receipt cannot be restored")
	var ahead := box.duplicate(true)
	ahead.history[0].at += 20
	check(not DONATIONS.fields_are_valid(ahead, int(row.at)), "future receipt cannot be restored")
	var bogus := box.duplicate(true)
	bogus.history[0].answer = "unlisted_choice"
	bogus.history[0].answered_at = int(row.at)
	check(not DONATIONS.fields_are_valid(bogus, int(row.at)), "unsupported persisted response cannot reenter the view")
	var long_tail := box.duplicate(true)
	long_tail.history.resize(25)
	check(not DONATIONS.fields_are_valid(long_tail, int(row.at)), "unbounded donation history is rejected")
	var f := model("bad")
	f.life.s.donations = bad_record
	var packet := PORTABLE.encode(f.life._pack_snapshot(1))
	check(packet.get("ok", false) and not f.life.inspect_portable_save(packet.text).get("ok", false),
		"portable code refuses a malformed wallet even inside an otherwise valid checkpoint")

func run() -> void:
	check(Engine.get_version_info().major == 4 and Engine.get_version_info().minor >= 5, "Godot 4.5+")
	limits()
	economy()
	wallet_contract()
	real_game()
	old_reply_does_not_cross_streams()
	migration()
	validation()
	chat_diversity()
	for path: String in files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		if FileAccess.file_exists(path+".writing"):
			DirAccess.remove_absolute(path+".writing")
	print("DONATIONS57_RESULT ", {"checks":checks,"failures":failures})
	quit(0 if failures.is_empty() else 1)
