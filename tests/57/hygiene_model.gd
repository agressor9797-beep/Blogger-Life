extends SceneTree

const Life = preload("res://career/life.gd")
const PortableSave = preload("res://career/portable_save.gd")
var checks := 0
var failures: Array[String] = []
var prefix := "user://qa_hygiene57_" + str(Time.get_ticks_usec())

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("HYGIENE_MODEL_FAIL ", label)
	return ok

func model(test_case: String, has_profile: bool = true):
	var life = Life.new()
	life.save_path = prefix + "_" + test_case
	life.autosave = false
	if has_profile:
		life.s.profile = {"created": true, "appearance": {"name": "Тест гигиены"}}
		life.s.wardrobe = {"owned": ["shirt", "shorts"], "wear": {"color": 3}}
	return life

func snapshot(life, state: Dictionary, revision: int = 1) -> PackedByteArray:
	return life._encode_snapshot({"magic": Life.SAVE_MAGIC, "version": Life.SAVE_VERSION, "revision": revision, "carry": 0.0, "state": state})

func timing() -> void:
	var life = model("timing")
	check(life.s.hygiene is float and life.s.hygiene == 90.0 and life.s.towel_mode == false, "new player starts with 90.0 and own clothing")
	var budget: int = life.s.cash
	var wardrobe: Dictionary = life.s.wardrobe.duplicate(true)
	life.s.hygiene = 100.0
	var begin: int = life.s.minute
	check(life.begin_toilet(), "toilet accessible even at full hygiene")
	check(life.activity().get("kind") == "toilet" and life.activity().get("end") == begin + 6, "toilet timespan and kind")
	check(not life.begin_toilet() and not life.begin_shower() and not life.begin_sleep(2), "actions mutually exclusive, no duplicate start")
	life.tick(0.5)
	check(life.is_busy() and life.s.minute == begin + 3 and not life.s.towel_mode, "toilet uses accelerated, observable clock")
	life.tick(0.5)
	check(not life.is_busy() and life.s.minute == begin + 6 and not life.s.towel_mode, "toilet ends on time without towel")
	check(life.s.notices.size() == 1 and life.s.cash == budget and life.s.wardrobe == wardrobe, "toilet never charges or changes clothes")
	life.s.hygiene = 37.0
	begin = life.s.minute
	check(life.begin_shower(), "start shower")
	check(life.activity().get("kind") == "shower" and life.activity().get("end") == begin + 12, "shower timespan and kind")
	check(life.s.hygiene == 37.0 and not life.s.towel_mode, "shower cannot apply effects at start")
	for frame in 119:
		life.tick(1.0 / 60.0)
	check(life.is_busy() and life.s.minute == begin + 11 and life.s.hygiene < 37.0 and not life.s.towel_mode, "no early effect at 60 FPS")
	life.tick(1.0 / 60.0)
	check(not life.is_busy() and life.s.minute == begin + 12 and life.s.hygiene == 100.0 and life.s.towel_mode, "shower ends on exact tick; restores hygiene and swaps only mode")
	check(life.s.notices.size() == 2 and life.s.wardrobe == wardrobe and life.s.cash == budget, "completed shower never overwrites outfit, money or duplicates notice")
	life.tick(60.0)
	check(is_equal_approx(life.s.hygiene, 98.0) and life.s.towel_mode and life.s.notices.size() == 2, "ambient decay and no repeating completed event")
	check(life.begin_toilet(), "toilet usable while in towel")
	life.tick(1.0)
	check(life.s.towel_mode and life.s.wardrobe == wardrobe, "toilet does not discard towel state or normal outfit")
	life.advance_minutes(10000)
	check(life.s.hygiene == 0.0 and life.s.towel_mode, "hygiene clamps at zero without auto-changing the outfit")
	var condition: float = life.condition_factor()
	life.s.hygiene = 100.0
	check(is_equal_approx(life.condition_factor(), condition), "work quality has no hygiene modifier")
	life.s.career.work = {"kind": "edit", "start": life.s.minute, "end": life.s.minute + 29}
	check(not life.begin_shower() and not life.begin_toilet(), "existing career work cannot be interrupted by bathroom actions")

func round_trips() -> void:
	var life = model("native")
	life.s.hygiene = 61.0
	life.autosave = true
	check(life.begin_shower() and FileAccess.file_exists(life.save_path + ".a"), "started shower is autosaved")
	life.tick(0.75)
	check(life.save_game(), "save partway through shower with fractional carry")
	var begin: int = life.s.minute
	var previous: Dictionary = life.s.duplicate(true)
	var resumed = model("native", false)
	if not check(resumed.load_game() and resumed.s == previous and is_equal_approx(resumed._carry, 0.5), "native resume preserves pending action, progress and outfit"):
		return
	check(resumed.is_busy() and not resumed.s.towel_mode, "native resume cannot give towel early")
	var code: Dictionary = resumed.export_portable_save()
	if not check(code.ok and resumed.inspect_portable_save(code.text).ok, "pending shower exports and previews"):
		return
	var transfer = model("transfer", false)
	if not check(transfer.import_portable_save(code.text).ok, "pending shower imports into an empty career"):
		return
	var transferred = model("transfer", false)
	if not check(transferred.load_game() and transferred.s == previous and is_equal_approx(transferred._carry, 0.5), "portable resume preserves hygiene, towel and pending action"):
		return
	transferred.tick(1.25)
	check(not transferred.is_busy() and transferred.s.minute == begin + 8 and transferred.s.hygiene == 100.0 and transferred.s.towel_mode, "restored action completes once on exact time")
	check(transferred.save_game(), "save fully resolved towel state")
	var completed = model("transfer", false)
	check(completed.load_game() and completed.s.towel_mode and completed.s.hygiene == 100.0 and completed.s.wardrobe == previous.wardrobe, "completed state keeps towel and saved ordinary outfit after restart")
	completed.tick(1.0)
	check(completed.s.notices.size() == 1, "restart cannot repeat shower effect")
	check(completed.begin_toilet() and completed.export_portable_save().ok, "pending toilet is supported by portable format too")

func validation_and_legacy() -> void:
	var life = model("old")
	# Model a genuine version-1 save from before both hygiene fields, while sleeping.
	life.s.cash = 515
	life.begin_sleep(2)
	var old: Dictionary = life.s.duplicate(true)
	old.erase("hygiene")
	old.erase("towel_mode")
	var raw := snapshot(life, old, 27)
	var old_out := FileAccess.open(life.save_path + ".a", FileAccess.WRITE)
	if not check(old_out != null, "write legacy fixture"):
		return
	old_out.store_buffer(raw)
	old_out.close()
	var restored = model("old", false)
	check(restored.load_game() and restored.s.hygiene == 90.0 and restored.s.towel_mode == false and restored.s.cash == 515 and restored.activity() == old.personal_action, "legacy local version-1 slot loads with harmless defaults and active sleep")
	var legacy_code: Dictionary = life.portable_code_from_backup(raw)
	var recipient = model("old_receiving", false)
	if check(legacy_code.ok and recipient.import_portable_save(legacy_code.text).ok, "legacy backup conversion and portable import stay valid"):
		check(recipient.load_game() and recipient.s.hygiene == 90.0 and not recipient.s.towel_mode and recipient.s.cash == old.cash, "legacy portable slot migrates on actual model load")
	for entry in [["hygiene",-0.01], ["hygiene",101.0], ["hygiene",NAN], ["hygiene",INF], ["hygiene","90"], ["towel_mode",1], ["towel_mode","false"]]:
		var invalid: Dictionary = old.duplicate(true)
		invalid[entry[0]] = entry[1]
		var bad := PortableSave.encode(snapshot(life, invalid))
		check(bad.ok and not life.inspect_portable_save(bad.text).ok and not life._valid_state(invalid), "native and portable reject invalid " + str(entry))
	var improper = model("invalid_action")
	improper.begin_shower()
	for entry in [["kind","unknown"], ["end",int(improper.s.minute)-1], ["end",int(improper.s.minute)+13], ["start",int(improper.s.minute)+1], ["start","now"], ["nutrition",1], ["label",12]]:
		var invalid: Dictionary = improper.s.duplicate(true)
		invalid.personal_action[entry[0]] = entry[1]
		var bad := PortableSave.encode(snapshot(life, invalid))
		check(bad.ok and not life.inspect_portable_save(bad.text).ok and not life._valid_state(invalid), "reject malformed pending bathroom action: " + str(entry))
	var malformed: Dictionary = old.duplicate(true)
	malformed.hygiene = "bad"
	var newer := FileAccess.open(life.save_path + ".b", FileAccess.WRITE)
	if check(newer != null, "write corrupted higher-revision fixture"):
		newer.store_buffer(snapshot(life, malformed, 28))
		newer.close()
		check(restored.load_game() and restored.s.hygiene == 90.0 and restored._revision == 27 and restored.s.cash == 515, "reject higher invalid generation and keep good legacy A/B slot")

func run() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Use an isolated XDG_DATA_HOME.")
		quit(2)
		return
	timing()
	round_trips()
	validation_and_legacy()
	print("HYGIENE_MODEL_RESULT ", checks, " checks failures=", failures)
	quit(0 if failures.is_empty() else 1)
