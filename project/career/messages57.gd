extends RefCounted
## Compact, offline phone inbox. Only one live invoice per service and one
## collaboration invitation. Sender text and tariffs are authored game data.
const FIRST_MINUTE := 8 * 60
const DAY := 24 * 60
const BILL_PERIOD := 7 * DAY
const PAYMENT_WINDOW := 3 * DAY
const INVITE_THRESHOLD := 100_000
const MAX_MINUTE := 2_147_483_647
const INVITE_ID := "collab"
const BILL_IDS := ["internet", "electricity"]
const THREAD_ORDER := ["collab", "internet", "electricity"]
const BILL := {
	"internet": {"sender":"ДомСеть", "title":"Счёт за интернет", "service":"домашний интернет",
		"amount":120, "ledger":"Оплата интернета"},
	"electricity": {"sender":"ГородСвет", "title":"Счёт за электричество", "service":"электричество",
		"amount":80, "ledger":"Оплата электричества"},
}
const INVITE_SENDER := "Лера Кадр"
const INVITE_TEXT := "Привет, One! Поздравляю с сотней тысяч подписчиков. Хочу обсудить совместный влог в моём стиле. Если есть своя идея, напиши — с удовольствием её выслушаю."

static func _bill_at(minute: int, sequence: int) -> Dictionary:
	return {"received":minute, "sequence":sequence, "seen":false, "paid_at":-1}

static func _next_bill(previous: Dictionary) -> int:
	# Keep the ordinary weekly cadence for timely payments. If an old bill
	# survives past the billing date, resume a week after payment, never with
	# a backlog or a new invoice on the very same minute.
	var weekly := int(previous.received) + BILL_PERIOD
	return weekly if int(previous.paid_at) < weekly else int(previous.paid_at) + BILL_PERIOD

static func refresh(box: Dictionary, minute: int, own_subscribers: int) -> bool:
	if minute < FIRST_MINUTE or minute > MAX_MINUTE:return false
	var changed := false
	for id: String in BILL_IDS:
		if not box.has(id):
			# New careers get these at 08:00; pre-SMS careers get a
			# freshly dated first invoice, not surprise overdue bills.
			box[id] = _bill_at(minute, 1)
			changed = true
			continue
		var previous: Dictionary = box[id]
		if int(previous.paid_at) >= 0 and minute >= _next_bill(previous):
			if int(previous.sequence) < MAX_MINUTE:
				box[id] = _bill_at(minute, int(previous.sequence) + 1)
				changed = true
	if own_subscribers >= INVITE_THRESHOLD and not box.has(INVITE_ID):
		box[INVITE_ID] = {"received":minute, "seen":false, "answer":""}
		changed = true
	return changed

static func row(box: Dictionary, id: String, minute: int) -> Dictionary:
	if id not in THREAD_ORDER or not box.has(id):return {}
	var m: Dictionary = box[id]
	var received := int(m.received)
	if id == INVITE_ID:
		var answer := String(m.answer)
		var status := "pending"
		var reply_text := ""
		if answer == "accept":
			status = "accepted"
			reply_text = "Спасибо! Давай обсудим влог в твоём стиле."
		elif answer == "pitch":
			status = "pitched"
			reply_text = "Спасибо за приглашение! Хочу предложить свою идею для совместного ролика."
		elif answer == "decline":
			status = "declined"
			reply_text = "Спасибо за приглашение! Пока не готова."
		return {"id":id,"kind":"invite","sender":INVITE_SENDER,"title":"Приглашение к сотрудничеству",
			"preview":"Хочешь обсудить совместный ролик?" if reply_text.is_empty() else reply_text,
			"body":INVITE_TEXT,"received":received,"unread":not bool(m.seen),"status":status,
			"amount":0,"due":-1,"sequence":1,"paid_at":-1,"reply_text":reply_text}
	var tariff: Dictionary = BILL[id]
	var due := mini(received + PAYMENT_WINDOW, MAX_MINUTE)
	var paid := int(m.paid_at)
	var amount := int(tariff.amount)
	var status := "paid" if paid >= 0 else ("overdue" if minute > due else "pending")
	return {"id":id,"kind":"bill","sender":String(tariff.sender),"title":String(tariff.title),
		"preview":"Оплачено: %d ₽" % amount if paid >= 0 else "К оплате: %d ₽" % amount,
		"body":"Здравствуйте! Выставили счёт за %s: %d ₽. Его можно оплатить в приложении." % [tariff.service,amount],
		"received":received,"unread":not bool(m.seen),"status":status,"amount":amount,"due":due,
		"sequence":int(m.sequence),"paid_at":paid}

static func inbox(box: Dictionary, minute: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id: String in THREAD_ORDER:
		var item := row(box, id, minute)
		if not item.is_empty():list.append(item)
	list.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if a.received != b.received:return int(a.received) > int(b.received)
		return THREAD_ORDER.find(a.id) < THREAD_ORDER.find(b.id))
	return list

static func unread(box: Dictionary) -> int:
	var count := 0
	for id: String in THREAD_ORDER:
		if box.has(id) and not bool(box[id].seen):count += 1
	return count

static func mark_read(box: Dictionary, id: String) -> bool:
	if id not in THREAD_ORDER or not box.has(id) or bool(box[id].seen):return false
	box[id].seen = true
	return true

static func fields_are_valid(box: Variant, minute: int) -> bool:
	if not box is Dictionary or box.size() > THREAD_ORDER.size():return false
	for id in box:
		if not id is String or id not in THREAD_ORDER:return false
		var m: Variant = box[id]
		if not m is Dictionary or not m.get("seen") is bool:return false
		if not _integer(m.get("received"), FIRST_MINUTE, mini(minute, MAX_MINUTE)):return false
		if id == INVITE_ID:
			if m.size() != 3 or not m.get("answer") is String or m.answer not in ["", "accept", "pitch", "decline"]:return false
			if m.answer != "" and not m.seen:return false
			continue
		if m.size() != 4 or not _integer(m.get("sequence"), 1, MAX_MINUTE):return false
		var paid: Variant = m.get("paid_at")
		if not paid is int:return false
		if paid != -1 and (not _integer(paid, int(m.received), minute) or not m.seen):return false
	return true

static func _integer(value: Variant, low: int, high: int) -> bool:
	return value is int and value >= low and value <= high
