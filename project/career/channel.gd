extends RefCounted
## Offline editorial desk. All mutable data belongs to a single life snapshot; no system clock,
## asynchronous callbacks, or RNG state can duplicate a payout after an interrupted session.
const AUDIENCE := preload("res://career/audience.gd")
const LIVE_AUDIENCE := preload("res://career/live_audience.gd")
const TOPIC_NAMES = {
	"games":"Игры", "talk":"Разговорные видео", "reviews":"Обзоры",
	"react":"Реакции", "vlog":"Повседневные влоги"
}
const IDEAS = {
	"games":[["backlog","Стоит ли возвращаться в любимую игру?"],["challenge","Один вечер на сложное испытание"],["tips","Три находки для новичка"]],
	"talk":[["habit","Привычка, которая освободила мой вечер"],["start","Как начать, когда нет опыта"],["questions","Честные ответы на неудобные вопросы"]],
	"reviews":[["budget","Недорогая вещь после недели использования"],["compare","Бюджетная или дорогая: сравниваю вслепую"],["desk","Что на самом деле нужно на рабочем столе"]],
	"react":[["trend","Проверяю популярный совет на себе"],["debate","Разбираю две противоположные точки зрения"],["trailer","Первое впечатление от громкой премьеры"]],
	"vlog":[["morning","Спокойное утро в моей квартире"],["shoot","Как выглядит съёмочный день изнутри"],["week","Неделя маленьких перемен"]]
}
const COVER_STYLES = [
	{"id":"mint","name":"Мятный минимализм","color":"76cdb5"},
	{"id":"sun","name":"Тёплый свет","color":"e8a678"},
	{"id":"night","name":"После заката","color":"998cdc"}
]
const TASKS = [
	["clip",["Вертикальный клип для кафе","Тизер мастерской","Анонс книжного клуба"],1,82,195],
	["interview",["Склейка короткого интервью","Сборка семейного репортажа","Визитка начинающей группы"],1,122,280],
	["story",["История для небольшого бренда","Дневник музыкальной студии","Закулисье локального фестиваля"],2,160,410],
	["lecture",["Многокамерная лекция","Выступление с двумя камерами","Подкаст с видеовставками"],4,224,675],
	["campaign",["Проморолик с графикой","Короткий фильм о мастерской","Пробный эпизод веб-сериала"],7,300,1040]
]
const SKILLS = {"editing":"Монтаж","charisma":"Харизма","camera":"Операторское мастерство"}
const CAPTURE_GEAR := preload("res://career/capture_gear.gd")
const RushBoard = preload("res://career/rush_jobs.gd")
const VLOG_FOCUS_NAMES := {"desk":"Показать рабочий стол","presenter":"Остаться в кадре"}
const STAGES = ["prepare","record","edit"]
const STAGE_NAMES = {"prepare":"Подготовка","record":"Запись","edit":"Монтаж"}
const COMMENT_TEXTS = {
	"games":["Этой детали я раньше не замечала!","Хочется увидеть продолжение испытания.","Про начало игры очень знакомо."],
	"talk":["Спасибо за спокойный разговор.","А у меня было немного иначе.","Понравился пример из жизни."],
	"reviews":["Теперь понятнее, чем они отличаются.","Интересно проверить через месяц.","Хорошо видно детали."],
	"react":["У меня первое впечатление было другим.","Классно, что проверила сама.","Хочу ещё такой разбор."],
	"vlog":["Очень уютный выпуск.","Обожаю такое тихое утро.","Любопытно увидеть подготовку к съёмкам."]
}
var life
func _init(shared_life = null):
	life = shared_life
	if life != null:
		_ensure()

func _ensure() -> Dictionary:
	if not life.s.get("career",null) is Dictionary:
		life.s["career"] = {}
	var c:Dictionary = life.s["career"]
	if not c.has("schema"):
		c.merge({"schema":1,"name":"","draft":{},"work":{},"publications":[],
			"skills":{"editing":0,"charisma":0,"camera":0},"job_claims":[],
			"last_stats":-1,"seq":0,"subscribers":0,"views":0,"likes":0,"comments":0,"income":0},false)
	return c

func _ok(message:String) -> Dictionary:
	return {"ok":true,"message":message}

func _no(message:String) -> Dictionary:
	return {"ok":false,"message":message}

func _commit(message:String) -> Dictionary:
	if life.autosave and life.s.profile.get("created",false) and not life.save_game():
		return {"ok":true,"saved":false,"message":message+" "+life.last_error}
	return _ok(message)

func _now() -> int:
	return int(life.s.get("minute",480))

func _day() -> int:
	return floori(float(_now())/1440.0)

func _gear(id:String) -> int:
	return clampi(int(life.s.get("gear",{}).get(id,0)),0,3)

func _condition() -> float:
	return clampf(float(life.condition_factor()),0.4,1.0)

func _computer_power() -> float:
	return 1.0 + _gear("cpu")*0.17 + _gear("gpu")*0.13 + _gear("ram")*0.095 + _gear("disk")*0.085

func _typed_words(raw:String, maximum:int) -> String:
	var name_clean := raw.replace("\n"," ").replace("\r"," ").replace("\t"," ").strip_edges()
	for ch in name_clean:
		if ch.unicode_at(0) < 32:
			return ""
	return name_clean if name_clean.length() <= maximum else ""

func _seed(unit:String) -> int:
	# Positive integer deterministic across exports, platforms and app restarts.
	var n:int = 17
	for byte in unit.to_utf8_buffer():
		n = (n*131+int(byte))%2147483629
	return n

func _interest(topic_id:String) -> int:
	var p:float = float(_seed(topic_id)%1000)/1000.0
	return clampi(roundi(64.0+19.0*sin((float(_day())*0.37+p)*TAU)+10.0*sin((float(_day())*0.13+p*2.7)*TAU)),30,96)

func topics() -> Array:
	var result:Array = []
	var sample := AUDIENCE.recent(_ensure().publications)
	for id in TOPIC_NAMES:
		var interest := _interest(id)
		var forecast := AUDIENCE.plan(sample,String(id),"",interest)
		result.append({"id":id,"name":TOPIC_NAMES[id],"interest":interest,"audience_hint":forecast.hint})
	return result

func ideas(topic_id:String) -> Array:
	var result:Array = []
	for pair in IDEAS.get(topic_id,[]):
		var description := ""
		if life != null:
			var c := _ensure()
			var forecast := AUDIENCE.plan(AUDIENCE.recent(c.publications),topic_id,String(pair[0]),_interest(topic_id))
			description=String(forecast.hint)
			if _repeat_idea(c.publications,topic_id,String(pair[0]),_now()) < 1.:
				description += " Этот сюжет недавно выходил: возможно меньше показов." if not description.is_empty() else "Этот сюжет недавно выходил: возможно меньше показов."
		result.append({"id":pair[0],"name":pair[1],"description":description})
	if life != null:
		var c := _ensure()
		for proposal in LIVE_AUDIENCE.digest(c.publications,c.draft).requests:
			if proposal.topic==topic_id:
				result.append({"id":proposal.id,"name":proposal.name,
					"description":"Просьба от %s: «%s»" % [proposal.author,proposal.ask], "viewer_request":proposal})
	return result

func covers() -> Array:
	return COVER_STYLES.duplicate(true)

func _skill(id:String) -> Dictionary:
	var xp:int = maxi(0,int(_ensure().skills.get(id,0)))
	var level:int = 1
	var threshold:int = 38
	while xp >= threshold:
		xp -= threshold
		level += 1
		threshold = 38+26*(level-1)+3*(level-1)*(level-1)
	return {"id":id,"name":SKILLS[id],"level":level,"xp":xp,"next":threshold}

func skill_info() -> Array:
	var result:Array = []
	for id in SKILLS:
		result.append(_skill(id))
	return result

func _experience(id:String, amount:int) -> void:
	var c := _ensure()
	var old_level:int = int(_skill(id).level)
	c.skills[id] = int(c.skills.get(id,0)) + amount
	var lvl:int = int(_skill(id).level)
	if lvl>old_level:
		life.notify("%s: уровень %d."%[SKILLS[id],lvl],"level_up")

func _occupied() -> bool:
	return life.is_busy()

func create_channel(raw_name:String) -> Dictionary:
	var c := _ensure()
	if not String(c.name).is_empty():
		return _no("Канал уже создан.")
	var chosen := _typed_words(raw_name,36)
	if chosen.length()<2:
		return _no("Название канала: от 2 до 36 символов.")
	c.name = chosen
	life.notify("Создан канал «%s»."%chosen)
	return _commit("Канал создан.")

func start_video(topic_id:String, idea_id:String) -> Dictionary:
	var c := _ensure()
	if String(c.name).is_empty():
		return _no("Сначала дайте название каналу.")
	if _occupied():
		return _no("Сначала завершите текущее действие.")
	if not c.draft.is_empty():
		return _no("Сначала опубликуйте текущий черновик.")
	for idea in ideas(topic_id):
		if idea.id==idea_id:
			var proposal: Dictionary=idea.get("viewer_request",{})
			var subject := "request_" + String(proposal.get("subject","")) if not proposal.is_empty() else idea_id
			c.seq = int(c.seq)+1
			c.draft = {"id":int(c.seq),"stage":"prepare","topic":topic_id,"topic_name":TOPIC_NAMES[topic_id],
				"idea":subject,"idea_name":idea.name,"created_at":_now(),"prep_score":0.0,"record_score":0.0,"edit_score":0.0}
			if not proposal.is_empty():
				c.draft["viewer_request"]=proposal.duplicate(true)
				return _commit("Просьба зрителя добавлена в черновик.")
			return _commit("Идея записана в черновик.")
	return _no("Неверная тема или идея.")

func start_viewer_request(request_id: String) -> Dictionary:
	var c := _ensure()
	for proposal in LIVE_AUDIENCE.digest(c.publications,c.draft).requests:
		if String(proposal.id)==request_id:
			return start_video(String(proposal.topic),request_id)
	return _no("Эта просьба уже взята или больше не доступна.")

func set_record_framing(id:String) -> Dictionary:
	var d:Dictionary=_ensure().draft
	if d.get("stage","")!="record" or _occupied():
		return _no("План кадра можно изменить только перед съёмкой.")
	if not CAPTURE_GEAR.FRAME_NAMES.has(id):
		return _no("Неизвестный план кадра.")
	if not CAPTURE_GEAR.unlocked(id,life.s.gear):
		return _no("Для съёмки в полный рост нужен штатив.")
	if CAPTURE_GEAR.current(d,life.s.gear)==id:
		return _ok("План кадра выбран.")
	d["framing"]=id
	return _commit("План кадра выбран: %s."%CAPTURE_GEAR.FRAME_NAMES[id])

func set_vlog_focus(id:String) -> Dictionary:
	var d:Dictionary=_ensure().draft
	if d.get("topic","")!="vlog" or d.get("stage","")!="record" or _occupied():
		return _no("Акцент влога можно выбрать перед съёмкой.")
	if not id.is_empty() and not VLOG_FOCUS_NAMES.has(id):
		return _no("Неизвестный акцент съёмки.")
	if str(d.get("vlog_focus",""))==id:
		return _ok("Акцент влога не изменился.")
	if id.is_empty():
		d.erase("vlog_focus")
	else:
		d["vlog_focus"]=id
	return _commit("Акцент влога сохранён.")

func _vlog_focus(draft:Dictionary,source:Dictionary) -> String:
	var id:=str(source.get("vlog_focus",""))
	return id if draft.get("topic","")=="vlog" and VLOG_FOCUS_NAMES.has(id) else ""

func record_setup() -> Dictionary:
	var d:Dictionary=_ensure().draft
	if d.get("stage","")!="record":
		return {}
	var gear:Dictionary=life.s.gear
	var frame:=CAPTURE_GEAR.current(d,gear)
	return CAPTURE_GEAR.evaluate(str(d.get("topic","")),frame,_now(),gear)

func stage_minutes(stage_id:String, effort:int=1) -> int:
	if not stage_id in STAGES or effort<0 or effort>2:
		return 0
	var base:float = float({"prepare":32,"record":58,"edit":100}[stage_id])
	var pace:float = float([0.72,1.0,1.38][effort])
	var competence:float = 1.0
	if stage_id=="edit":
		competence = _computer_power()*(1.0+0.07*mini(int(_skill("editing").level)-1,10))
	elif stage_id=="record":
		competence += 0.045*mini(int(_skill("camera").level)-1,12)
		var frame:=CAPTURE_GEAR.current(_ensure().draft,life.s.gear)
		pace *= CAPTURE_GEAR.duration_multiplier(frame)
	var duration:float = base*pace/(_condition()*0.72+0.28)/competence
	return maxi(12,ceili(duration))

func start_stage(stage_id:String, effort:int=1) -> Dictionary:
	var c := _ensure()
	if c.draft.is_empty() or c.draft.stage!=stage_id or not stage_id in STAGES:
		return _no("Этот этап сейчас недоступен.")
	if _occupied():
		return _no("Текущее действие ещё не закончено.")
	if effort<0 or effort>2:
		return _no("Неизвестный режим работы.")
	var minutes:int = stage_minutes(stage_id,effort)
	var condition:float = _condition()
	var craft:float = float([0.39,0.65,0.91][effort])
	var capture:Dictionary={}
	var quality:float = 0.0
	match stage_id:
		"prepare": quality = 20+32*craft+24*condition+mini(int(_skill("camera").level)-1,12)*1.3
		"record":
			capture=record_setup()
			quality=15+19*craft+19*condition+float(capture.quality_delta)+mini(int(_skill("camera").level)-1,12)*1.45+0.12*float(c.draft.prep_score)
		"edit": quality = 17+25*craft+20*condition+_gear("monitor")*3.3+mini(int(_skill("editing").level)-1,12)*1.7+0.12*float(c.draft.prep_score)
	c.work = {"kind":stage_id,"label":STAGE_NAMES[stage_id],"start":_now(),"end":_now()+minutes,
		"draft_id":c.draft.id,"quality":clampf(quality,1,100),"effort":effort}
	if stage_id=="record":
		# Starting fixes the conditions; gear purchases or sunset mid-recording
		# do not change a job that is already active or was loaded from disk.
		c.work["capture"]=capture
		var focus:=_vlog_focus(c.draft,c.draft)
		if not focus.is_empty():c.work["vlog_focus"]=focus
	var result:=_commit("%s: %d мин."%[STAGE_NAMES[stage_id],minutes])
	if result.ok and stage_id=="record":life.sound_event.emit("record_start")
	return result

func jobs() -> Array:
	var result:Array = []
	var c := _ensure()
	var level:int = int(_skill("editing").level)
	var day:int = _day()
	for j in range(TASKS.size()):
		var job:Array=TASKS[j]
		var version:int = (day+j)%3
		var id:String="%d:%s"%[day,job[0]]
		var qualified:bool = int(job[2])<=level
		var claimed:bool = id in c.job_claims or (c.work.get("job_id","")==id)
		var minutes:int = maxi(28,ceili(float(job[3])/(0.76+0.24*_condition())/(_computer_power()*(1.0+0.035*mini(level-1,12)))))
		var pay:int = int(job[4])+version*10
		result.append({"id":id,"name":job[1][version],"level":int(job[2]),"minutes":minutes,"pay":pay,
			"description":"Монтаж для клиента · нужен уровень %d"%job[2],"energy_cost":ceili(float(minutes)*5.70/60.0),"available":qualified and not claimed and not _occupied(),"done":claimed})
	var pace:float = (0.76+0.24*_condition())*_computer_power()*(1.0+0.035*mini(level-1,12))
	var rush:Array = RushBoard.offers(_now(),level,pace,c.job_claims,str(c.work.get("job_id","")),_occupied())
	# Keep the five original offers in relative order and the starter first.
	for i in rush.size():result.insert(1+i,rush[i])
	return result

func start_job(id:String) -> Dictionary:
	var c := _ensure()
	if _occupied():
		return _no("Сначала завершите текущее действие.")
	for job in jobs():
		if job.id!=id:
			continue
		if not job.available:
			if job.get("rush",false):
				match str(job.status):
					"upcoming": return _no("Заказ откроется в %s." % life.format_clock(int(job.opens_at)))
					"expired": return _no("Срок заказа прошёл. Штрафа нет.")
					"late": return _no("К сроку уже не успеть. Заказ не принят.")
			return _no("Заказ выполнен или нужен более высокий уровень монтажа.")
		c.work = {"kind":"job","label":job.name,"job_id":id,"pay":job.pay,"level":job.level,"start":_now(),"end":_now()+int(job.minutes)}
		if job.get("rush",false):c.work["deadline"]=job.deadline
		return _commit("Заказ принят: %s."%job.name)
	return _no("Заказ устарел. Обновите список.")

func _complete_work(c:Dictionary) -> void:
	if c.work.is_empty():
		return
	var w:Dictionary = c.work
	c.work = {}
	if w.kind=="job":
		if w.job_id not in c.job_claims:
			c.job_claims.append(w.job_id)
			life.credit(int(w.pay),"Подработка: %s"%w.label)
			_experience("editing",18+int(w.level)*4)
			life.notify("Клиент принял монтаж: +%d ₽."%int(w.pay),"edit_done")
		return
	if c.draft.is_empty() or int(c.draft.id)!=int(w.draft_id) or c.draft.stage!=w.kind:
		return
	var gain:int = 10+int(w.effort)*4
	match String(w.kind):
		"prepare":
			c.draft.prep_score = w.quality
			c.draft.stage = "record"
			_experience("camera",gain/2)
		"record":
			c.draft.record_score = w.quality
			if w.has("capture"):
				c.draft["capture"]=w.capture.duplicate(true)
			# Preserve what was actually filmed, not a later draft edit or UI label.
			var focus:=_vlog_focus(c.draft,w)
			if not focus.is_empty():
				c.draft["vlog_focus"]=focus
			else:
				c.draft.erase("vlog_focus")
			c.draft.stage = "edit"
			_experience("camera",gain)
			_experience("charisma",gain)
		"edit":
			c.draft.edit_score = w.quality
			c.draft.stage = "publish"
			_experience("editing",gain+4)
	life.notify("Ролик «%s»: этап «%s» завершён."%[c.draft.idea_name,w.label],{"record":"record_end","edit":"edit_done"}.get(w.kind,"notify"))

func _repeat_idea(archives: Array, topic: String, idea: String, minute: int) -> float:
	# Keep the original identical-idea fatigue relative to the old topic
	# baseline. Choosing any different theme or idea never incurs this.
	var same_idea_recent := 0
	var same_topic_recent := 0
	for i in range(archives.size()-1,maxi(-1,archives.size()-9),-1):
		var release: Dictionary = archives[i]
		if minute-int(release.published_at)>7*1440:
			break
		if release.topic==topic:
			same_topic_recent+=1
			if release.idea==idea:
				same_idea_recent+=1
	var old_baseline := 1.+.07*mini(same_topic_recent,3)
	return clampf(old_baseline-.25*same_idea_recent,.42,1.20)/minf(old_baseline,1.20)

func publish(raw_title:String,cover_id:String) -> Dictionary:
	var c := _ensure()
	if _occupied() or c.draft.is_empty() or c.draft.stage!="publish":
		return _no("Сначала завершите съёмку и монтаж.")
	var title:String = _typed_words(raw_title,64)
	if title.length()<2:
		return _no("Название ролика: от 2 до 64 символов.")
	var cover_index:int = -1
	for i in range(COVER_STYLES.size()):
		if COVER_STYLES[i].id==cover_id:
			cover_index = i
	if cover_index<0:
		return _no("Выберите обложку ролика.")
	var d:Dictionary = c.draft
	var q := clampf(0.19*float(d.prep_score)+0.49*float(d.record_score)+0.32*float(d.edit_score),1,100)
	_append_publication(c,d,title,cover_id,cover_index,q)
	c.draft={}
	return _commit("Ролик опубликован. "+next_release_hint())

# Кадр publishes into the same owned channel and the same settlement queue as
# older releases. A separate social draft can never replace an existing edit.
# The caller owns a single checkpoint for the social release and this cohort.
func register_social_vlog(info: Dictionary) -> int:
	var c := _ensure()
	var title := _typed_words(str(info.get("title","")),64)
	var scenes: Array = info.get("scenes",[])
	if title.length()<2 or str(c.name).is_empty() or _occupied() or scenes.size()!=3:
		return -1
	var opener := str(scenes[0].get("id","")).substr(0,24)
	var cover_index := -1
	for i in COVER_STYLES.size():
		if COVER_STYLES[i].id==info.get("cover",""):
			cover_index=i
			break
	if cover_index<0:return -1
	var q := clampf(float(info.get("quality",50)),1.,100.)
	c.seq=int(c.seq)+1
	var d := {"id":int(c.seq),"topic":"vlog","topic_name":TOPIC_NAMES.vlog,
		"idea":"social_"+opener,"idea_name":title}
	return _append_publication(c,d,title,str(COVER_STYLES[cover_index].id),cover_index,q)

func _append_publication(c: Dictionary,d: Dictionary,title: String,cover_id: String,cover_index: int,q: float) -> int:
	var minute:int = _now()
	var archives:Array = c.publications
	var interest_score := _interest(d.topic)
	var cohort := AUDIENCE.plan(AUDIENCE.recent(archives),d.topic,d.idea,interest_score)
	var repeat := _repeat_idea(archives,d.topic,d.idea,minute)
	var affinity: float=cohort.factor*repeat
	if repeat<1.:
		cohort.reason += " Недавний повтор того же сюжета ограничил охват."
	var regularity:float=1.0
	if not archives.is_empty():
		var gap:int=minute-int(archives.back().published_at)
		if gap<480: regularity=0.73
		elif gap<=2880: regularity=1.12
		elif gap>=7200: regularity=0.88
	var hit:float=0.88+float(_seed("%s/%s/%d/%d"%[d.topic,d.idea,d.id,_day()])%26)*0.01
	var visual_fit:float=1.035 if cover_index==(int(_seed(d.topic))%3) else 1.0
	var interest:float=float(interest_score)/100.0
	var audience:float=130.0+9.2*sqrt(float(c.subscribers)+1.0)
	var potential:int=maxi(20,roundi(audience*pow(0.52+q/72.0,2.4)*(0.58+interest*0.9)*affinity*regularity*hit*visual_fit))
	var charisma:int=int(_skill("charisma").level)
	var likes_rate:float = clampf(0.018+q*0.00072+float(mini(charisma,16))*0.0015,0.02,0.16)
	var sub_rate:float=clampf(0.003+q*0.00018+float(mini(charisma,20))*0.00065,0.004,0.05)
	var cents_per_view:int=2 if int(c.subscribers)<100 else 4 # Fictional platform rewards, whole roubles accrued only.
	if int(c.subscribers)>=1000: cents_per_view=7
	# Rate is fixed per release. No revaluation of earlier views or old profiles.
	if life.is_career63():
		cents_per_view=75 if int(c.subscribers)<100 else (90 if int(c.subscribers)<1000 else 110)
	var live := LIVE_AUDIENCE.compose(archives,d,title)
	archives.append({"id":int(d.id),"title":title,"topic":d.topic,"topic_name":d.topic_name,"idea":d.idea,
		"cover":cover_id,"published_at":minute,"quality":roundi(q),"interest":roundi(interest*100),
		"audience_fit":snappedf(affinity,0.01),"potential":potential,"likes_rate":likes_rate,"sub_rate":sub_rate,
		"comment_rate":0.003+q*0.00008,"cents_per_view":cents_per_view,
		"views":0,"likes":0,"comments":0,"subscribers":0,"income":0,"comment_samples":[],
		"live_audience":live,"audience":{"return_share":cohort.return_share,"return_boost":cohort.return_boost,
			"discovery_boost":cohort.discovery_boost,"reason":cohort.reason}})
	var fee_note:=""
	if life.is_career63() and archives.size()==1 and not life.s.profile.get("debut63",false):
		if life.credit(life.FIRST63_FEE,"Редакция · первый авторский выпуск",false):
			life.s.profile.debut63=true
			fee_note=" Гонорар за дебют: +%d ₽." % life.FIRST63_FEE
	var cue := String(cohort.cue)
	life.notify("«%s» опубликован. %s"%[title,cue if not cue.is_empty() else "Первые зрители появятся со временем."]+fee_note,"publish")
	return int(d.id)

func next_release_hint()->String:
	var c:=_ensure()
	if c.publications.is_empty():return "Назови канал и выбери тему в Видеостудии."
	var v:Dictionary=c.publications.back()
	if int(v.get("quality",0))<58:
		return "Следующий выпуск: попробуй тщательный монтаж, когда у One достаточно сил."
	if float(v.get("audience_fit",1))<.90:
		return "Следующий выпуск: выбери новую идею и сравни охват в «Аналитике»."
	if str(v.get("topic",""))=="vlog" and _gear("tripod")==0:
		return "Для следующего влога можно накопить 890 ₽ на штатив: он открывает кадр в полный рост."
	if int(v.get("views",0))==0:
		return "Проверь «Аналитику» спустя пять игровых минут: зрители приходят постепенно."
	return "Открой «Аналитику», сравни отклик и выбери следующую тему."

# The first offer is the original local brand. Subsequent briefs exist only
# in a new career; eligibility is based on actual new dates and regular readers.
func collaboration63()->Dictionary:
	var p:Dictionary=life.s.social.lenta
	if not life.is_career63() or not p.claimed:return {}
	var mark:Dictionary=life.s.profile.get("deals63",{"count":1,"days":int(p.days),"regulars":int(p.regulars)})
	var count:int=int(mark["count"])
	var days:int=int(mark.days)+2
	var regulars:int=int(mark.regulars)+12
	return {"sender":["Глина","Лист и зёрна","Тихая студия"][(maxi(1,count)-1)%3],
		"threshold":regulars,"required_days":days,"reward":mini(870,360+75*count),"claimed":false,
		"available":int(p.days)>=days and int(p.regulars)>=regulars}

func record_collaboration63()->void:
	if not life.is_career63():return
	var p:Dictionary=life.s.social.lenta
	life.s.profile["deals63"]={"count":1+int(life.s.profile.get("deals63",{}).get("count",0)),
		"days":int(p.days),"regulars":int(p.regulars)}

func _advance_publications(c:Dictionary, now:int) -> void:
	# Bounded per-tick cost: the list is ordered. Fully settled older cohorts never
	# need revisiting; a very large skip is also handled in one absolute evaluation.
	var bound:int=int(c.get("settled",0))
	var next_bound:int=bound
	var archives:Array=c.publications
	var pending_cash:int=0
	for index in range(bound,archives.size()):
		var v:Dictionary=archives[index]
		var age:int=maxi(0,now-int(v.published_at))
		var settle:bool=age>=90*1440
		if settle and next_bound==index:
			next_bound+=1
		var share:float=1.0 if settle else 1.0-0.64*exp(-age/420.0)-0.26*exp(-age/2460.0)-0.10*exp(-age/16800.0)
		var total_views:int=clampi(floori(float(v.potential)*share),int(v.views),int(v.potential))
		if total_views<=int(v.views):
			continue
		var likes:int=floori(total_views*float(v.likes_rate))
		var comments:int=floori(total_views*float(v.comment_rate))
		var subs:int=floori(total_views*float(v.sub_rate))
		var income:int=floori(float(total_views*int(v.cents_per_view))/100.0)
		c.views=int(c.views)+total_views-int(v.views)
		c.likes=int(c.likes)+likes-int(v.likes)
		c.comments=int(c.comments)+comments-int(v.comments)
		c.subscribers=int(c.subscribers)+subs-int(v.subscribers)
		c.income=int(c.income)+income-int(v.income)
		pending_cash+=income-int(v.income)
		v.views=total_views
		v.likes=likes
		v.comments=comments
		v.subscribers=subs
		v.income=income
		var pool:Array=COMMENT_TEXTS[v.topic]
		while v.comment_samples.size()<mini(comments,pool.size()):
			var index_in_video: int=v.comment_samples.size()
			var idx:int=(int(v.id)+index_in_video)%pool.size()
			var authored := LIVE_AUDIENCE.line(v,index_in_video)
			v.comment_samples.append(authored if not authored.is_empty() else pool[idx])
	c["settled"]=next_bound
	if pending_cash>0:
		life.credit(pending_cash,"Вознаграждение платформы за просмотры",pending_cash>=5)

func on_time_advanced(_previous_minute:int, current_minute:int, _mode:String) -> void:
	var c:=_ensure()
	if not c.work.is_empty() and current_minute>=int(c.work.end):
		_complete_work(c)
	# Aggregate the audience into five-minute reports; don't scan publications every render frame.
	var bucket:int=floori(float(current_minute)/5.0)*5
	if bucket>int(c.last_stats):
		c.last_stats=bucket
		_advance_publications(c,bucket)
	# Only today's and yesterday's boards can be visible; older IDs can never be accepted again.
	if c.job_claims.size()>12:
		var retained:Array=[]
		for id in c.job_claims:
			if int(String(id).get_slice(":",0))>=_day()-1:
				retained.append(id)
		c.job_claims=retained

func tick() -> void:
	on_time_advanced(_now(),_now(),"idle")

func summary() -> Dictionary:
	var c := _ensure()
	# Screens only request this detailed snapshot on open or on a coarse refresh.
	# Always return copies so cosmetics/UI cannot mutate authoritative stats.
	var recent:Array=c.publications.duplicate(true)
	recent.reverse()
	var reputation := AUDIENCE.reputation(AUDIENCE.recent(c.publications),TOPIC_NAMES)
	reputation["latest"] = AUDIENCE.views_by_cohort(recent[0]) if not recent.is_empty() else {"tracked":false}
	return {"name":String(c.name),"views":int(c.views),"likes":int(c.likes),"comments":int(c.comments),
		"income":int(c.income),"subscribers":int(c.subscribers),"work":c.work.duplicate(true),
		"draft":c.draft.duplicate(true),"publications":recent,"audience":reputation,
		"live_audience":LIVE_AUDIENCE.digest(c.publications,c.draft)}
