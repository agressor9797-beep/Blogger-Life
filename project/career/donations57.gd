extends RefCounted
## Fictional viewer tips only. No process clock, network, real bank or RNG.
## The scene adapter owns actual decisions, game time and an atomic transfer
## from this balance to the existing game ledger.
const DAY_MINUTES := 1440
const SLOT_MINUTES := 8
const MIN_LIVE_MINUTES := 10
const RECENT_MINUTES := 22
const MAX_NORMAL_STEP := 4
const HISTORY_CAP := 24
const MAX_AMOUNT := 9_000_000_000_000
const MAX_MINUTE := 2_147_483_647
const TIER_FOLLOWERS := [0, 10_000, 20_000]
const TIER_CAP := [30, 150, 260]
const EVENT_MIN := [4, 15, 25]
const EVENT_MAX := [12, 40, 70]
const CHANCE := [17, 34, 52]
const ACTIVITY_KEYS := ["answer","demo","challenge","decline","reply","donation_reply",
	"topic:chat","topic:setup","topic:challenge"]
const DONORS := ["ЧайНаСтоле","Кира_Вечер","ТихийГость","Лис в чате","Мила из Ленты",
	"КадрЗаКадром","Саша_Монтирует","ТочкаСвета","Марко_Кино","СоваНаКрыше","НочнойБалкон","Кешью"]
const NOTES := ["Спасибо за эфир!", "На чай перед монтажом.", "Уютно здесь сегодня.",
	"За то, что читаешь чат.", "На хороший свет!", "За показ процесса.", "Буду ждать следующий эфир."]
const FIRST_QUESTION := {"chat":"ideas","setup":"light","challenge":"next"}
const QUESTION_ORDER := ["ideas","light","next","editing","room","timing"]
const QUESTIONS := {
	"ideas":{"text":"Где ты ищешь идеи для роликов?", "options":[
		{"id":"life","text":"В обычных делах и маленьких историях."},
		{"id":"audience","text":"Читаю предложения зрителей и выбираю близкие мне темы."},
		{"id":"notes","text":"Записываю мысли, а потом возвращаюсь к списку."}]},
	"light":{"text":"Что важнее для уютного кадра: свет или фон?", "options":[
		{"id":"light","text":"Мягкий свет. Даже простой уголок с ним оживает."},
		{"id":"background","text":"Фон. Сначала убираю то, что отвлекает."},
		{"id":"balance","text":"Сначала пробую разные сочетания и смотрю на экран."}]},
	"next":{"text":"Какой челлендж попробуешь в следующий раз?", "options":[
		{"id":"single_take","text":"Снять короткий сюжет одним дублем."},
		{"id":"three_angles","text":"Показать одну вещь с трёх ракурсов."},
		{"id":"quiet","text":"Собрать историю без слов, только из кадров."}]},
	"editing":{"text":"С чего начинаешь монтаж?", "options":[
		{"id":"best","text":"Отбираю лучшие моменты, а потом ищу связки."},
		{"id":"story","text":"Сначала выстраиваю историю целиком."}]},
	"room":{"text":"Где в квартире тебе больше всего нравится снимать?", "options":[
		{"id":"desk","text":"За рабочим столом; там всё под рукой."},
		{"id":"window","text":"У окна: свет меняется, и кадры не повторяются."}]},
	"timing":{"text":"В какое время тебе удобнее выходить в эфир?", "options":[
		{"id":"morning","text":"Утром, пока дома совсем тихо."},
		{"id":"evening","text":"Вечером: люблю расслабленный разговор в конце дня."}]},
}

static func fresh() -> Dictionary:
	return {"schema":1,"balance":0,"received":0,"withdrawn":0,"sequence":0,
		"wallet_revision":0,"last_slot":-1,"earned_day":-1,"today":0,
		"activity_session":-1,"recent":{},"history":[]}

static func tier_for(followers: int) -> int:
	if followers>=TIER_FOLLOWERS[2]:return 2
	if followers>=TIER_FOLLOWERS[1]:return 1
	return 0

static func _calendar_day(minute: int) -> int:
	return floori(float(minute)/DAY_MINUTES)

static func _slot(minute: int) -> int:
	return floori(float(minute)/SLOT_MINUTES)

static func _today(box: Dictionary, minute: int) -> int:
	return int(box.get("today",0)) if int(box.get("earned_day",-1))==_calendar_day(minute) else 0

static func _init_box(box: Dictionary) -> void:
	if box.is_empty():box.merge(fresh())

static func _valid_minute(minute: int) -> bool:
	return minute>=0 and minute<=MAX_MINUTE

static func _deny(message: String) -> Dictionary:
	return {"ok":false,"message":message}

static func note_activity(box: Dictionary, session_started_at: int, now: int, key: String) -> bool:
	# The adapter passes an intention only after a real accepted action.
	# Starting/ending, a repeated identical intent and toggling the camera
	# cannot produce two different recent inputs.
	if not _valid_minute(now) or session_started_at<0 or session_started_at>now or key not in ACTIVITY_KEYS:return false
	_init_box(box)
	if int(box.activity_session)!=session_started_at:
		box.activity_session=session_started_at
		box.recent={}
	var last: int=int(box.recent.get(key,-1))
	if last>=0 and now-last<4:return false
	box.recent[key]=now
	return true

static func _recent_intents(box: Dictionary, session: int, now: int) -> int:
	if int(box.activity_session)!=session:return 0
	var count := 0
	for key: String in ACTIVITY_KEYS:
		var at:=int(box.recent.get(key,-1))
		if at>=session and at<=now and now-at<=RECENT_MINUTES:count+=1
	return count

static func _opportunity(slot: int,salt: int) -> int:
	# Fixed schedule keyed only by absolute game-time slot. Changing viewer
	# topic or reopening/reloading a broadcast never rerolls the same slot.
	return posmod(slot*73+floori(float(slot)/17.0)*19+salt*977,10_007)

static func _pick_question(topic: String,first: bool,slot: int) -> String:
	if first:return String(FIRST_QUESTION.get(topic,"ideas"))
	if _opportunity(slot,4)%3!=0:return ""
	if _opportunity(slot,5)%2==0:return String(FIRST_QUESTION.get(topic,"ideas"))
	return String(QUESTION_ORDER[_opportunity(slot,6)%QUESTION_ORDER.size()])

static func refresh(box: Dictionary, now: int, ctx: Dictionary) -> Dictionary:
	## Expects the authoritative Efir follower tier, live session time, and
	## before/after game minutes. Missed intervals are never backfilled.
	if not _valid_minute(now):return {}
	var session: Variant=ctx.get("session",-1)
	if not _int(session,0,now):return {}
	_init_box(box)
	var slot:=_slot(now)
	if slot<=int(box.last_slot):return {}
	var previous: Variant=ctx.get("previous_minute",-1)
	if not _int(previous,0,now) or _slot(int(previous))>=slot:return {}
	# This occurrence is final even when its gate rejects the interval. A
	# large skip cannot be followed by a small call to replay its last slot.
	box.last_slot=slot
	var allowed: Variant=ctx.get("eligible",false)
	if not allowed is bool or not allowed or now-int(previous)>MAX_NORMAL_STEP:return {}
	if now-int(session)<MIN_LIVE_MINUTES or _recent_intents(box,int(session),now)<2:return {}
	var followers: Variant=ctx.get("followers",0)
	var viewers: Variant=ctx.get("viewers",0)
	var topic_value: Variant=ctx.get("topic","chat")
	if not _int(followers) or not _int(viewers):return {}
	var topic: String=String(topic_value) if topic_value is String else "chat"
	var tier:=tier_for(int(followers))
	var before_today:=_today(box,now)
	var allowance:=int(TIER_CAP[tier])-before_today
	if allowance<=0 or int(box.received)>=MAX_AMOUNT:return {}
	var first:=int(box.sequence)==0
	# The first qualified tip teaches the flow. Later gifts may miss, and
	# crowd size adds a small bonus without changing the follower tier.
	if not first:
		var crowd:=mini(8,floori(sqrt(float(viewers))/6.0))
		if _opportunity(slot,1)%100>=int(CHANCE[tier])+crowd:return {}
	var amount_tier:=0 if first else tier
	var minimum: int=EVENT_MIN[amount_tier]
	var maximum: int=EVENT_MAX[amount_tier]
	var amount:=mini(mini(allowance,MAX_AMOUNT-int(box.received)),minimum+_opportunity(slot,2)%(maximum-minimum+1))
	if amount<=0:return {}
	var next_id:=int(box.sequence)+1
	var record:={"id":next_id,"at":now,"session":int(session),"donor":String(DONORS[_opportunity(slot,3)%DONORS.size()]),
		"amount":amount,"note":String(NOTES[_opportunity(slot,7)%NOTES.size()]),
		"question_id":_pick_question(topic,first,slot),"answer":"","answered_at":-1}
	box.sequence=next_id
	box.received=int(box.received)+amount
	box.balance=int(box.balance)+amount
	box.earned_day=_calendar_day(now)
	box.today=before_today+amount
	box.wallet_revision=int(box.wallet_revision)+1
	var history: Array=box.history
	history.append(record)
	if history.size()>HISTORY_CAP:history.pop_front()
	return _row(record)

static func _option(q: Dictionary, id: String) -> Dictionary:
	for item: Dictionary in q.get("options",[]):
		if item.id==id:return item
	return {}

static func _row(record: Dictionary) -> Dictionary:
	var question: Dictionary=QUESTIONS.get(record.question_id,{})
	var options: Array=question.get("options",[]).duplicate(true)
	var response:=_option(question,String(record.answer))
	var status: String="gift" if question.is_empty() else ("pending" if response.is_empty() else "answered")
	return {"id":int(record.id),"at":int(record.at),"session":int(record.session),"donor":String(record.donor),"amount":int(record.amount),
		"note":String(record.note),"question":String(question.get("text","")),"options":options,
		"answer":String(record.answer),"answered_at":int(record.answered_at),"reply_text":String(response.get("text","")),
		"status":status}

static func snapshot(box: Dictionary, followers: int, now: int) -> Dictionary:
	var safe_followers:=clampi(followers,0,MAX_AMOUNT)
	var tier:=tier_for(safe_followers)
	var rows: Array[Dictionary]=[]
	var pending:=0
	var history: Array=box.get("history",[])
	for i in range(history.size()-1,-1,-1):
		var row:=_row(history[i])
		rows.append(row)
		if row.status=="pending":pending+=1
	return {"balance":int(box.get("balance",0)),"received":int(box.get("received",0)),
		"withdrawn":int(box.get("withdrawn",0)),"wallet_revision":int(box.get("wallet_revision",0)),
		"followers":safe_followers,"tier":tier,"tier_floor":int(TIER_FOLLOWERS[tier]),
		"next_threshold":int(TIER_FOLLOWERS[tier+1]) if tier<2 else -1,
		"today":_today(box,now),"day_cap":int(TIER_CAP[tier]),"history":rows,"pending_questions":pending}

static func answer(box: Dictionary,id: int,option_id: String,now: int) -> Dictionary:
	if id<=0 or not _valid_minute(now):return _deny("Донат не найден.")
	for record: Dictionary in box.get("history",[]):
		if int(record.id)!=id:continue
		if now<int(record.at):return _deny("Этот донат ещё не получен.")
		if String(record.answer)!="":return _deny("Ответ на этот вопрос уже отправлен.")
		var question: Dictionary=QUESTIONS.get(record.question_id,{})
		if question.is_empty():return _deny("К этому донату нет вопроса.")
		var choice:=_option(question,option_id)
		if choice.is_empty():return _deny("Выбери один из предложенных ответов.")
		record.answer=option_id
		record.answered_at=now
		return {"ok":true,"message":"Ответ сохранён.","reply_text":String(choice.text),"id":id,"session":int(record.session)}
	return _deny("Донат не найден.")

static func withdraw(box: Dictionary,amount: int=-1,expected_wallet_rev: int=-1) -> Dictionary:
	# Only reserve and remove fictional wallet funds. The Game adapter
	# credits the bank and checkpoints both balances in one transaction.
	var balance:=int(box.get("balance",0))
	if expected_wallet_rev!=-1 and expected_wallet_rev!=int(box.get("wallet_revision",0)):
		return _deny("Баланс изменился. Открой кошелёк ещё раз.")
	if balance<=0:return _deny("Донатный кошелёк пуст.")
	var selected:=balance if amount==-1 else amount
	if selected<=0 or selected>balance:return _deny("Выбери сумму не больше остатка кошелька.")
	box.balance=balance-selected
	box.withdrawn=int(box.withdrawn)+selected
	box.wallet_revision=int(box.wallet_revision)+1
	return {"ok":true,"rub":selected,"message":"К переводу: %d ₽." % selected,"ledger":"Донаты · перевод в банк"}

static func _int(value: Variant,low: int=0,high: int=MAX_AMOUNT) -> bool:
	return value is int and value>=low and value<=high

static func _str(value: Variant,limit: int) -> bool:
	return value is String and value.length()<=limit

static func fields_are_valid(raw: Variant,minute: int) -> bool:
	## New state is optional in pre-donation portable version 1 saves.
	if not raw is Dictionary:return false
	if raw.is_empty():return true
	if raw.size()!=12 or not _valid_minute(minute) or not _int(raw.get("schema"),1,1):return false
	for key in ["balance","received","withdrawn","sequence","wallet_revision"]:
		if not _int(raw.get(key)):return false
	if raw.withdrawn>raw.received or int(raw.received)-int(raw.withdrawn)!=int(raw.balance) or raw.wallet_revision<raw.sequence:return false
	if not _int(raw.get("last_slot"),-1,_slot(minute)) or not _int(raw.get("earned_day"),-1,_calendar_day(minute)):return false
	if not _int(raw.get("today"),0,260) or not _int(raw.get("activity_session"),-1,minute):return false
	var recent: Variant=raw.get("recent")
	if not recent is Dictionary or recent.size()>ACTIVITY_KEYS.size():return false
	if int(raw.activity_session)<0 and not recent.is_empty():return false
	for key in recent:
		if not key is String or key not in ACTIVITY_KEYS or not _int(recent[key],int(raw.activity_session),minute):return false
	var history: Variant=raw.get("history")
	if not history is Array or history.size()>HISTORY_CAP:return false
	if int(raw.sequence)==0:
		return history.is_empty() and int(raw.received)==0 and int(raw.earned_day)==-1 and int(raw.today)==0
	if history.is_empty() or int(raw.earned_day)<0:return false
	var previous_id := 0
	var previous_minute := 0
	var visible_amount := 0
	var earned_today := 0
	for row in history:
		if not row is Dictionary or row.size()!=9:return false
		if not _int(row.get("id"),previous_id+1,int(raw.sequence)) or not _int(row.get("at"),previous_minute,minute):return false
		if not _int(row.get("session"),0,int(row.at)-MIN_LIVE_MINUTES):return false
		if _slot(int(row.at))>int(raw.last_slot) or _calendar_day(int(row.at))>int(raw.earned_day):return false
		if not _str(row.get("donor"),64) or not _str(row.get("note"),140) or not _int(row.get("amount"),1,70):return false
		if not _str(row.get("question_id"),32) or not _str(row.get("answer"),32):return false
		if row.question_id!="" and not QUESTIONS.has(row.question_id):return false
		var answered: Variant=row.get("answered_at")
		if not answered is int:return false
		if row.answer=="":
			if answered!=-1:return false
		else:
			if row.question_id=="" or _option(QUESTIONS[row.question_id],row.answer).is_empty() or not _int(answered,int(row.at),minute):return false
		previous_id=int(row.id)
		previous_minute=int(row.at)
		visible_amount+=int(row.amount)
		if _calendar_day(int(row.at))==int(raw.earned_day):earned_today+=int(row.amount)
	return previous_id==int(raw.sequence) and visible_amount<=int(raw.received) and earned_today==int(raw.today)
