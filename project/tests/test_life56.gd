extends SceneTree

const Life = preload("res://career/life.gd")
var checks := 0
var failed := 0
var path := "user://qa56_life_" + str(Time.get_ticks_usec())

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL LIFE56: ", label)

func _initialize() -> void:
	var a = Life.new()
	a.autosave = false
	a.save_path = path
	ck(a.day() == 1 and a.clock_text() == "08:00" and a.s.cash == Life.START_CASH, "first launch budget / day")
	a.tick(35)
	ck(a.s.minute == 480, "creator freezes time")
	a.s.profile = {"created":true,"name":"Саша","skin":Color(0.7,0.5,0.4)}
	a.s.wardrobe = {"equipped":["tshirt","jeans"],"tint":Color.DARK_GREEN}
	a.tick(0.999)
	ck(a.s.minute == 480, "fractional subminute")
	a.tick(0.001)
	ck(a.s.minute == 481, "framerate independent clock")
	a.s.cash = 500 # Low-balance fixture for insufficient-funds checks.
	ck(a.order_food({"oats":2,"soup":1}) and a.s.cash == 130, "order settle")
	ck(a.s.deliveries.size() == 1 and a.s.deliveries[0].due == 522, "delivery ETA")
	ck(not a.order_food({"oats":2}) and not a.order_food({"oats":-1}) and not a.order_food({"oats":1.5}) and not a.order_food({"bad":1}) and not a.order_food({}), "invalid orders never debit")
	a.advance_minutes(40)
	ck(a.s.fridge.is_empty(), "shipment not early")
	a.advance_minutes(1)
	ck(a.s.fridge == {"oats":2,"soup":1} and a.s.deliveries.is_empty(), "shipment on time")
	a.advance_minutes(5)
	ck(a.s.fridge.oats == 2, "delivery no duplication")
	ck(a.begin_meal("oats") and not a.begin_sleep(1), "timed meal excludes sleep")
	var pre := float(a.s.satiety)
	ck(a.save_game(), "save generation A")
	var b = Life.new()
	b.save_path = path
	b.autosave = false
	ck(b.load_game() and b.s.profile.skin == a.s.profile.skin and b.s.wardrobe == a.s.wardrobe and b.s.personal_action == a.s.personal_action, "mid-action exact save plus creator/garments")
	b.tick(1.0)
	ck(b.is_busy() and b.s.satiety == pre, "meal timer live")
	b.tick(1.0)
	ck(not b.is_busy() and b.s.satiety == minf(100, pre + 26) and b.s.fridge.oats == 1, "meal complete after acceleration once")
	b.s.energy = 0.0
	ck(b.begin_sleep(8) and not b.begin_meal("soup"), "bed exclusive")
	var time_before := int(b.s.minute)
	b.tick(4.5)
	ck(b.s.minute == time_before + 480 and not b.is_busy() and is_equal_approx(b.s.energy,100.0), "sleep clock splits into idle remainder, energy restored")
	ck(b.save_game(), "save generation B")
	ck(b.load_game() and b.s.fridge.oats == 1 and not b.is_busy(), "no double food reward on load")
	var goodcash := int(b.s.cash)
	b.credit(100, "Тест")
	ck(b.save_game(), "save generation C")
	var badfile := FileAccess.open(path + ".a", FileAccess.WRITE)
	if badfile:
		badfile.store_string("truncated")
		badfile.close()
	ck(b.load_game() and int(b.s.cash) == goodcash, "torn latest save recovered from previous generation")
	b.s.career.work = {"kind":"edit", "label":"Монтаж","start":b.s.minute,"end":b.s.minute+30}
	ck(not b.begin_sleep(2) and not b.begin_rest(20) and not b.begin_meal("soup") and not b.eat("oats") and not b.sleep(3), "career action exclusive including sync helpers")
	var ee := float(b.s.energy)
	b.advance_minutes(20, "sleep")
	ck(b.s.energy < ee, "cannot earn free recovery while working")
	b.advance_minutes(10)
	b.s.career.work.clear()
	b.s.cash = 0
	b.s.satiety = 0.0
	b.s.fridge.clear()
	ck(b.begin_emergency_meal() and not b.can_emergency_meal(), "crisis relief, no simultaneous repeats")
	b.advance_minutes(20)
	ck(b.s.satiety == 38 and b.s.cash == 0 and not b.can_emergency_meal(), "relief restored need without money")
	b.s.cash = 999999
	for id in a.GEAR:
		var old := int(b.s.cash)
		ck(b.buy_gear(id) and int(b.s.gear[id]) == 1 and old-b.s.cash == b.GEAR[id].prices[1],"upgrade %s" % id)
	for tier in [2,3]:
		ck(b.buy_gear("cpu") and b.s.gear.cpu == tier,"cpu upper tier")
	ck(not b.buy_gear("cpu") and b.gear_price("cpu") == 0,"no upgrade after maximum")
	b.advance_minutes(8*1440)
	ck(b.day() >= 9 and b.s.satiety == 0 and b.s.energy == 0 and b.condition_factor() > 0,"several days needs clamp no softlock")
	for ext in [".a",".b",".a.writing",".b.writing"]:
		if FileAccess.file_exists(path + ext):
			DirAccess.remove_absolute(path + ext)
	print("LIFE56: %d / %d passed" % [checks-failed,checks])
	quit(1 if failed else 0)
