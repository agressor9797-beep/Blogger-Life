extends RefCounted
signal sound_event(id:String)
signal sms_changed

## Offline career simulation. All mutations live in one snapshot, including the
## channel's paid-through counters. No wall clock is used for income or orders.
## One real minute = one game hour, independent of display FPS.
const REAL_SECONDS_PER_GAME_HOUR := 60.0
# Old test fixtures and legacy saves keep their balance. Only an explicit
# new-profile choice creates a career or a fresh sandbox. Never used on load.
const START_CASH := 100_000
const CAREER63_CASH := 1200
const FIRST63_FEE := 320
const START_MINUTE := 8 * 60
const DAY_MINUTES := 24 * 60
const SAVE_VERSION := 1
const SAVE_MAGIC := "BLA-LIFE-56"
const MAX_SAVE_BYTES := 32 * 1024 * 1024
const WardrobeMigration = preload("res://career/wardrobe_migration61.gd")
const PortableSave = preload("res://career/portable_save.gd")
const Messages57 = preload("res://career/messages57.gd")
const Donations57 = preload("res://career/donations57.gd")
const Moderation57 = preload("res://career/live_moderation57.gd")
const SocialPlatforms57 = preload("res://career/social_platforms57.gd")
const HYGIENE_START := 90.0
const HYGIENE_LOSS_PER_HOUR := 2.0
const FOOD := {
	"oats": {"name":"Овсянка с ягодами","price":80,"satiety":26,"eta":32,"description":"Тёплая каша с ягодами и орехами."},
	"sandwich": {"name":"Сэндвич с сыром","price":135,"satiety":37,"eta":27,"description":"Цельнозерновой хлеб, сыр и свежая зелень."},
	"soup": {"name":"Тыквенный суп","price":210,"satiety":51,"eta":41,"description":"Крем-суп с хрустящими гренками."},
	"pasta": {"name":"Паста с томатами","price":285,"satiety":66,"eta":46,"description":"Сытная паста с базиликом и пармезаном."},
	"salmon": {"name":"Лосось с овощами","price":380,"satiety":84,"eta":52,"description":"Горячее филе, овощи и долька лимона."}
}
const GEAR := {
	"cpu": {"name":"Процессор","tiers":["Два ядра","Четыре ядра","Восемь ядер","Рабочая станция"],"prices":[0,3900,16900,64000],"effect":"Ускоряет подготовку и монтаж."},
	"gpu": {"name":"Видеокарта","tiers":["Встроенная графика","Базовая видеокарта","Видеокарта Creator","Студийный ускоритель"],"prices":[0,4900,23500,92000],"effect":"Ускоряет обработку видеоряда."},
	"ram": {"name":"Оперативная память","tiers":["4 ГБ","8 ГБ","16 ГБ","64 ГБ"],"prices":[0,2200,6200,22000],"effect":"Ускоряет монтаж многослойных проектов."},
	"disk": {"name":"Накопитель","tiers":["Старый HDD","SSD 256 ГБ","SSD 1 ТБ","Быстрый SSD 4 ТБ"],"prices":[0,2450,8200,27300],"effect":"Сокращает время обработки и записи файлов."},
	"monitor": {"name":"Монитор","tiers":["Блеклый ЖК","Чёткий HD","IPS 2K","Калиброванный 4K"],"prices":[0,3100,14300,47600],"effect":"Помогает точнее монтировать и оформлять ролик."},
	"mic": {"name":"Микрофон","tiers":["Гарнитура","Петличка","Студийный USB","Дикторский XLR"],"prices":[0,2150,7600,32800],"effect":"Улучшает звук любой записи; даёт дополнительный бонус в разговорных видео, реакциях и обзорах."},
	"camera": {"name":"Камера","tiers":["Веб-камера 480p","Веб-камера HD","Камера с автофокусом","Беззеркальная 4K"],"prices":[0,3700,18700,79600],"effect":"Улучшает чёткость и качество изображения."},
	"light": {"name":"Свет","tiers":["Настольная лампа","Мягкая панель","Два софтбокса","Студийный комплект"],"prices":[0,2400,8100,34800],"effect":"Улучшает запись, особенно ночью и при слабом естественном свете."},
	"tripod": {"name":"Штатив","tiers":["Нет штатива","Штатив для камеры"],"prices":[0,890],"effect":"Открывает кадр в полный рост. Хорош для влогов, но съёмка длится дольше."}
}
var s: Dictionary
var minute_hook: Callable
const ASTER_SAVE := "user://atelier_life95"
const IVORY_SAVE := "user://atelier_life96"
const IVORY_PRICE := 5000
var save_path := IVORY_SAVE
var last_error := ""
var real_seconds_per_game_hour := REAL_SECONDS_PER_GAME_HOUR
var autosave := true
var _carry := 0.0
var _revision := 0
var _loaded_slot := ""
var _last_save_minute := START_MINUTE
var _since_save_seconds := 0.0
var _completed_since_save := false
var _retry_after_seconds := 0.0
var _portable_import_pending := false

func _init() -> void:
	s = _fresh_state()

func _fresh_state() -> Dictionary:
	var gear := {}
	for id in GEAR:
		gear[id] = 0
	return {
		"minute":START_MINUTE,"cash":START_CASH,"energy":88.0,"satiety":75.0,
		"hygiene":HYGIENE_START,"towel_mode":false,
		"gear":gear,"fridge":{},"deliveries":[],"last_order_id":0,
		"ledger":[{"at":START_MINUTE,"amount":START_CASH,"label":"Стартовый капитал","balance":START_CASH}],
		"notices":[],"sms":{},"donations":Donations57.fresh(),"moderation":Moderation57.fresh(),"social":SocialPlatforms57.fresh(),"personal_action":{},"last_help_day":0,"profile":{},"wardrobe":{},"career":{}
	}

func create_profile63(mode:String,appearance:Dictionary,wardrobe:Dictionary) -> bool:
	if mode not in ["career","sandbox"] or s.profile.get("created",false) or _portable_import_pending:
		return false
	var cash_amount:=CAREER63_CASH if mode=="career" else START_CASH
	var previous:=s.duplicate(true)
	s.cash=cash_amount
	s.ledger=[{"at":int(s.minute),"amount":cash_amount,"balance":cash_amount,
		"label":"Личные накопления" if mode=="career" else "Тестовый капитал песочницы"}]
	s.profile={"created":true,"appearance":appearance.duplicate(true),"economy63":mode,
		"guide63":true,"debut63":false}
	s.wardrobe=wardrobe.duplicate(true)
	# A new profile receives only the free starter outfit.
	s.wardrobe.owned=["aster"]
	if s.wardrobe.get("wear",{}) is Dictionary:s.wardrobe.wear["outfit"]="aster"
	WardrobeMigration.clean_state(s)
	if not save_game():
		s=previous
		return false
	return true

func is_career63()->bool:
	return s.profile.get("created",false) and s.profile.get("economy63","")=="career"

func _no(reason: String) -> bool:
	last_error = reason
	return false

func clock_text() -> String:
	return format_clock(int(s.minute))

func format_clock(absolute_minute: int) -> String:
	var m := posmod(absolute_minute, DAY_MINUTES)
	return "%02d:%02d" % [floori(float(m) / 60.0), m % 60]

func day() -> int:
	return floori(float(s.minute) / float(DAY_MINUTES)) + 1

func condition_factor() -> float:
	# Bounded penalty avoids a hunger/energy softlock. The first 50 points of
	# either need keep a progressively larger penalty than the last 50.
	var e := clampf(float(s.energy) / 70.0, 0.0, 1.0)
	var f := clampf(float(s.satiety) / 65.0, 0.0, 1.0)
	return 0.40 + 0.38 * e + 0.22 * f

# One writer per live profile. The worker owns a deep copy and never accesses
# live gameplay objects. Explicit transactions remain synchronous barriers.
var background_autosave := false
var _writer: Variant = null
var _task_id := -1

func finish_autosave(wait: bool = true) -> void:
	if _task_id < 0:return
	if not wait and not WorkerThreadPool.is_task_completed(_task_id):return
	WorkerThreadPool.wait_for_task_completion(_task_id)
	_task_id = -1
	if _writer._revision == _revision + 1:
		_revision = _writer._revision
		_loaded_slot = _writer._loaded_slot
		_last_save_minute = _writer._last_save_minute
	else:
		last_error = _writer.last_error
		_retry_after_seconds = 12.0
	_writer = null

func _queue_checkpoint() -> void:
	if _task_id >= 0:return
	_writer = get_script().new()
	_writer.s = s.duplicate(true)
	_writer.save_path = save_path
	_writer._carry = _carry
	_writer._revision = _revision
	_writer._loaded_slot = _loaded_slot
	_task_id = WorkerThreadPool.add_task(Callable(_writer,"save_game"),false,"Career checkpoint")
	if _task_id < 0:
		_writer = null
		save_game()
	else:
		_since_save_seconds = 0.0

func tick(real_delta: float, stop_at_activity_end: bool = false) -> void:
	if _portable_import_pending or not s.profile.get("created", false) or not is_finite(real_delta) or real_delta <= 0.0:
		return
	finish_autosave(false)
	_since_save_seconds += real_delta
	_retry_after_seconds = maxf(0.0, _retry_after_seconds - real_delta)
	var remaining := real_delta
	while remaining > 0.0000001:
		var event := activity()
		# The staged bed exit owns the rest of this frame once sleep completes.
		if stop_at_activity_end and event.is_empty():
			break
		var speed := 1.0
		if not event.is_empty():
			match str(event.get("kind", "")):
				"sleep": speed = 120.0
				"rest": speed = 28.0
				"eat", "help", "toilet", "shower": speed = 6.0
				_: speed = 15.0
		var rate := speed * 60.0 / maxf(real_seconds_per_game_hour, 0.001)
		var step_delta := remaining
		if not event.is_empty():
			var to_end := float(int(event.end) - int(s.minute)) - _carry
			step_delta = minf(remaining, maxf(0.0, to_end) / rate)
		if step_delta <= 0.0:
			break
		_carry += step_delta * rate
		remaining -= step_delta
		var elapsed := floori(_carry + 0.00000001)
		if elapsed > 0:
			_carry = maxf(0.0, _carry - float(elapsed))
			advance_minutes(elapsed)
	if autosave and _retry_after_seconds <= 0.0 and (_completed_since_save or (_since_save_seconds >= 12.0 and int(s.minute) > _last_save_minute)):
		if background_autosave and not _completed_since_save:
			_queue_checkpoint()
		else:
			save_game()

func is_working() -> bool:
	var work = s.career.get("work", {})
	return work is Dictionary and int(work.get("end", 0)) > int(s.minute)

func activity() -> Dictionary:
	if s.personal_action is Dictionary and int(s.personal_action.get("end", 0)) > int(s.minute):
		return s.personal_action
	if is_working():
		return s.career.work
	return {}

func is_busy() -> bool:
	return not activity().is_empty()

func advance_minutes(n: int, mode: String = "idle") -> void:
	var left := n
	while left > 0:
		var event := activity()
		var step := left
		var effective := mode
		if not event.is_empty():
			step = mini(left, int(event.end) - int(s.minute))
			if not s.personal_action.is_empty():
				effective = str(event.kind)
				if effective == "help":
					effective = "eat"
			else:
				effective = "work"
		if not event.is_empty() and int(s.minute) + step >= int(event.end):
			_completed_since_save = true
		_advance_slice(step, effective)
		left -= step

func _advance_slice(n: int, mode: String) -> void:
	var before := int(s.minute)
	var hours := float(n) / 60.0
	var energy_rate := -2.25
	var satiety_rate := -2.85
	match mode:
		"work", "edit", "record", "shoot", "freelance", "stream":
			energy_rate = -5.70
			satiety_rate = -3.50
		"sleep":
			energy_rate = 12.5
			satiety_rate = -1.65
		"rest":
			energy_rate = 6.00
			satiety_rate = -2.05
		"eat":
			energy_rate = -0.75
			satiety_rate = 0.0
	s.energy = clampf(float(s.energy) + hours * energy_rate, 0.0, 100.0)
	s.satiety = clampf(float(s.satiety) + hours * satiety_rate, 0.0, 100.0)
	# A visible comfort meter, never a work, health, or economic penalty.
	s.hygiene = clampf(float(s.hygiene) - hours * HYGIENE_LOSS_PER_HOUR, 0.0, 100.0)
	s.minute = before + n
	# A due shipment is removed and deposited exactly once, in the same snapshot.
	var pending: Array = []
	for row in s.deliveries:
		if int(row.due) <= int(s.minute):
			for id in row.items:
				s.fridge[id] = int(s.fridge.get(id, 0)) + int(row.items[id])
			_notice_at("Заказ №%d доставлен. Еда в холодильнике." % int(row.id), int(row.due))
			sound_event.emit("delivery")
		else:
			pending.append(row)
	s.deliveries = pending
	if not s.personal_action.is_empty() and int(s.personal_action.end) <= int(s.minute):
		var completed: Dictionary = s.personal_action
		s.personal_action = {}
		s.satiety = minf(100.0, float(s.satiety) + float(completed.get("nutrition", 0.0)))
		if completed.kind == "shower":
			s.hygiene = 100.0
			s.towel_mode = true
		notify(str(completed.get("done", "Действие завершено.")))
	if minute_hook.is_valid():
		minute_hook.call(before, int(s.minute), mode)

func _trim_front(rows: Array, cap: int) -> void:
	while rows.size() > cap:
		rows.pop_front()

func _notice_at(message: String, when: int) -> void:
	s.notices.append({"at":when, "text":message})
	_trim_front(s.notices, 120)

func notify(message: String, cue: String = "notify") -> void:
	_notice_at(message, int(s.minute))
	if not cue.is_empty():sound_event.emit(cue)

func _post(amount: int, label: String) -> void:
	s.cash = int(s.cash) + amount
	s.ledger.append({"at":int(s.minute), "amount":amount, "label":label, "balance":int(s.cash)})
	_trim_front(s.ledger, 240)

func owns_clothes(id:String) -> bool:
	if id=="aster":return true
	var owned:Variant=s.get("wardrobe",{}).get("owned",[])
	return id=="ivory" and owned is Array and id in owned

func buy_clothes(id:String) -> bool:
	# Atomic entitlement and ledger debit; no repeated charge or silent free unlock.
	if _portable_import_pending or not s.profile.get("created",false):
		return _no("Сначала создай персонажа.")
	if id not in ["aster","ivory"]:return _no("Вещь не найдена")
	if owns_clothes(id):return _no("Уже в шкафу")
	if int(s.cash)<IVORY_PRICE:return _no("Недостаточно денег.")
	finish_autosave()
	var previous:Dictionary=s.duplicate(true)
	WardrobeMigration.clean_state(s)
	if not spend(IVORY_PRICE,"Одежда · Айвори"):return false
	s.wardrobe.owned.append(id)
	_notice_at("Комплект «Айвори» добавлен в гардероб.",int(s.minute))
	if autosave and not save_game():
		s=previous
		return false
	sound_event.emit("purchase")
	last_error=""
	return true

func spend(amount: int, label: String) -> bool:
	if amount <= 0:
		return _no("Некорректная сумма.")
	if amount > int(s.cash):
		return _no("Недостаточно денег.")
	_post(-amount, label)
	last_error = ""
	return true

func credit(amount: int, label: String, audible: bool = true) -> bool:
	if amount <= 0 or int(s.cash) > 9000000000000 - amount:
		return _no("Некорректная сумма поступления.")
	_post(amount, label)
	if audible:sound_event.emit("money")
	last_error = ""
	return true

func _finish() -> bool:
	last_error = ""
	# If storage fills, keep live state and its failed-save diagnostic. Never
	# invite players to repeat a purchase already committed in this session.
	if autosave and s.profile.get("created", false):
		save_game()
	return true

# Phone messages are separate from the existing event feed and banking ledger.
func sms_update(own_subscribers: int) -> bool:
	if _portable_import_pending or not s.profile.get("created", false):return false
	# Check the authoritative career, not the phone's presentation data.
	var channel_name := str(s.career.get("name", "")).strip_edges()
	var actual := int(s.career.get("subscribers", 0)) if not channel_name.is_empty() else 0
	if not Messages57.refresh(s.sms, int(s.minute), mini(actual, own_subscribers)):return false
	return _sms_commit()

func sms_inbox() -> Array[Dictionary]:
	return Messages57.inbox(s.sms, int(s.minute))

func sms_thread(id: String) -> Dictionary:
	return Messages57.row(s.sms, id, int(s.minute))

func sms_unread_count() -> int:
	return Messages57.unread(s.sms)

func sms_mark_read(id: String) -> bool:
	if _portable_import_pending or not s.profile.get("created", false):return false
	if not Messages57.mark_read(s.sms, id):return false
	return _sms_commit()

func sms_pay(id: String, expected_sequence: int = -1) -> bool:
	if _portable_import_pending or not s.profile.get("created", false):
		return _no("Сейчас нельзя оплатить счёт.")
	if id not in Messages57.BILL_IDS or not s.sms.has(id):
		return _no("Счёт не найден.")
	var invoice: Dictionary = s.sms[id]
	if expected_sequence != -1 and expected_sequence != int(invoice.sequence):
		return _no("Счёт обновился. Открой его ещё раз.")
	if int(invoice.paid_at) >= 0:
		return _no("Этот счёт уже оплачен.")
	var tariff: Dictionary = Messages57.BILL[id]
	if not spend(int(tariff.amount), String(tariff.ledger)):
		return false
	# This and the ledger debit are saved in one snapshot, never separately.
	invoice.paid_at = int(s.minute)
	invoice.seen = true
	return _sms_commit()

func sms_reply(id: String, answer: String) -> bool:
	if _portable_import_pending or not s.profile.get("created", false):
		return _no("Сейчас нельзя ответить на сообщение.")
	if id != Messages57.INVITE_ID or not s.sms.has(id):
		return _no("Приглашение не найдено.")
	if answer not in ["accept", "pitch", "decline"]:
		return _no("Выбери один из вариантов ответа.")
	var message: Dictionary = s.sms[id]
	if not String(message.answer).is_empty():
		return _no("Ответ уже отправлен.")
	message.answer = answer
	message.seen = true
	return _sms_commit()

func _sms_commit() -> bool:
	_finish()
	sms_changed.emit()
	return true

func cart_price(cart: Dictionary) -> int:
	if cart.is_empty() or cart.size() > FOOD.size():
		return -1
	var total := 0
	for id in cart:
		var q = cart[id]
		if not FOOD.has(id) or (typeof(q) != TYPE_INT and typeof(q) != TYPE_FLOAT):
			return -1
		if not is_finite(float(q)) or q < 1 or q > 20 or float(q) != floor(float(q)):
			return -1
		total += int(FOOD[id].price) * int(q)
	return total

func order_food(cart: Dictionary) -> bool:
	var price := cart_price(cart)
	if price < 0:
		return _no("Добавь блюда: от 1 до 20 порций каждого.")
	if s.deliveries.size() >= 8:
		return _no("Дождись одной из восьми текущих доставок.")
	if not spend(price, "Заказ еды"):
		return false
	var eta := 0
	var purchased := {}
	for id in cart:
		eta = maxi(eta, int(FOOD[id].eta))
		purchased[id] = int(cart[id])
	s.last_order_id = int(s.last_order_id) + 1
	var due := int(s.minute) + eta
	s.deliveries.append({"id":int(s.last_order_id),"due":due,"items":purchased})
	notify("Заказ №%d принят, доставка к %s." % [int(s.last_order_id), format_clock(due)],"purchase")
	return _finish()

func eat(id: String) -> bool:
	if is_busy():
		return _no("Сначала заверши текущее действие.")
	if not FOOD.has(id) or int(s.fridge.get(id, 0)) <= 0:
		return _no("Этого блюда нет в холодильнике.")
	if float(s.satiety) >= 99.95:
		return _no("One уже сыта.")
	s.fridge[id] = int(s.fridge[id]) - 1
	if int(s.fridge[id]) == 0:
		s.fridge.erase(id)
	advance_minutes(12, "eat")
	s.satiety = minf(100.0, float(s.satiety) + float(FOOD[id].satiety))
	return _finish()

func can_emergency_meal() -> bool:
	if is_busy():
		return false
	if int(s.cash) >= int(FOOD.oats.price) or float(s.satiety) > 35.0:
		return false
	for value in s.fridge.values():
		if int(value) > 0:
			return false
	return s.deliveries.is_empty() and int(s.last_help_day) != day()

func emergency_meal() -> bool:
	if is_busy():
		return _no("Сначала заверши текущее действие.")
	if not can_emergency_meal():
		return _no("Бесплатный суп доступен раз в день, если денег на еду нет, холодильник пуст и сытость не выше 35.")
	s.last_help_day = day()
	advance_minutes(20, "eat")
	s.satiety = minf(100.0, float(s.satiety) + 38.0)
	notify("Соседка поделилась обедом. Деньги не списаны.")
	return _finish()

func sleep(hours: int) -> bool:
	if is_busy():
		return _no("Сначала заверши текущее действие.")
	if hours < 1 or hours > 12:
		return _no("Продолжительность сна: от 1 до 12 часов.")
	advance_minutes(hours * 60, "sleep")
	return _finish()

func rest(minutes: int) -> bool:
	if is_busy():
		return _no("Сначала заверши текущее действие.")
	if minutes < 10 or minutes > 180:
		return _no("Продолжительность отдыха: от 10 до 180 минут.")
	advance_minutes(minutes, "rest")
	return _finish()

func gear_price(id: String) -> int:
	if not GEAR.has(id):
		return 0
	var tier := int(s.gear.get(id, 0))
	if tier < 0 or tier + 1 >= GEAR[id].prices.size():
		return 0
	return int(GEAR[id].prices[tier + 1])

func buy_gear(id: String) -> bool:
	var price := gear_price(id)
	if price <= 0:
		return _no("Дальнейших улучшений нет.")
	var tier := int(s.gear.get(id, 0)) + 1
	var title := str(GEAR[id].tiers[tier])
	if not spend(price, "%s: %s" % [GEAR[id].name, title]):
		return false
	s.gear[id] = tier
	notify("Установлено: %s." % title,"purchase")
	return _finish()


## Interactive actions: the HUD can show accelerated time and animate One;
## all pending work survives a process kill and completes once, on game time.
func _begin_personal(kind: String, label: String, duration: int, reward: float, completed: String) -> bool:
	s.personal_action = {"kind":kind,"label":label,"start":int(s.minute),
		"end":int(s.minute)+duration,"nutrition":reward,"done":completed}
	return _finish()

func begin_sleep(hours: int) -> bool:
	if is_busy() or hours < 1 or hours > 12:
		return _no("Для сна выбери от 1 до 12 часов и заверши другое действие.")
	return _begin_personal("sleep", "Сон", hours * 60, 0.0, "One проснулась.")

func begin_rest(minutes: int) -> bool:
	if is_busy() or minutes < 10 or minutes > 180:
		return _no("Для отдыха выбери от 10 до 180 минут и заверши другое действие.")
	return _begin_personal("rest", "Отдых", minutes, 0.0, "Отдых завершён.")

func begin_meal(id: String) -> bool:
	if is_busy() or not FOOD.has(id) or int(s.fridge.get(id, 0)) <= 0 or float(s.satiety) >= 99.95:
		return _no("Сейчас нельзя начать приём этого блюда.")
	s.fridge[id] = int(s.fridge[id]) - 1
	if int(s.fridge[id]) == 0:
		s.fridge.erase(id)
	return _begin_personal("eat","Приём пищи",12,float(FOOD[id].satiety),"One поела: %s." % FOOD[id].name)

func begin_emergency_meal() -> bool:
	if not can_emergency_meal():
		return _no("Бесплатный суп недоступен: проверь остаток денег и еды.")
	s.last_help_day = day()
	return _begin_personal("help","Обед от соседки",20,38.0,"Соседка поделилась обедом.")

func begin_toilet() -> bool:
	if is_busy():
		return _no("Сначала заверши текущее действие.")
	return _begin_personal("toilet", "Туалет", PortableSave.HYGIENE_ACTION_MINUTES.toilet, 0.0, "One воспользовалась туалетом.")

func begin_shower() -> bool:
	if is_busy():
		return _no("Сначала заверши текущее действие.")
	return _begin_personal("shower", "Душ", PortableSave.HYGIENE_ACTION_MINUTES.shower, 0.0, "Гигиена восстановлена. One завернулась в полотенце.")

## Alternate snapshots. Only the older slot is replaced. Interrupted writes,
## truncated files and malformed payloads never replace the last valid save.
## Plain Godot Variant bytes (no object instantiation), preserving Color/Vector
## values used by legacy creator/wardrobe presets as well as exact money ints.
func _pack_snapshot(revision: int) -> PackedByteArray:
	return _encode_snapshot({"magic":SAVE_MAGIC,"version":SAVE_VERSION,"revision":revision,"carry":_carry,"state":s})

func _encode_snapshot(snapshot: Dictionary) -> PackedByteArray:
	var payload := var_to_bytes(snapshot)
	var hash_ctx := HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(payload)
	var out := hash_ctx.finish()
	out.append_array(payload)
	return out

func _valid_state(v: Variant) -> bool:
	if not v is Dictionary:
		return false
	for key in ["minute","cash","satiety","energy","gear","fridge","deliveries","ledger","notices","profile","career","wardrobe"]:
		if not v.has(key):
			return false
	if typeof(v.minute) != TYPE_INT or int(v.minute) < 0 or typeof(v.cash) != TYPE_INT or int(v.cash) < 0:
		return false
	for value in [v.satiety, v.energy]:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value)<0.0 or float(value)>100.0:
			return false
	for key in ["gear","fridge","profile","career","wardrobe"]:
		if not v[key] is Dictionary:
			return false
	if v.profile.has("economy63") and v.profile.economy63 not in ["career","sandbox"]:
		return false
	for flag in ["guide63","debut63"]:
		if v.profile.has(flag) and not v.profile[flag] is bool:return false
	if v.profile.has("deals63"):
		var deal:Variant=v.profile.deals63
		if not deal is Dictionary:return false
		for k in ["count","days","regulars"]:
			if not PortableSave.integer(deal.get(k),0):return false
	for key in ["deliveries","ledger","notices"]:
		if not v[key] is Array:
			return false
	for id in GEAR:
		# This item did not exist in pre-upgrade version-1 snapshots.
		if id == "tripod" and not v.gear.has(id):
			continue
		if typeof(v.gear.get(id)) != TYPE_INT or int(v.gear[id]) < 0 or int(v.gear[id]) >= GEAR[id].tiers.size():
			return false
	for id in v.fridge:
		if not FOOD.has(id) or typeof(v.fridge[id]) != TYPE_INT or int(v.fridge[id]) < 0:
			return false
	for row in v.deliveries:
		if not row is Dictionary or not row.has("due") or not row.has("id") or not row.get("items") is Dictionary:
			return false
		if cart_price(row.items) <= 0:
			return false
	return (PortableSave.hygiene_fields_are_valid(v)
		and PortableSave.personal_action_is_valid(v.get("personal_action", {}), int(v.minute))
		and Messages57.fields_are_valid(v.get("sms", {}), int(v.minute))
		and Donations57.fields_are_valid(v.get("donations", {}), int(v.minute))
		and Moderation57.fields_are_valid(v.get("moderation", {}), int(v.minute))
		and SocialPlatforms57.fields_are_valid(v.get("social", {}), int(v.minute)))

func _read_snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var length := f.get_length()
	if length < 36 or length > MAX_SAVE_BYTES:
		f.close()
		return {}
	var encoded := f.get_buffer(length)
	f.close()
	if encoded.size() != length:
		return {}
	return _decode_snapshot(encoded)

func _decode_snapshot(encoded: PackedByteArray) -> Dictionary:
	if encoded.size() < 36 or encoded.size() > MAX_SAVE_BYTES:
		return {}
	var claimed := encoded.slice(0,32)
	var body := encoded.slice(32)
	var hash_ctx := HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(body)
	if claimed != hash_ctx.finish():
		return {}
	var result = bytes_to_var(body)
	if not result is Dictionary or result.get("magic") != SAVE_MAGIC or result.get("version") != SAVE_VERSION:
		return {}
	if typeof(result.get("revision")) != TYPE_INT or int(result.revision) < 1 or not _valid_state(result.get("state")):
		return {}
	return result

func save_game() -> bool:
	finish_autosave()
	# The app can deliver background/close notifications before a scene reload.
	# Never let the pre-import model overwrite the successfully restored slot.
	if _portable_import_pending:return _no("Перезапусти игру, чтобы загрузить перенесённое сохранение.")
	# On storage failure retry on a timer, never in every render frame. Explicit
	# save_game() after the player frees space is still allowed immediately.
	_retry_after_seconds = 12.0
	if not _valid_state(s):
		return _no("Не удалось сохранить: данные игры некорректны.")
	var rev := _revision + 1
	var dest := save_path + (".b" if _loaded_slot == ".a" else ".a")
	var temp := dest + ".writing"
	var out := FileAccess.open(temp, FileAccess.WRITE)
	if out == null:
		return _no("Не удалось открыть файл сохранения. Проверь свободное место.")
	var encoded := _pack_snapshot(rev)
	if encoded.size() > MAX_SAVE_BYTES:
		out.close()
		return _no("Сохранение превышает допустимый размер.")
	out.store_buffer(encoded)
	out.flush()
	var io_error := out.get_error()
	out.close()
	if io_error != OK:
		return _no("Запись не завершена. Предыдущее сохранение не изменено.")
	# Check the actual temp file length; a full reread/hash per autosave can
	# stall slow Android storage. Full verification is mandatory on load.
	var peek := FileAccess.open(temp, FileAccess.READ)
	if peek == null or peek.get_length() != encoded.size():
		return _no("Не удалось подтвердить размер сохранения.")
	peek.close()
	var err := DirAccess.rename_absolute(temp, dest)
	if err != OK and FileAccess.file_exists(dest):
		# Some platforms will not replace a destination file. The OTHER slot
		# is still the newest valid generation, so removing this one is safe.
		if DirAccess.remove_absolute(dest) == OK:
			err = DirAccess.rename_absolute(temp, dest)
	if err != OK:
		return _no("Не удалось завершить сохранение. Предыдущий слот сохранён.")
	_revision = rev
	_loaded_slot = ".b" if dest.ends_with(".b") else ".a"
	_last_save_minute = int(s.minute)
	_since_save_seconds = 0.0
	_completed_since_save = false
	_retry_after_seconds = 0.0
	last_error = ""
	return true

func export_portable_save() -> Dictionary:
	if _portable_import_pending:
		return PortableSave.failure("Сначала перезапусти игру и загрузи перенесённое сохранение.")
	if not _valid_state(s) or not PortableSave.state_is_portable(s):
		return PortableSave.failure("Нет готового сохранения для переноса. Сначала создай персонажа.")
	return PortableSave.encode(_pack_snapshot(maxi(1,_revision)))

func _portable_snapshot(text: String) -> Dictionary:
	var result:=PortableSave.decode(text)
	if not result.ok:return result
	var snapshot:=_decode_snapshot(result.snapshot)
	if snapshot.is_empty() or not PortableSave.state_is_portable(snapshot.state) or not PortableSave.number(snapshot.get("carry"),0.,1.):
		return PortableSave.failure("Сохранение в коде повреждено или не поддерживается.")
	WardrobeMigration.clean_state(snapshot.state)
	return {"ok":true,"snapshot":snapshot}

func inspect_portable_save(text: String) -> Dictionary:
	var result:=_portable_snapshot(text)
	if not result.ok:return result
	var state:Dictionary=result.snapshot.state
	var appearance:Dictionary=state.profile.get("appearance",{})
	var name:=str(appearance.get("name",state.profile.get("name","One"))).replace("\n"," ").replace("\r"," ").strip_edges().substr(0,28)
	return {"ok":true,"message":"Сохранение готово к переносу.","preview":{
		"name":"One" if name.is_empty() else name,"day":floori(float(state.minute)/float(DAY_MINUTES))+1,
		"clock":format_clock(int(state.minute)),"cash":int(state.cash)}}

func import_portable_save(text: String, confirm_replace: bool=false) -> Dictionary:
	finish_autosave()
	if _portable_import_pending:return PortableSave.failure("Перенос уже выполнен. Перезапусти игру.")
	var result:=_portable_snapshot(text)
	if not result.ok:return result
	var path_a:=save_path+".a"
	var path_b:=save_path+".b"
	if not confirm_replace and (bool(s.profile.get("created",false)) or FileAccess.file_exists(path_a) or FileAccess.file_exists(path_b)):
		return {"ok":false,"needs_confirmation":true,"message":"Здесь уже есть карьера. Подтверди замену сохранения."}
	var a:=_read_snapshot(path_a)
	var b:=_read_snapshot(path_b)
	var saved_a := not a.is_empty()
	var saved_b := not b.is_empty()
	var latest_revision := maxi(int(a.get("revision",0)),int(b.get("revision",0)))
	if latest_revision>=9007199254740991:
		return PortableSave.failure("Нельзя безопасно заменить текущую ревизию сохранения.")
	var to_a := (saved_b and (not saved_a or int(b.revision)>int(a.revision))) or (not saved_a and not saved_b and not FileAccess.file_exists(path_a))
	var dest := path_a if to_a else path_b
	var incoming:Dictionary=result.snapshot
	incoming.revision=latest_revision+1
	var encoded:=_encode_snapshot(incoming)
	# Stage and verify the full new snapshot before an atomic replace of the
	# older slot. No delete-and-retry fallback: the last good slot is untouched.
	var temp:=dest+".portable-writing-"+str(Time.get_ticks_usec())
	var out:=FileAccess.open(temp,FileAccess.WRITE)
	if out==null:return PortableSave.failure("Не удалось создать файл переноса. Проверь свободное место.")
	out.store_buffer(encoded)
	out.flush()
	var status:=out.get_error()
	out.close()
	var verified:=_read_snapshot(temp) if status==OK else {}
	if verified.is_empty() or verified!=incoming or DirAccess.rename_absolute(temp,dest)!=OK:
		DirAccess.remove_absolute(temp)
		return PortableSave.failure("Не удалось завершить перенос. Предыдущее сохранение не изменено.")
	_portable_import_pending=true
	autosave=false
	return {"ok":true,"message":"Сохранение перенесено. Перезапусти игру, чтобы его открыть."}

## CLI bridge for user-held A/B backups only. Binary bytes use the existing
## checksum/schema checks. The converter never accesses another Android app.
func portable_backup_snapshot(encoded: PackedByteArray) -> Dictionary:
	var snapshot:=_decode_snapshot(encoded)
	if snapshot.is_empty() or not PortableSave.state_is_portable(snapshot.state) or not PortableSave.number(snapshot.get("carry"),0.,1.):
		return PortableSave.failure("Файл не является поддерживаемым сохранением Blogger Life.")
	return {"ok":true,"revision":snapshot.revision}

func portable_code_from_backup(encoded: PackedByteArray) -> Dictionary:
	var snapshot:=_decode_snapshot(encoded)
	if snapshot.is_empty() or not PortableSave.state_is_portable(snapshot.state) or not PortableSave.number(snapshot.get("carry"),0.,1.):
		return PortableSave.failure("Файл не является поддерживаемым сохранением Blogger Life.")
	if WardrobeMigration.clean_state(snapshot.state):
		return PortableSave.encode(_encode_snapshot(snapshot))
	return PortableSave.encode(encoded)

func load_game() -> bool:
	finish_autosave()
	var source:=save_path
	# The new slots are independent; never overwrite a №95/№56 checkpoint.
	# Old versions cannot silently remove a paid Ivory entitlement from №96.
	if source==IVORY_SAVE and not FileAccess.file_exists(source+".a") and not FileAccess.file_exists(source+".b"):
		source=ASTER_SAVE
	if source==ASTER_SAVE and not FileAccess.file_exists(source+".a") and not FileAccess.file_exists(source+".b"):
		source="user://atelier_life56"
	var a := _read_snapshot(source + ".a")
	var b := _read_snapshot(source + ".b")
	if a.is_empty() and b.is_empty():
		return _no("Сохранение не найдено или повреждено.")
	var newest := a
	_loaded_slot = ".a"
	if not b.is_empty() and (a.is_empty() or int(b.revision) > int(a.revision)):
		newest = b
		_loaded_slot = ".b"
	_revision = int(newest.revision)
	s = newest.state
	WardrobeMigration.clean_state(s)
	var defaults := _fresh_state()
	if not s.gear.has("tripod"):
		s.gear["tripod"] = 0
	for key in defaults:
		if not s.has(key):
			s[key] = defaults[key]
	s.hygiene = float(s.hygiene)
	_carry = clampf(float(newest.get("carry",0.0)),0.0,0.999999999)
	_last_save_minute = int(s.minute)
	_since_save_seconds = 0.0
	_completed_since_save = false
	_retry_after_seconds = 0.0
	last_error = ""
	return true
