extends RefCounted
## Extra offers use the same in-game clock, work and payment as ordinary jobs.
## The board is derived; skipping a window adds nothing to the save.
const SLOTS := [
	["rush-morning", ["Тизер к открытию кофейни", "Анонс утренней ярмарки", "Клип к открытию книжного"], 1, 108, 365, 480, 720],
	["rush-evening", ["Подборка к вечерней премьере", "Монтаж к прямому эфиру", "Трейлер к вечернему показу"], 2, 168, 590, 900, 1200],
]

static func offers(now: int, level: int, pace: float, claims: Array, current_id: String, busy: bool) -> Array:
	var day := floori(float(now)/1440.)
	var result: Array = []
	for i in SLOTS.size():
		var slot: Array = SLOTS[i]
		var variant := (day+i)%3
		var id := "%d:%s" % [day,slot[0]]
		var length := maxi(28,ceili(float(slot[3])/pace))
		var open_at := day*1440+int(slot[5])
		var deadline := day*1440+int(slot[6])
		var done := id in claims or id==current_id
		var status := "open"
		if done:status="done"
		elif now<open_at:status="upcoming"
		elif now>=deadline:status="expired"
		elif level<int(slot[2]):status="level"
		elif now+length>deadline:status="late"
		elif busy:status="busy"
		result.append({"id":id,"name":slot[1][variant],"level":int(slot[2]),"minutes":length,
			"pay":int(slot[4])+variant*10,"description":"Повышенная оплата за сдачу к сроку.",
			"energy_cost":ceili(float(length)*5.70/60.0),"available":status=="open","done":done,
			"rush":true,"opens_at":open_at,"deadline":deadline,"finish_at":now+length,"status":status})
	return result
