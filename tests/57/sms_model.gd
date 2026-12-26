extends SceneTree
# Real Life, actual A/B save and portable version-1 calls. Always use a new
# XDG_DATA_HOME. Native phone interaction is exercised by the separate GUI run.
const LIFE := preload("res://career/life.gd")
const SMS := preload("res://career/messages57.gd")
var passed := 0
var failures: PackedStringArray = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:passed += 1
	else:failures.append(label)

func player(name: String, created := true) -> LIFE:
	var life := LIFE.new()
	life.save_path = "user://" + name
	life.autosave = false
	if created:life.s.profile = {"created":true,"appearance":{"name":"One"}}
	return life

func run() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("SMS model: use a disposable XDG_DATA_HOME.")
		quit(2)
		return
	var before := player("sms-model", false)
	check(not before.sms_update(100000) and before.sms_inbox().is_empty(), "no inbox before character creation")
	var life := player("sms-model")
	var signal_count := [0]
	life.sms_changed.connect(func():signal_count[0] += 1)
	check(life.sms_update(0) and life.sms_unread_count() == 2, "first morning issues both unread bills")
	check(signal_count[0] == 1 and not life.sms_update(0) and signal_count[0] == 1, "same minute creates one arrival signal")
	var internet: Dictionary = life.sms_thread("internet")
	var electricity: Dictionary = life.sms_thread("electricity")
	check(internet.amount==120 and electricity.amount==80, "authored ruble totals")
	check(internet.received==LIFE.START_MINUTE and internet.due==LIFE.START_MINUTE+3*1440, "absolute game dates")
	internet.amount=1
	check(life.sms_thread("internet").amount==120, "read result cannot change amount")
	check(life.sms_mark_read("internet") and not life.sms_mark_read("internet") and life.sms_unread_count()==1, "read is idempotent")
	life.s.cash=119
	var old_ledger: int=life.s.ledger.size()
	check(not life.sms_pay("internet",1) and life.s.cash==119 and life.s.ledger.size()==old_ledger, "no debit without enough balance")
	check(life.sms_thread("internet").status=="pending", "failed pay doesn't close invoice")
	life.s.cash=500
	check(life.sms_pay("internet",1) and life.s.cash==380, "manual charge uses existing balance")
	check(life.s.ledger.size()==old_ledger+1 and life.s.ledger.back().amount==-120 and life.s.ledger.back().balance==380, "payment ledger exactly one row")
	check(not life.sms_pay("internet",1) and life.s.cash==380, "duplicate payment is refused")
	life.advance_minutes(7*1440)
	check(life.sms_update(0) and life.sms_thread("internet").sequence==2 and life.sms_thread("internet").unread, "paid invoice renews a week after issue")
	check(life.sms_thread("electricity").sequence==1 and life.sms_thread("electricity").status=="overdue", "unpaid invoice doesn't stack")
	check(not life.sms_pay("internet",1) and life.s.cash==380, "previous-week deferred tap cannot pay next bill")
	life.advance_minutes(45*1440)
	check(not life.sms_update(0) and life.s.cash==380 and life.sms_thread("electricity").sequence==1, "long skip never debits or stacks")
	check(life.sms_pay("electricity",1) and not life.sms_update(0), "late manual pay cannot issue another bill immediately")
	life.advance_minutes(7*1440-1)
	check(not life.sms_update(0), "late-paid renewal waits a full week")
	life.advance_minutes(1)
	check(life.sms_update(0) and life.sms_thread("electricity").sequence==2, "late-paid renewal exact day")
	check(not life.sms_update(100000) and life.sms_thread("collab").is_empty(), "fabricated count does not substitute for an owned channel")
	life.s.career={"name":"One в кадре","subscribers":99999}
	check(not life.sms_update(99999) and life.sms_thread("collab").is_empty(), "no invite at 99,999")
	life.s.career.subscribers=100000
	check(life.sms_update(100000) and life.sms_thread("collab").status=="pending", "opens at exactly 100,000")
	var receive: int = life.sms_thread("collab").received
	var cash: int = life.s.cash
	check(life.sms_reply("collab","pitch") and life.sms_thread("collab").status=="pitched", "pitch is saved as its own response")
	check(not life.sms_reply("collab","accept") and life.s.cash==cash, "no duplicate reply or bonus")
	life.advance_minutes(5*1440)
	life.s.career.subscribers=180000
	check(not life.sms_update(180000) and life.sms_thread("collab").received==receive and life.sms_thread("collab").status=="pitched", "higher milestone does not resend invitation")
	check(life.save_game(), "A/B save accepts SMS fields")
	var restored := player("sms-model")
	check(restored.load_game() and restored.sms_thread("collab").status=="pitched" and restored.sms_thread("internet").sequence==2, "A/B restores both domains")
	check(restored.sms_unread_count()==life.sms_unread_count(), "read state survives process reload")
	var portable: Dictionary = life.export_portable_save()
	check(portable.ok and String(portable.get("text","")).begins_with("BLA57-SAVE-1:"), "SMS stays in portable version 1")
	var imported := player("sms-import",false)
	check(imported.import_portable_save(String(portable.get("text","")),true).ok, "native portable import accepts SMS")
	check(not imported.sms_update(100000) and not imported.sms_pay("internet",2) and not imported.sms_reply("collab","accept"), "pre-restart import model cannot overwrite restored inbox")
	var after := player("sms-import")
	check(after.load_game() and after.sms_thread("collab").status=="pitched" and after.s.cash==cash, "portable restores inbox and cash atomically")
	var legacy := player("sms-legacy")
	legacy.s.erase("sms")
	legacy.s.minute = 35*1440+480
	check(legacy.save_game(), "legacy save without SMS is still valid")
	var migrated := player("sms-legacy")
	check(migrated.load_game() and migrated.sms_inbox().is_empty(), "legacy absence is normalized on load")
	check(migrated.sms_update(0) and migrated.sms_thread("internet").received==migrated.s.minute and migrated.sms_thread("electricity").status=="pending", "legacy bills start now; no catch-up")
	var raw: Dictionary = migrated.s.sms.duplicate(true)
	raw.internet.seen = "false"
	check(not SMS.fields_are_valid(raw, migrated.s.minute), "string boolean rejected")
	raw = migrated.s.sms.duplicate(true)
	raw.electricity.sequence = 1.0
	check(not SMS.fields_are_valid(raw, migrated.s.minute), "fractional sequence rejected")
	raw = migrated.s.sms.duplicate(true)
	raw.internet.paid_at = migrated.s.minute + 1
	check(not SMS.fields_are_valid(raw, migrated.s.minute), "future payment rejected")
	print("SMS_MODEL57 ",passed," passed, ",failures.size()," failed: ",failures)
	quit(0 if failures.is_empty() else 1)
