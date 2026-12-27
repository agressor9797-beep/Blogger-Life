extends RefCounted
## Offline Efir moderation. Authored fictional abuse is a different event
## type; neither player text nor criticism from the ordinary chat is scanned.
## The Game adapter owns the paid hire and checkpoints the debit and term together.
const FEE := 140
const TERM_MINUTES := 7 * 1440
const SLOT_MINUTES := 10
const MIN_LIVE_MINUTES := 4
const NORMAL_DELTA := 4
const HISTORY_CAP := 24
const MAX_MINUTE := 2_147_483_647
const MAX_COUNTER := 9_000_000_000_000
const CHANCE := [21, 33, 48]
const NICK_ORDER := ["thorn","pixel","noise","fog","grumble","dust","late","angle","echo","glitch","shade","tempo"]
const NICKNAMES := {"thorn":"КолючийКадр","pixel":"ХолодныйПиксель","noise":"ШумныйГость",
	"fog":"ТуманныйСтол","grumble":"ВорчунКадра","dust":"ПыльныйЭкран","late":"ПозднийЗритель",
	"angle":"СбитыйФокус","echo":"ХриплоеЭхо","glitch":"ГлючныйГость","shade":"ТусклыйСвет","tempo":"КривойТемп"}
const LINES := [
	"Ты вообще умеешь что-нибудь показывать?",
	"Выключай эфир, у тебя ничего не получается.",
	"Даже простую мысль нормально объяснить не можешь.",
	"У тебя каждый ответ мимо, зачем ты вообще читаешь чат?",
	"Ты только делаешь вид, что слушаешь зрителей.",
	"Сколько можно притворяться, что тебе есть что сказать?",
	"Ты ведёшь себя так, будто зрители тебе что-то должны.",
	"У тебя любая идея превращается в пустую болтовню.",
	"Хватит корчить из себя эксперта.",
	"У тебя никакой эфир не выходит.",
]

static func fresh() -> Dictionary:
	return {"schema":1,"rev":0,"sequence":0,"last_slot":-1,"staff":{},
		"auto_count":0,"blocked":{},"auto_blocked":{},"events":[]}

static func _integer(value: Variant, low: int = 0, high: int = MAX_COUNTER) -> bool:
	return value is int and value>=low and value<=high

static func _time(value: int) -> bool:
	return value>=0 and value<=MAX_MINUTE

static func _slot(now: int) -> int:
	return floori(float(now)/SLOT_MINUTES)

static func _init_state(box: Dictionary) -> void:
	if box.is_empty():box.merge(fresh())

static func _staff(box: Dictionary) -> Dictionary:
	return box.get("staff",{})

static func _active(staff: Dictionary, now: int) -> bool:
	return not staff.is_empty() and not bool(staff.expired) and now>=int(staff.started) and now<int(staff.until)

static func _expire(box: Dictionary, now: int) -> void:
	var staff:=_staff(box)
	if not staff.is_empty() and not bool(staff.expired) and now>=int(staff.until):
		staff.expired=true
		box.auto_blocked.clear()
		box.rev=int(box.rev)+1

static func _tier(followers: int) -> int:
	if followers>=20_000:return 2
	if followers>=10_000:return 1
	return 0

static func _schedule(slot: int,salt: int) -> int:
	# Absolute game-time slots, not wall time, process RNG, session ID or
	# viewer input. Reopening/reloading the same slot cannot try another roll.
	return posmod(slot*149+floori(float(slot)/9.0)*37+211+salt*953,997)

static func _deny(message: String) -> Dictionary:
	return {"ok":false,"message":message}

static func _event_view(row: Dictionary) -> Dictionary:
	var nick:=String(row.nick_id)
	var id:=int(row.id)
	return {"id":id,"offense_id":id,"moderation_id":id,"session":int(row.session),"at":int(row.at),
		"kind":"offensive","nick_id":nick,"author":String(NICKNAMES[nick]),
		"text":String(LINES[int(row.line)]),"status":String(row.status)}

static func _automatic(box: Dictionary, row: Dictionary, now: int) -> void:
	var nick:=String(row.nick_id)
	row.status="auto"
	if not box.auto_blocked.has(nick):box.auto_blocked[nick]=now
	box.auto_count=int(box.auto_count)+1
	box.staff.count=int(box.staff.count)+1

static func advance(box: Dictionary, now: int, ctx: Dictionary) -> Dictionary:
	## Pass the completed Life clock interval. Empty context is sufficient
	## for expiry cleanup even when no stream is open.
	if not _time(now):return {}
	_init_state(box)
	_expire(box,now)
	var session: Variant=ctx.get("session",-1)
	var previous: Variant=ctx.get("previous_minute",-1)
	if not _integer(session,0,now) or not _integer(previous,0,now):return {}
	var slot:=_slot(now)
	if slot<=int(box.last_slot) or _slot(int(previous))>=slot:return {}
	# No history backfill. This slot cannot be replayed as a series of
	# small ticks after the user just skipped over it.
	box.last_slot=slot
	var allowed: Variant=ctx.get("eligible",false)
	var followers: Variant=ctx.get("followers",0)
	if not allowed is bool or not allowed or not _integer(followers):return {}
	if now-int(previous)>NORMAL_DELTA or now-int(session)<MIN_LIVE_MINUTES:return {}
	if _schedule(slot,0)%100>=int(CHANCE[_tier(int(followers))]):return {}
	var nick:=String(NICK_ORDER[_schedule(slot,1)%NICK_ORDER.size()])
	if box.blocked.has(nick) or box.auto_blocked.has(nick):return {}
	var row: Dictionary={"id":int(box.sequence)+1,"session":int(session),"at":now,"nick_id":nick,
		"line":_schedule(slot,2)%LINES.size(),"status":"visible"}
	box.sequence=row.id
	if _active(box.staff,now):_automatic(box,row,now)
	var history: Array=box.events
	history.append(row)
	if history.size()>HISTORY_CAP:history.pop_front()
	box.rev=int(box.rev)+1
	return _event_view(row)

static func view_events(box: Dictionary, session: int, now: int) -> Array[Dictionary]:
	var lines: Array[Dictionary]=[]
	if session<0 or session>now:return lines
	var blocked: Dictionary=box.get("blocked",{})
	for row: Dictionary in box.get("events",[]):
		if int(row.session)==session and int(row.at)<=now and row.status=="visible" and not blocked.has(row.nick_id):
			lines.append(_event_view(row))
	return lines

static func _names(entries: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	for nick: String in NICK_ORDER:
		if entries.has(nick):
			result.append({"id":nick,"nick_id":nick,"author":String(NICKNAMES[nick]),"at":int(entries[nick])})
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if a.at!=b.at:return int(a.at)>int(b.at)
		return String(a.nick_id)<String(b.nick_id))
	return result

static func snapshot(box: Dictionary, now: int) -> Dictionary:
	var staff:=_staff(box)
	var active:=_active(staff,now)
	var until:=int(staff.get("until",-1))
	return {"active":active,"started":int(staff.get("started",-1)),"until":until,
		"remaining":maxi(0,until-now) if active else 0,"fee":FEE,"revision":int(box.get("rev",0)),
		"blocked":_names(box.get("blocked",{})),"auto_blocked":_names(box.get("auto_blocked",{})) if active else [],
		"auto_count":int(box.get("auto_count",0)),"term_count":int(staff.get("count",0))}

static func block(box: Dictionary,event_id: int,active_session: int,now: int) -> Dictionary:
	if not _time(now) or event_id<=0 or active_session<0 or active_session>now:return _deny("Сообщение уже недоступно.")
	for row: Dictionary in box.get("events",[]):
		if int(row.id)!=event_id:continue
		if int(row.session)!=active_session or int(row.at)>now or row.status!="visible":
			return _deny("Это сообщение уже удалено или не относится к открытому эфиру.")
		var nick:=String(row.nick_id)
		if box.blocked.has(nick):return _deny("Этот зритель уже заблокирован.")
		box.blocked[nick]=now
		# Removing one abusive viewer clears all their existing visible
		# authored insults. Unblocking applies only to future messages.
		for event: Dictionary in box.events:
			if event.nick_id==nick and event.status=="visible":
				event.status="blocked"
		box.rev=int(box.rev)+1
		return {"ok":true,"message":"%s теперь в чёрном списке." % NICKNAMES[nick],"nick_id":nick}
	return _deny("Сообщение уже вышло из истории чата.")

static func unblock(box: Dictionary,nick_id: String,now: int) -> Dictionary:
	if not _time(now) or not NICKNAMES.has(nick_id) or not box.get("blocked",{}).has(nick_id):
		return _deny("Такого зрителя нет в ручном чёрном списке.")
	box.blocked.erase(nick_id)
	box.rev=int(box.rev)+1
	return {"ok":true,"message":"Блокировка зрителя «%s» снята." % NICKNAMES[nick_id],"nick_id":nick_id}

static func hire(box: Dictionary,now: int,expected_until: int = -1) -> Dictionary:
	if not _time(now) or now>MAX_MINUTE-TERM_MINUTES:return _deny("Нельзя выставить срок работы модератора.")
	var previous:=_staff(box)
	if expected_until!=-1 and int(previous.get("until",-1))!=expected_until:
		return _deny("Срок модерации изменился. Открой приложение ещё раз.")
	if _active(previous,now):
		return _deny("Модератор ещё работает. Новый срок можно нанять после окончания.")
	_init_state(box)
	_expire(box,now)
	box.staff={"started":now,"until":now+TERM_MINUTES,"count":0,"expired":false}
	# A fresh moderator also cleans up still-visible abusive rows. Their
	# removal is durable; the temporary nick mutes are not.
	for row: Dictionary in box.events:
		if row.status=="visible":
			_automatic(box,row,now)
	box.rev=int(box.rev)+1
	return {"ok":true,"cost":FEE,"until":now+TERM_MINUTES,"message":"Модератор нанят на 7 игровых дней."}

static func _valid_nicks(entries: Variant, low: int, high: int) -> bool:
	if not entries is Dictionary or entries.size()>NICK_ORDER.size():return false
	for nick in entries:
		if not nick is String or not NICKNAMES.has(nick) or not _integer(entries[nick],low,high):return false
	return true

static func fields_are_valid(raw: Variant, minute: int) -> bool:
	if not raw is Dictionary:return false
	if raw.is_empty():return true
	if raw.size()!=9 or not _time(minute) or not _integer(raw.get("schema"),1,1):return false
	for k in ["rev","sequence","auto_count"]:
		if not _integer(raw.get(k)):return false
	if int(raw.rev)<int(raw.sequence) or int(raw.auto_count)>int(raw.sequence):return false
	if not _integer(raw.get("last_slot"),-1,_slot(minute)):return false
	if not _valid_nicks(raw.get("blocked"),0,minute):return false
	var staff: Variant=raw.get("staff")
	if not staff is Dictionary:return false
	if staff.is_empty():
		if not _valid_nicks(raw.get("auto_blocked"),0,minute) or not raw.auto_blocked.is_empty() or int(raw.auto_count)!=0:return false
	else:
		if staff.size()!=4 or not staff.get("expired") is bool:return false
		if not _integer(staff.get("started"),0,minute) or not _integer(staff.get("until"),int(staff.started)+TERM_MINUTES,int(staff.started)+TERM_MINUTES):return false
		if int(staff.until)>MAX_MINUTE or not _integer(staff.get("count"),0,int(raw.auto_count)):return false
		if not _valid_nicks(raw.get("auto_blocked"),int(staff.started),mini(minute,int(staff.until)-1)):return false
		if raw.auto_blocked.size()>int(staff.count):return false
		if staff.expired and (minute<int(staff.until) or not raw.auto_blocked.is_empty()):return false
	var rows: Variant=raw.get("events")
	if not rows is Array or rows.size()>HISTORY_CAP:return false
	if int(raw.sequence)==0:return rows.is_empty()
	if rows.is_empty():return false
	var last_id:=0
	var last_at:=0
	var auto_in_tail:=0
	for row in rows:
		if not row is Dictionary or row.size()!=6:return false
		if not _integer(row.get("id"),last_id+1,int(raw.sequence)) or not _integer(row.get("at"),last_at,minute):return false
		if not _integer(row.get("session"),0,int(row.at)-MIN_LIVE_MINUTES) or _slot(int(row.at))>int(raw.last_slot):return false
		if not row.get("nick_id") is String or not NICKNAMES.has(row.nick_id):return false
		if not _integer(row.get("line"),0,LINES.size()-1):return false
		if not row.get("status") is String or row.status not in ["visible","auto","blocked"]:return false
		if row.status=="visible" and raw.blocked.has(row.nick_id):return false
		if row.status=="auto":auto_in_tail+=1
		last_id=int(row.id)
		last_at=int(row.at)
	return last_id==int(raw.sequence) and auto_in_tail<=int(raw.auto_count)
