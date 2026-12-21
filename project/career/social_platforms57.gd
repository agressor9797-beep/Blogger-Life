extends RefCounted
## Four fictional offline platforms. The scene adapter owns the game clock,
## authoritative long-form publication, ledger and checkpoint. This model
## returns effects once, only after it has accepted the local action.
const IDS := ["kadr", "iskra", "lenta", "efir"]
const DAY := 1440
const TREND_PERIOD := 2 * DAY
const HISTORY_CAP := 12
const MAX_COUNT := 9_000_000_000_000
const MAX_MINUTE := 2_147_483_647
const SPONSOR_REGULARS := 18
const SPONSOR_DAYS := 2
const SPONSOR_REWARD := 260
const BRAND := {
	"kadr":{"title":"Кадр","subtitle":"Влоги и монтаж"},
	"iskra":{"title":"Искра","subtitle":"Короткие видео"},
	"lenta":{"title":"Лента","subtitle":"Фото, истории и подписчики"},
	"efir":{"title":"Эфир","subtitle":"Прямые трансляции"},
}
const CLIPS := [
	{"id":"intro","title":"Вступление","seconds":8,"base":66},
	{"id":"process","title":"Главная сцена","seconds":18,"base":72},
	{"id":"ending","title":"Финал","seconds":10,"base":63},
]
const COVERS := [{"id":"mint","title":"Мятный минимализм"},{"id":"sun","title":"Тёплый свет"},{"id":"night","title":"После заката"}]
const SHORTS := [{"id":"original","title":"Снять оригинал"},{"id":"trend","title":"Снять по тренду"}]
const HOOKS := [{"id":"question","title":"Начать с вопроса"},{"id":"result","title":"Показать результат сразу"},{"id":"intrigue","title":"Оставить интригу"}]
const TRENDS := [
	{"title":"Утро за 15 секунд", "hook":"result"},
	{"title":"Рабочий стол до и после", "hook":"intrigue"},
	{"title":"Три вещи, которые выручают", "hook":"question"},
	{"title":"Один день, три кадра", "hook":"result"},
]
const PHOTO_LOCATIONS := [{"id":"workspace","title":"Рабочий уголок"},{"id":"kitchen","title":"Кухня"},{"id":"bedroom","title":"Спальня"}]
const COMPOSITIONS := [{"id":"thirds","title":"Правило третей"},{"id":"center","title":"По центру"},{"id":"detail","title":"Крупная деталь"}]
const PHOTOS := [{"id":"portrait","title":"Портрет"},{"id":"workspace","title":"Рабочий стол"},{"id":"detail","title":"Детали квартиры"}]
const STORIES := [{"id":"morning","title":"Привет из Ателье"},{"id":"behind","title":"За кадром"},{"id":"outfit","title":"Образ дня"}]
const POLLS := [{"id":"next","title":"Что снять дальше?"},{"id":"theme","title":"Какое настроение выбрать?"}]
const POLL_ANSWERS := {"next":["Утро блогера","Закулисье съёмки"],"theme":["Уют","Драйв"]}
const LIVE_TOPICS := [{"id":"chat","title":"Разговор с чатом"},{"id":"setup","title":"Мой рабочий уголок"},{"id":"challenge","title":"Творческое испытание"}]
const LIVE_CHOICES := [{"id":"answer","title":"Ответить зрителям"},{"id":"demo","title":"Показать процесс"},{"id":"challenge","title":"Принять челлендж"},{"id":"decline","title":"Пропустить челлендж"}]

const LIVE_CHAT_CAP := 24
const LIVE_ARCHIVE_CAP := 12
const LIVE_RESPONSE_CAP := 16
const LIVE_BATCH_MINUTES := 2
const LIVE_THRESHOLDS := [48,96,180,360,760]
const LIVE_HANDLES := ["Лис в чате","Мила","Антон","СоваНаКрыше","Лимонка","Звукарь_Мир",
	"ЧайникНаПроводе","РыжийКадр","Кира_Вечер","Саша_Монтирует","ТихийГость","Дворник Луны",
	"ТёплыйШум","Оля с блокнотом","PixelMoss","Лампа87","МятныйКот","Рита Ракурс",
	"НочнойБалкон","КадрыПаруса","ТочкаСвета","Кешью","Марко_Кино"]
const LIVE_PHRASES := {
	"chat":["Новеньким привет!", "Можно спросить, как начинался канал?", "Сижу с чаем, отлично слышу.",
		"Как не откладывать первую съёмку?", "Давно не попадала на прямой эфир.", "А вы часто смотрите эфиры?",
		"Уютно здесь сегодня.", "Расскажи смешную историю со съёмки.", "Какой ролик у тебя любимый?",
		"Пусть следующий выпуск будет про обычный день.", "Пока просто слушаю, потом напишу."],
	"setup":["Что у тебя на рабочем столе?", "Свет мягкий, это лампа или окно?", "Где обычно ставишь камеру?",
		"Интересно увидеть монтаж по шагам.", "А ты записываешь голос отдельно?", "Покажи, как готовишь рабочее место.",
		"Не ожидала, что маленький уголок так хорошо выглядит.", "У меня дома тоже узкий стол.",
		"Можно крупнее показать детали?", "Тёплый свет сегодня прямо в тему.", "А что в кадре было самым трудным?"],
	"challenge":["Чат, голосуем за испытание!", "Даю тебе минуту на идею!", "Давай без спешки, главное интересно.",
		"Засекаю по игровым часам.", "Хочется посмотреть, что получится с первого дубля.", "А если попробовать другой ракурс?",
		"Я за вариант с рабочим столом!", "Досмотрю до результата.", "У кого есть ещё идея для испытания?",
		"Получается куда уютнее, чем я ожидала.", "Предлагаю потом сделать из этого короткий ролик."],
}
const LIVE_CAMERA_OFF := ["Картинки нет, звук остаётся?", "Камера пока выключена, я слушаю.", "У меня остался только чат, это нормально?"]
const LIVE_DURING_CHALLENGE := ["Ждём обещанный показ!", "А вот теперь интересно увидеть процесс.", "Челлендж принят, не переключаюсь."]
const LIVE_REPLY_PHRASES := {
	"chat":["О, увидела ответ. Спасибо!", "Вот это неожиданно, расскажи ещё.", "Хорошо, что ты читаешь чат."],
	"setup":["Теперь понятнее, как устроен уголок.", "Спасибо за пояснение. Попробую у себя.", "Можно и процесс показать?"],
	"challenge":["Понял правила, жду, что получится.", "Чат слышит тебя!", "Тогда особенно интересно увидеть результат."],
}

var life

func _init(shared_life = null) -> void:
	life = shared_life

static func _stats() -> Dictionary:
	return {"views":0,"likes":0,"followers":0,"posts":0}

static func _vlog_draft() -> Dictionary:
	return {"clips":[],"cover":"","assembled":false}

static func fresh() -> Dictionary:
	return {"schema":1,"rev":0,
		"kadr":{"draft":_vlog_draft(),"stats":_stats(),"history":[]},
		"iskra":{"draft":{},"stats":_stats(),"history":[]},
		"lenta":{"draft":{"location":"workspace","composition":"thirds"},"recommendation":{},
			"active":{},"stats":_stats(),"history":[],"regulars":0,"days":0,
			"last_day":-1,"photo_day":-1,"photos":[],"claimed":false},
		"efir":{"active":{},"stats":_stats(),"history":[]}}

func _now() -> int:
	return clampi(int(life.s.get("minute", 480)), 0, MAX_MINUTE) if life != null else 480

func _state() -> Dictionary:
	if life != null:
		var record: Variant = life.s.get("social")
		if record is Dictionary and _int(record.get("schema"),1,1):return record
	return fresh()

static func _one(options: Array, id: String) -> Dictionary:
	for item: Dictionary in options:
		if item.id == id:return item
	return {}

static func _choices(options: Array) -> Array:
	var result := []
	for item: Dictionary in options:result.append({"id":item.id,"title":item.title})
	return result

static func _cap_add(a: int,b: int) -> int:
	return clampi(a+b,0,MAX_COUNT)

static func _tally(stats: Dictionary, views: int, likes: int, followers: int, posts := 0) -> void:
	stats.views=_cap_add(int(stats.views),views)
	stats.likes=_cap_add(int(stats.likes),likes)
	stats.followers=_cap_add(int(stats.followers),followers)
	stats.posts=_cap_add(int(stats.posts),posts)

static func _history(rows: Array, item: Dictionary) -> void:
	rows.append(item)
	if rows.size()>HISTORY_CAP:rows.pop_front()

static func _deny(message: String) -> Dictionary:
	return {"ok":false,"message":message}

static func _ok(message: String, minutes: int = 0) -> Dictionary:
	return {"ok":true,"message":message,"minutes":minutes}

static func _clean_title(value: Variant, fallback: String) -> String:
	if value == null:return fallback
	if not value is String:return ""
	var title := String(value).replace("\n"," ").replace("\r"," ").replace("\t"," ").strip_edges()
	if title.is_empty():return fallback
	if title.length()<2 or title.length()>64:return ""
	for c in title:
		if c.unicode_at(0)<32:return ""
	return title

func snapshot(platform: String) -> Dictionary:
	if platform not in IDS:return {}
	var all := _state()
	var p: Dictionary = all[platform]
	var now := _now()
	var title: Dictionary = BRAND[platform]
	var rows: Array = p.history.duplicate(true)
	rows.reverse()
	var result := {"id":platform,"title":title.title,"subtitle":title.subtitle,
		"stats":p.stats.duplicate(true),"draft":p.get("draft",{}).duplicate(true),
		"history":rows,"active":p.get("active",{}).duplicate(true),"choices":{},"trend":{},"sponsor":{},
		"revision":int(all.rev),"refresh_key":str(all.rev)}
	match platform:
		"kadr":
			result.choices = {"capture":_choices(CLIPS),"cover":_choices(COVERS)}
		"iskra":
			result.choices = {"record":_choices(SHORTS),"hook":_choices(HOOKS)}
			result.trend = _trend(now)
			result.refresh_key += ":" + String(result.trend.id)
			for item: Dictionary in rows:
				var age := maxi(0,now-int(item.at))
				item["age"]=age
				item["heat"]=("В тренде" if item.trend==result.trend.id else "Тренд остыл") if item.format=="trend" else ("Новый оригинал" if age<DAY else "Оригинал в ленте")
		"lenta":
			result.choices = {"photo":_choices(PHOTOS),"story":_choices(STORIES),"poll":_choices(POLLS),
				"location":_choices(PHOTO_LOCATIONS),"composition":_choices(COMPOSITIONS)}
			result["recommendation"]=p.recommendation.duplicate(true)
			result.stats["regulars"]=int(p.regulars)
			result.stats["days"]=int(p.days)
			result.sponsor={"sender":"Бумажный Лис","available":_ad_ready(p),
				"claimed":bool(p.claimed),"threshold":SPONSOR_REGULARS,"required_days":SPONSOR_DAYS,"reward":SPONSOR_REWARD}
			if not result.active.is_empty() and now>=int(result.active.until):result.active={}
		"efir":
			result.choices = {"start":_choices(LIVE_TOPICS),"topic":_choices(LIVE_TOPICS),"respond":_choices(LIVE_CHOICES)}
			if not result.active.is_empty():
				_live_defaults(result.active,now)
				result.active["can_end"]=_can_end_live(result.active,now)
				result.active["can_respond"]=true
				result.active["can_reply"]=true
				result.active["elapsed"]=maxi(0,now-int(result.active.at))
				result.active["batch_minutes"]=LIVE_BATCH_MINUTES
				result.active["messages_per_batch"]=_pace(_scene_viewers(result.active,_live_beat(result.active,now)))
	return result

func action(platform: String, id: String, value: Variant = null) -> Dictionary:
	if life==null or not life.s.profile.get("created",false):
		return _deny("Сначала открой свою карьеру.")
	if platform not in IDS:return _deny("Этого приложения нет.")
	var all := _state()
	var now := _now()
	var p: Dictionary = all[platform]
	var arg := String(value) if value is String else ""
	var outcome: Dictionary
	match platform:
		"kadr":outcome=_vlog(p,id,value,arg,now)
		"iskra":outcome=_short(p,id,value,arg,now)
		"lenta":outcome=_feed(p,id,arg,now)
		"efir":outcome=_live(p,id,value,arg,now)
		_:return _deny("Этого приложения нет.")
	if outcome.ok:
		all.rev=_cap_add(int(all.rev),1)
		life.s.social=all
	return outcome

func _gear(id: String) -> int:
	return clampi(int(life.s.gear.get(id,0)),0,3)

func _skill(id: String) -> int:
	return maxi(0,int(life.s.career.get("skills",{}).get(id,0)))

func _vlog(p: Dictionary, id: String, value: Variant, arg: String, now: int) -> Dictionary:
	var draft: Dictionary=p.draft
	var clips: Array=draft.clips
	match id:
		"capture":
			var template := _one(CLIPS,arg)
			if template.is_empty():return _deny("Выбери сцену для влога.")
			for clip: Dictionary in clips:
				if clip.id==arg:return _deny("Эта сцена уже в монтаже.")
			var hour := floori(float(now % DAY)/60.0)
			var indoor_penalty := maxi(0,8-_gear("light")*3) if hour<7 or hour>=20 else 0
			var quality := clampi(roundi(float(template.base)*float(life.condition_factor()))+
				_gear("camera")*5+_gear("mic")*2+mini(8,floori(sqrt(float(_skill("camera")))))-indoor_penalty,20,98)
			clips.append({"id":arg,"title":template.title,"seconds":template.seconds,"quality":quality,"at":now})
			return _ok("Сцена «%s» добавлена." % template.title,3 if arg!="process" else 6)
		"move_left","move_right":
			var current := -1
			for i in clips.size():
				if clips[i].id==arg:current=i
			var next := current+(-1 if id=="move_left" else 1)
			if current<0 or next<0 or next>=clips.size():return _deny("Дальше эту сцену не переместить.")
			var moving: Dictionary=clips.pop_at(current)
			clips.insert(next,moving)
			draft.assembled=false
			return _ok("Порядок сцен изменён.")
		"assemble":
			if clips.size()!=3:return _deny("Сними вступление, главную сцену и финал.")
			if bool(draft.assembled):return _deny("Этот порядок сцен уже собран.")
			draft.assembled=true
			var edit:=maxi(4,11-_gear("cpu")-_gear("ram")-mini(3,floori(sqrt(float(_skill("editing")))/2.)))
			return _ok("Монтаж собран. Теперь можно опубликовать влог.",edit)
		"cover":
			if _one(COVERS,arg).is_empty():return _deny("Такой обложки нет.")
			if draft.cover==arg:return _deny("Эта обложка уже выбрана.")
			draft.cover=arg
			return _ok("Обложка выбрана.")
		"publish":
			if not bool(draft.assembled) or String(draft.cover).is_empty():return _deny("Собери три сцены в монтаж и выбери обложку.")
			var name:=_clean_title(value,"День в Ателье · Выпуск %d" % (int(p.stats.posts)+1))
			if name.is_empty():return _deny("Название влога: от 2 до 64 символов.")
			var reach:=170+mini(3600,int(p.stats.followers))*2
			var flow:=_scenes(clips,reach)
			var prepared:=0
			for clip: Dictionary in clips:prepared+=int(clip.quality)
			var cover_adjust:=3 if draft.cover=="sun" and clips[0].id=="intro" else 0
			if draft.cover=="night" and (now % DAY)<8*60:cover_adjust+=3
			var quality:=clampi(roundi(float(prepared)/3.0)+roundi(float(flow.back().continued)*24.0/reach)-10+cover_adjust,15,100)
			var likes:=maxi(1,floori(float(reach)*float(quality)/950.))
			var followers:=maxi(1,floori(float(flow.back().continued)/13.))
			_history(p.history,{"title":name,"at":now,"views":reach,"likes":likes,"followers":followers,
				"cover":draft.cover,"quality":quality,"scenes":flow})
			_tally(p.stats,reach,likes,followers,1)
			var reply:=_ok("Влог опубликован. Удержание по сценам видно в аналитике.",2)
			reply["main_video"]={"title":name,"quality":quality,"genre":"vlog","cover":draft.cover,"scenes":flow.duplicate(true)}
			p.draft=_vlog_draft()
			return reply
	return _deny("В «Кадре» нет такого действия.")

static func _scenes(clips: Array, reach: int) -> Array:
	var scenes := []
	var entered := reach
	var elapsed := 0
	for i in clips.size():
		var clip: Dictionary=clips[i]
		var fit := 0.
		match String(clip.id):
			"intro":fit=.14 if i==0 else -.10
			"process":fit=.08 if i>0 and clips[i-1].id=="intro" else -.04
			"ending":fit=.13 if i==clips.size()-1 else -.25
		var flow:=clampf(.42+float(clip.quality)*.0042+fit-float(elapsed)*.0015,.18,.96)
		var continued:=clampi(roundi(float(entered)*flow),0,entered)
		var rewatches:=clampi(roundi(float(entered)*(.025+float(clip.quality)*.0008+(.055 if clip.id=="process" else 0.))),0,entered)
		scenes.append({"id":clip.id,"title":clip.title,"seconds":clip.seconds,"quality":clip.quality,
			"entered":entered,"continued":continued,"rewatches":rewatches,"dropoff":entered-continued,
			"retention":roundi(100.*float(continued)/float(entered)) if entered>0 else 0})
		entered=continued
		elapsed+=int(clip.seconds)
	return scenes

static func _trend(now: int) -> Dictionary:
	var cycle:=floori(float(now)/float(TREND_PERIOD))
	var picked: Dictionary=TRENDS[cycle%TRENDS.size()]
	return {"id":"trend-%d" % cycle,"title":picked.title,"hook":picked.hook,"until":mini(MAX_MINUTE,(cycle+1)*TREND_PERIOD)}

func _short(p: Dictionary, id: String, value: Variant, arg: String, now: int) -> Dictionary:
	var trend:=_trend(now)
	match id:
		"record":
			if _one(SHORTS,arg).is_empty():return _deny("Выбери, что снять для «Искры».")
			p.draft={"format":arg,"hook":"","trend":trend.id if arg=="trend" else "","at":now}
			return _ok("Короткое видео снято. Выбери первые секунды.",3)
		"hook":
			if p.draft.is_empty():return _deny("Сначала сними короткое видео.")
			if _one(HOOKS,arg).is_empty():return _deny("Такого начала нет.")
			if p.draft.hook==arg:return _deny("Это начало уже выбрано.")
			p.draft.hook=arg
			return _ok("Начало ролика изменено.")
		"publish":
			var draft: Dictionary=p.draft
			if draft.is_empty() or String(draft.hook).is_empty():return _deny("Сними ролик и выбери его начало.")
			var title:=_clean_title(value,"Коротко из Ателье · %d" % (int(p.stats.posts)+1))
			if title.is_empty():return _deny("Название: от 2 до 64 символов.")
			var trending: bool=draft.format=="trend" and draft.trend==trend.id
			var strength:=1.52 if trending else (.73 if draft.format=="trend" else 1.0)
			if draft.hook==(trend.hook if trending else "question"):strength*=1.24
			if draft.hook=="result" and not trending:strength*=1.06
			var base:=maxi(12,roundi(float(112+_gear("camera")*19+mini(2000,int(p.stats.followers))*2)*strength))
			var row: Dictionary={"title":title,"at":now,"format":draft.format,"hook":draft.hook,"trend":draft.trend,
				"potential":base,"fresh_trend":trending,"views":0,"likes":0,"followers":0}
			_history(p.history,row)
			p.draft={}
			_tally(p.stats,0,0,0,1)
			_short_progress(p,row,now)
			return _ok("Ролик в ленте. Охват вырастет с игровым временем.",2)
	return _deny("В «Искре» нет такого действия.")

static func _short_progress(p: Dictionary, row: Dictionary, now: int) -> bool:
	var minutes:=maxi(0,now-int(row.at))
	# A fresh trend peaks early; an original collects steadily over three
	# days. Missed trends still have an audience, never artificial deductions.
	var fraction := minf(1.0,.13+.87*float(minutes)/(3.*DAY))
	if row.fresh_trend:
		fraction = minf(1.0,.24+.61*minf(1.,float(minutes)/480.)+.15*float(minutes)/(3.*DAY))
	var views:=maxi(int(row.views),roundi(float(row.potential)*fraction))
	if views==int(row.views):return false
	var likes:=maxi(int(row.likes),floori(float(views)*(.08 if row.hook=="question" else .066)))
	var followers:=maxi(int(row.followers),floori(float(views)*(.038 if row.format=="original" else .020)))
	_tally(p.stats,views-int(row.views),likes-int(row.likes),followers-int(row.followers))
	row.views=views
	row.likes=likes
	row.followers=followers
	return true

static func _ad_ready(p: Dictionary) -> bool:
	return not bool(p.claimed) and int(p.regulars)>=SPONSOR_REGULARS and int(p.days)>=SPONSOR_DAYS

static func _active_day(p: Dictionary, now: int, engagement: int) -> void:
	var day:=floori(float(now)/float(DAY))
	var gain:=engagement
	if int(p.last_day)!=day:
		if int(p.last_day)==day-1:gain+=3
		p.last_day=day
		p.days=_cap_add(int(p.days),1)
	p.regulars=_cap_add(int(p.regulars),gain)

func _feed(p: Dictionary, id: String, arg: String, now: int) -> Dictionary:
	var day:=floori(float(now)/float(DAY))
	match id:
		"location","composition":
			var options := PHOTO_LOCATIONS if id=="location" else COMPOSITIONS
			if _one(options,arg).is_empty():return _deny("Такого варианта кадра нет.")
			if p.draft[id]==arg:return _deny("Этот вариант уже выбран.")
			p.draft[id]=arg
			return _ok("Настройка кадра сохранена.")
		"photo":
			var option:=_one(PHOTOS,arg)
			if option.is_empty():return _deny("Выбери фото.")
			var today: Array=p.photos if int(p.photo_day)==day else []
			if arg in today:return _deny("Такое фото уже было сегодня.")
			if today.size()>=2:return _deny("Два фото сегодня уже опубликованы. Новые можно выложить завтра.")
			today.append(arg)
			p.photo_day=day
			p.photos=today
			var loc:=String(p.draft.location)
			var composition:=String(p.draft.composition)
			var fit:= (arg=="workspace" and loc=="workspace") or (arg=="portrait" and loc=="bedroom") or (arg=="detail" and loc=="kitchen")
			var frame_fit:=(arg=="detail" and composition=="detail") or (arg=="portrait" and composition=="center") or (arg=="workspace" and composition=="thirds")
			var recommended: bool=p.recommendation.get("subject","")==arg
			var views:=75+mini(1000,int(p.stats.followers))+_gear("camera")*11+(18 if fit else 0)+(16 if frame_fit else 0)+(24 if recommended else 0)
			if recommended:p.recommendation={}
			var likes:=maxi(1,floori(float(views)*(.16 if arg=="workspace" else .12)))
			var followers:=maxi(2,roundi(float(likes)*.22))
			_history(p.history,{"kind":"photo","id":arg,"title":option.title,"at":now,"views":views,"likes":likes,"followers":followers,
				"location":loc,"composition":composition,"recommended":recommended})
			_tally(p.stats,views,likes,followers,1)
			_active_day(p,now,5 if arg=="workspace" else 4)
			return _ok("Фото добавлено в профиль «Ленты».",2)
		"story":
			var option:=_one(STORIES,arg)
			if option.is_empty():return _deny("Выбери сюжет истории.")
			if not p.active.is_empty() and now<int(p.active.until):return _deny("Действующая история ещё видна подписчикам.")
			if now>MAX_MINUTE-DAY:return _deny("Нельзя выставить срок истории.")
			var views:=42+mini(600,int(p.stats.followers))
			p.active={"id":arg,"title":option.title,"at":now,"until":now+DAY,"views":views,"poll":{}}
			_history(p.history,{"kind":"story","id":arg,"title":option.title,"at":now,"views":views,"likes":0,"followers":1,"poll":{}})
			_tally(p.stats,views,0,1,1)
			_active_day(p,now,4)
			return _ok("История видна в течение игровых суток.",2)
		"poll":
			var option:=_one(POLLS,arg)
			if option.is_empty():return _deny("Выбери вопрос для зрителей.")
			if p.active.is_empty() or now>=int(p.active.until):return _deny("Сначала опубликуй историю.")
			if not p.active.poll.is_empty():return _deny("В этой истории уже есть опрос.")
			p.active.poll={"id":arg,"question":option.title,"options":POLL_ANSWERS[arg].duplicate(),
				"votes":[0,0],"at":now}
			return _ok("Опрос добавлен. Голоса появятся по ходу игрового дня.",1)
		"claim_ad":
			if bool(p.claimed):return _deny("Это предложение уже принято.")
			if not _ad_ready(p):return _deny("Нужны %d постоянных зрителей и публикации в %d разные игровые даты." % [SPONSOR_REGULARS,SPONSOR_DAYS])
			p.claimed=true
			var result:=_ok("«Бумажный Лис» оплатил рекламную интеграцию: %d ₽." % SPONSOR_REWARD)
			result["rub"]=SPONSOR_REWARD
			result["ledger"]="Рекламная интеграция в «Ленте»"
			return result
	return _deny("В «Ленте» нет такого действия.")

static func _feed_progress(p: Dictionary, now: int) -> bool:
	var story: Dictionary=p.active
	if story.is_empty():return false
	var changed := false
	var poll: Dictionary=story.poll
	if not poll.is_empty():
		var elapsed:=maxi(0, mini(now,int(story.until))-int(poll.at))
		var capacity:=mini(65,roundi(float(story.views)*.33))
		var votes:=floori(float(capacity)*minf(1.,float(elapsed)/600.))
		var old:=int(poll.votes[0])+int(poll.votes[1])
		if votes>old:
			var first:=roundi(float(votes)*(.66 if poll.id=="next" else .55))
			poll.votes=[first,votes-first]
			var gain:=floori(float(votes)/4.)-floori(float(old)/4.)
			p.regulars=_cap_add(int(p.regulars),gain)
			for item: Dictionary in p.history:
				if item.kind=="story" and item.at==story.at:
					item["poll"]=poll.duplicate(true)
			changed=true
	if now>=int(story.until):
		if not poll.is_empty() and int(poll.votes[0])+int(poll.votes[1])>0:
			var first_won:=int(poll.votes[0])>=int(poll.votes[1])
			var subject: String=("portrait" if first_won else "workspace") if poll.id=="next" else ("portrait" if first_won else "detail")
			p.recommendation={"subject":subject,"message":"Зрители выбрали «%s». Следующее фото на эту тему увидят больше людей." % poll.options[0 if first_won else 1]}
		p.active={}
		changed=true
	return changed

static func _challenge_votes(viewers: int, topic: String) -> Array:
	var voters:=maxi(3,floori(float(viewers)*.48))
	var yes:=roundi(float(voters)*(.76 if topic=="challenge" else (.64 if topic=="setup" else .55)))
	return [yes,voters-yes]

static func _live_beat(active: Dictionary, now: int) -> int:
	return maxi(0,now-int(active.at)) / LIVE_BATCH_MINUTES

static func _pace(viewers: int) -> int:
	var pace:=1
	for threshold: int in LIVE_THRESHOLDS:
		if viewers>=threshold:pace+=1
	return pace

static func _discover(base: int) -> int:
	return mini(180, 5 + base / 5)

static func _arrival_step(base: int) -> int:
	return maxi(1,base / 108)

static func _scene_viewers(active: Dictionary,beat: int) -> int:
	var base := int(active.audience_base)
	return base + mini(_discover(base),_arrival_step(base)*maxi(0,beat-int(active.audience_beat)))

static func _registered_viewers(active: Dictionary, beat: int) -> int:
	var anchor := _scene_viewers(active,beat)
	var wave := ((beat*13+int(active.at))%11)-5
	return maxi(1,anchor+wave*mini(8,maxi(0,anchor/70)))

static func _remember_peak(active: Dictionary, first: int,last: int) -> void:
	# The discovery curve is monotone between user actions; eleven recent
	# slots cover the complete flutter period, even after a huge time jump.
	for beat in range(maxi(first,last-10),last+1):
		active.peak=maxi(int(active.peak),_registered_viewers(active,beat))

static func _count_batch_range(active: Dictionary,first: int,last: int) -> int:
	if last<first:return 0
	var count := last-first+1
	var base := int(active.audience_base)
	var anchor := int(active.audience_beat)
	var step := _arrival_step(base)
	for threshold: int in LIVE_THRESHOLDS:
		if base+_discover(base)<threshold:continue
		var crosses := anchor+ceili(float(maxi(0,threshold-base))/float(step))
		count+=maxi(0,last-maxi(first,crosses)+1)
	return count

static func _live_defaults(active: Dictionary,now: int) -> bool:
	# Version-1 streams originally saved the last eight plain author/text
	# pairs. Keep the existing interaction, chat, counters and votes. No
	# invented retroactive messages from before the app upgrade.
	if active.has("chat_total"):return false
	var beat:=_live_beat(active,now)
	active["webcam"]=true
	active["chat_cursor"]=beat
	active["audience_beat"]=beat
	active["audience_base"]=clampi(int(active.viewers),1,20_000)
	active["chat_total"]=0
	active["viewer_messages"]=0
	active["host_replies"]=0
	var old: Array=active.chat
	active.chat=[]
	for row: Dictionary in old:
		_line(active,String(row.author),String(row.text),int(active.at))
	return true

static func _line(active: Dictionary,author: String,text: String,at: int,kind: String="viewer") -> void:
	active.chat_total=_cap_add(int(active.chat_total),1)
	if kind=="viewer":active.viewer_messages=_cap_add(int(active.viewer_messages),1)
	var chat: Array=active.chat
	# Actions may land between batch ticks. Never report a line earlier than
	# the previous line while preserving the game minute a batch was due.
	var ordered_at := maxi(int(chat.back().at),at) if not chat.is_empty() else at
	chat.append({"id":int(active.chat_total),"at":ordered_at,"kind":kind,"author":author,"text":text})
	if chat.size()>LIVE_CHAT_CAP:chat.pop_front()

static func _viewer_line(active: Dictionary,beat: int,index: int) -> void:
	var anchor:=int(active.at)
	var topic:=String(active.topic)
	var author:=String(LIVE_HANDLES[(anchor*7+beat*11+index*5)%LIVE_HANDLES.size()])
	var library: Array=LIVE_PHRASES[topic]
	var phrase:=String(library[(anchor*3+beat*7+index*3)%library.size()])
	if index==0 and beat%4==0:
		if not bool(active.webcam):
			phrase=String(LIVE_CAMERA_OFF[(anchor+beat/4)%LIVE_CAMERA_OFF.size()])
		elif active.challenge_state=="chosen":
			phrase=String(LIVE_DURING_CHALLENGE[(anchor+beat/4)%LIVE_DURING_CHALLENGE.size()])
	var at:=anchor+beat*LIVE_BATCH_MINUTES
	_line(active,author,phrase,at)

static func _live_progress(active: Dictionary,now: int) -> bool:
	if active.is_empty():return false
	var changed := _live_defaults(active,now)
	var cursor:=int(active.chat_cursor)
	var latest:=_live_beat(active,now)
	if latest<=cursor:return changed
	var first:=cursor+1
	# Bound work, but account for every skipped message. Even at one line
	# per slot the newest 24 slots are sufficient to recreate the whole tail.
	var visible_first:=maxi(first,latest-LIVE_CHAT_CAP+1)
	var erased:=_count_batch_range(active,first,visible_first-1)
	if erased>0:
		active.chat_total=_cap_add(int(active.chat_total),erased)
		active.viewer_messages=_cap_add(int(active.viewer_messages),erased)
		active.chat.clear()
	for beat in range(visible_first,latest+1):
		for index in _pace(_scene_viewers(active,beat)):
			_viewer_line(active,beat,index)
	active.chat_cursor=latest
	active.viewers=_registered_viewers(active,latest)
	_remember_peak(active,first,latest)
	return true

static func _live_choice(active: Dictionary,arg: String,gain: int,now: int) -> void:
	var recent: Array=active.responses
	recent.append(arg)
	if recent.size()>LIVE_RESPONSE_CAP:recent.pop_front()
	active.round=_cap_add(int(active.round),1)
	var beat:=_live_beat(active,now)
	# Continue from the existing discovery curve, then start the next segment
	# from the new group. The instantaneous wave is visual, never compounded.
	active.audience_base=mini(20_000,_scene_viewers(active,beat)+gain)
	active.audience_beat=beat
	active.viewers=_registered_viewers(active,beat)
	active.peak=maxi(int(active.peak),int(active.viewers))

static func _can_end_live(active: Dictionary,now: int) -> bool:
	return int(active.round)>0 or maxi(0,now-int(active.at))>=LIVE_BATCH_MINUTES

static func _live_reply(value: Variant) -> String:
	if not value is String:return ""
	var text:=String(value).replace("\n"," ").replace("\r"," ").replace("\t"," ").strip_edges()
	if text.is_empty() or text.length()>120:return ""
	for character in text:
		if character.unicode_at(0)<32:return ""
	return text

func _live(p: Dictionary,id: String,value: Variant,arg: String,now: int) -> Dictionary:
	var active: Dictionary=p.active
	if id=="start":
		if not active.is_empty():return _deny("Эфир уже идёт.")
		var option:=_one(LIVE_TOPICS,arg)
		if option.is_empty():return _deny("Выбери тему прямого эфира.")
		var viewers:=23+mini(1200,int(p.stats.followers))*2+_gear("mic")*5
		active={"title":option.title,"topic":arg,"topics":[arg],"at":now,"round":0,
			"viewers":viewers,"peak":viewers,"chat":[],"responses":[],
			"challenge":"Покажи за минуту, как устроено твоё рабочее место.",
			"challenge_state":"offered","challenge_votes":_challenge_votes(viewers,arg),
			"webcam":true,"chat_cursor":0,"audience_beat":0,"audience_base":viewers,
			"chat_total":0,"viewer_messages":0,"host_replies":0}
		_line(active,"Лис в чате","Слышно хорошо. Привет, One!",now)
		_line(active,"Мила",String(active.challenge),now)
		p.active=active
		return _ok("Эфир начался. Виртуальная камера включена.",1)
	if active.is_empty():return _deny("Сначала начни прямой эфир.")
	# Reject invalid actions before any opportunistic clock adjustment, so a
	# stale control cannot mutate a save or produce phantom chat.
	match id:
		"webcam":
			if not value is bool:return _deny("Выбери состояние камеры.")
			if bool(active.get("webcam",true))==value:return _deny("Камера уже в этом состоянии.")
			_live_progress(active,now)
			active.webcam=value
			var state_text:="Виртуальная камера включена." if value else "Виртуальная камера выключена."
			_line(active,"Эфир",state_text,now,"system")
			return _ok(state_text)
		"reply":
			var reply:=_live_reply(value)
			if reply.is_empty():return _deny("Напиши сообщение от 1 до 120 символов.")
			_live_progress(active,now)
			active.host_replies=_cap_add(int(active.host_replies),1)
			var gain:=maxi(1,7-mini(6,int(active.host_replies)/3))
			_live_choice(active,"reply",gain,now)
			_line(active,"One",reply,now,"host")
			var library: Array=LIVE_REPLY_PHRASES[String(active.topic)]
			var index:=int(active.host_replies)%library.size()
			_line(active,String(LIVE_HANDLES[(int(active.at)+int(active.round)*5)%LIVE_HANDLES.size()]),String(library[index]),now)
			return _ok("Сообщение добавлено в чат эфира.",1)
		"topic":
			var option:=_one(LIVE_TOPICS,arg)
			if option.is_empty() or active.topic==arg:return _deny("Выбери другую тему.")
			_live_progress(active,now)
			active.topic=arg
			var unseen: bool=arg not in active.topics
			if unseen:active.topics.append(arg)
			_live_choice(active,"topic:"+arg,11 if unseen else 2,now)
			if active.challenge_state=="offered":active.challenge_votes=_challenge_votes(int(active.viewers),arg)
			_line(active,"Эфир","Новая тема: %s." % option.title,now,"system")
			_viewer_line(active,_live_beat(active,now),0)
			return _ok("Тема изменена прямо в эфире.",3)
		"respond":
			if _one(LIVE_CHOICES,arg).is_empty():return _deny("Выбери реакцию на чат.")
			if arg in ["challenge","decline"] and active.challenge_state!="offered":return _deny("Решение по челленджу уже принято.")
			_live_progress(active,now)
			var repeat: bool=arg in active.responses
			var gain := 0
			match arg:
				"answer":
					gain=16 if active.topic=="chat" else 10
					var library: Array=LIVE_REPLY_PHRASES[String(active.topic)]
					_line(active,"Лис в чате",String(library[int(active.round)%library.size()]),now)
				"demo":
					gain=18 if active.topic=="setup" else 12
					if active.challenge_state=="chosen":
						active.challenge_state="done"
						gain+=13
						_line(active,"Мила","Челлендж выполнен! Теперь вижу, как всё устроено.",now)
					else:_line(active,"Антон","Классно, что показала процесс, а не только результат.",now)
				"decline":
					active.challenge_state="declined"
					gain=5
					_line(active,"Лис в чате","Хорошо, продолжим обычный эфир.",now)
				"challenge":
					active.challenge_state="chosen"
					gain=17 if active.topic=="challenge" else 10
					_line(active,"Мила","Круто! Покажи, как ты это делаешь.",now)
			_live_choice(active,arg,floori(float(gain)*.52) if repeat else gain,now)
			return _ok("Зрители отреагировали в чате.",4)
		"end":
			if not _can_end_live(active,now):return _deny("Ответь чату или дай зрителям две игровые минуты.")
			_live_progress(active,now)
			var duration:=maxi(1,now-int(active.at))
			var views:=_cap_add(int(active.peak),mini(600,int(active.round)*12)+mini(2500,duration*2))
			var followers:=maxi(1,floori(float(active.viewers)*(.112 if active.challenge_state=="done" else .066)))
			var result:="Челлендж выполнен" if active.challenge_state=="done" else "Эфир завершён"
			var chat: Array=active.chat
			_history(p.history,{"title":active.title,"at":now,"duration":duration,"views":views,
				"viewers":active.viewers,"peak":active.peak,"responses":active.responses.duplicate(),
				"topics":active.topics.duplicate(),"followers":followers,"challenge":active.challenge_state,"result":result,
				"chat_total":int(active.chat_total),"viewer_messages":int(active.viewer_messages),
				"host_replies":int(active.host_replies),"chat":chat.slice(maxi(0,chat.size()-LIVE_ARCHIVE_CAP)).duplicate(true)})
			_tally(p.stats,views,0,followers,1)
			p.active={}
			return _ok("Эфир завершён. Итоги и переписка сохранены.",1)
	return _deny("В «Эфире» нет такого действия.")

func advance(now: int) -> bool:
	if life==null:return false
	var all: Variant=life.s.get("social")
	if not all is Dictionary or not all.has("rev"):return false
	var changed:=false
	var short: Dictionary=all.iskra
	for item: Dictionary in short.history:
		if _short_progress(short,item,now):changed=true
	if _feed_progress(all.lenta,now):changed=true
	if _live_progress(all.efir.active,now):changed=true
	if changed:all.rev=_cap_add(int(all.rev),1)
	return changed

## Optional version-1 save member. Reject corrupt records before a snapshot
## reaches either view or a time hook. All lists have small explicit bounds.
static func fields_are_valid(raw: Variant, minute: int) -> bool:
	if not raw is Dictionary:return false
	if raw.is_empty():return true
	if raw.size()!=6 or not _int(raw.get("schema"),1,1) or not _int(raw.get("rev")):return false
	for id: String in IDS:
		var p: Variant=raw.get(id)
		if not p is Dictionary or not _valid_stats(p.get("stats")):return false
		var history: Variant=p.get("history")
		if not history is Array or history.size()>HISTORY_CAP:return false
		var last:=-1
		for row in history:
			if not _valid_row(id,row,minute) or int(row.at)<last:return false
			last=int(row.at)
		match id:
			"kadr":
				if not _valid_vlog(p.get("draft"),minute):return false
			"iskra":
				if not _valid_short(p.get("draft"),minute):return false
			"lenta":
				if not _valid_feed(p,minute):return false
			"efir":
				if not _valid_live(p.get("active"),minute):return false
	return true

static func _int(value: Variant, low: int=0, high: int=MAX_COUNT) -> bool:
	return value is int and value>=low and value<=high

static func _str(value: Variant, limit: int=64) -> bool:
	return value is String and value.length()<=limit

static func _pick(value: Variant, options: Array) -> bool:
	return value is String and not _one(options,value).is_empty()

static func _valid_stats(stats: Variant) -> bool:
	if not stats is Dictionary or stats.size()!=4:return false
	for k in ["views","likes","followers","posts"]:
		if not _int(stats.get(k)):return false
	return true

static func _valid_vlog(draft: Variant, minute: int) -> bool:
	if not draft is Dictionary or not draft.get("clips") is Array or not draft.get("assembled") is bool:return false
	if not draft.get("cover") is String or (draft.cover!="" and not _pick(draft.cover,COVERS)):return false
	if draft.clips.size()>3 or (draft.assembled and draft.clips.size()!=3):return false
	var seen: Array[String]=[]
	for clip in draft.clips:
		if not clip is Dictionary or not _pick(clip.get("id"),CLIPS) or clip.id in seen:return false
		if not _str(clip.get("title")) or not _int(clip.get("seconds"),1,60) or not _int(clip.get("quality"),15,100):return false
		if not _int(clip.get("at"),0,minute):return false
		seen.append(clip.id)
	return true

static func _valid_short(draft: Variant, minute: int) -> bool:
	if not draft is Dictionary:return false
	if draft.is_empty():return true
	if not _pick(draft.get("format"),SHORTS) or not _int(draft.get("at"),0,minute) or not _str(draft.get("trend")):return false
	var hook: Variant=draft.get("hook")
	return hook is String and (hook=="" or _pick(hook,HOOKS))

static func _response_ok(value: Variant) -> bool:
	return value is String and (_pick(value,LIVE_CHOICES) or value in ["reply","topic:chat","topic:setup","topic:challenge"])

static func _valid_chat(chat: Variant, max_rows: int, first_at: int, last_at: int, total: int = -1) -> bool:
	if not chat is Array or chat.size()>max_rows:return false
	var previous_id := 0
	var previous_at := first_at
	for line in chat:
		if not line is Dictionary or not _str(line.get("author")) or not _str(line.get("text"),240):return false
		if total<0:continue
		if not _str(line.get("kind")) or line.kind not in ["viewer","host","system"]:return false
		if not _int(line.get("id"),previous_id+1,total) or not _int(line.get("at"),previous_at,last_at):return false
		previous_id=int(line.id)
		previous_at=int(line.at)
	return true

static func _valid_chat_totals(data: Dictionary) -> bool:
	if not _int(data.get("chat_total")):return false
	var total := int(data.chat_total)
	if not _int(data.get("viewer_messages"),0,total) or not _int(data.get("host_replies"),0,total):return false
	return int(data.viewer_messages)+int(data.host_replies)<=total

static func _valid_live(active: Variant, minute: int) -> bool:
	if not active is Dictionary:return false
	if active.is_empty():return true
	if not _str(active.get("title")) or not _pick(active.get("topic"),LIVE_TOPICS) or not _int(active.get("at"),0,minute):return false
	if not _int(active.get("round")) or not _int(active.get("viewers")) or not _int(active.get("peak"),int(active.viewers)):return false
	if not _str(active.get("challenge"),220) or not _str(active.get("challenge_state")) or active.challenge_state not in ["offered","chosen","done","declined"]:return false
	var votes: Variant=active.get("challenge_votes")
	if not votes is Array or votes.size()!=2 or not _int(votes[0]) or not _int(votes[1]):return false
	var topics: Variant=active.get("topics")
	if not topics is Array or topics.is_empty() or topics.size()>3:return false
	for topic in topics:
		if not _pick(topic,LIVE_TOPICS):return false
	var modern: bool = active.has("chat_total")
	var responses: Variant=active.get("responses")
	if not responses is Array or responses.size()!=mini(int(active.round),LIVE_RESPONSE_CAP):return false
	for response in responses:
		if not _response_ok(response):return false
	if not modern:
		# Old active streams used at most four replies and plain chat lines.
		return int(active.round)<=4 and _valid_chat(active.get("chat"),8,int(active.at),minute)
	if not active.get("webcam") is bool or not _valid_chat_totals(active):return false
	if not _int(active.get("chat_cursor"),0,_live_beat(active,minute)) or not _int(active.get("audience_beat"),0,int(active.chat_cursor)):return false
	if not _int(active.get("audience_base"),1,20_000) or int(active.host_replies)>int(active.round):return false
	return _valid_chat(active.get("chat"),LIVE_CHAT_CAP,int(active.at),minute,int(active.chat_total))

static func _valid_poll(poll: Variant, minute: int) -> bool:
	if not poll is Dictionary:return false
	if poll.is_empty():return true
	if not _pick(poll.get("id"),POLLS) or not _str(poll.get("question")) or not _int(poll.get("at"),0,minute):return false
	if not poll.get("options") is Array or poll.options.size()!=2 or not _str(poll.options[0]) or not _str(poll.options[1]):return false
	return poll.get("votes") is Array and poll.votes.size()==2 and _int(poll.votes[0],0,65) and _int(poll.votes[1],0,65)

static func _valid_feed(p: Dictionary, minute: int) -> bool:
	for k in ["regulars","days"]:
		if not _int(p.get(k)):return false
	for k in ["last_day","photo_day"]:
		if not _int(p.get(k),-1,minute):return false
	if not p.get("claimed") is bool or not p.get("photos") is Array or p.photos.size()>2:return false
	var draft: Variant=p.get("draft")
	var hint: Variant=p.get("recommendation")
	if not draft is Dictionary or not _pick(draft.get("location"),PHOTO_LOCATIONS) or not _pick(draft.get("composition"),COMPOSITIONS):return false
	if not hint is Dictionary or (not hint.is_empty() and (not _pick(hint.get("subject"),PHOTOS) or not _str(hint.get("message"),240))):return false
	for photo in p.photos:
		if not _pick(photo,PHOTOS):return false
	var active: Variant=p.get("active")
	if not active is Dictionary:return false
	if active.is_empty():return true
	if not _pick(active.get("id"),STORIES) or not _str(active.get("title")) or not _int(active.get("views")):return false
	if not _int(active.get("at"),0,minute) or not _int(active.get("until"),int(active.at),MAX_MINUTE) or active.until!=int(active.at)+DAY:return false
	return _valid_poll(active.get("poll"),minute)

static func _valid_row(id: String,row: Variant,minute: int) -> bool:
	if not row is Dictionary or not _str(row.get("title")) or not _int(row.get("at"),0,minute) or not _int(row.get("views")) or not _int(row.get("followers")):return false
	match id:
		"kadr":
			if not _int(row.get("likes")) or not _int(row.get("quality"),15,100) or not _pick(row.get("cover"),COVERS) or not row.get("scenes") is Array or row.scenes.size()!=3:return false
			if row.has("channel_id") and not _int(row.channel_id,1):return false
			var previous:=int(row.views)
			var used: Array[String]=[]
			for scene in row.scenes:
				if not scene is Dictionary or not _pick(scene.get("id"),CLIPS) or scene.id in used or not _str(scene.get("title")):return false
				for key in ["entered","continued","rewatches","dropoff"]:
					if not _int(scene.get(key),0,previous):return false
				if scene.entered!=previous or scene.continued+scene.dropoff!=previous or not _int(scene.get("seconds"),1,60):return false
				if not _int(scene.get("quality"),15,100) or not _int(scene.get("retention"),0,100):return false
				previous=int(scene.continued)
				used.append(scene.id)
		"iskra":
			if not _pick(row.get("format"),SHORTS) or not _pick(row.get("hook"),HOOKS) or not _str(row.get("trend")):return false
			if not row.get("fresh_trend") is bool or not _int(row.get("potential"),int(row.views)) or not _int(row.get("likes")):return false
		"lenta":
			if not _int(row.get("likes")) or not _str(row.get("kind")):return false
			if row.kind=="photo":
				if not _pick(row.get("id"),PHOTOS) or not _pick(row.get("location"),PHOTO_LOCATIONS) or not _pick(row.get("composition"),COMPOSITIONS) or not row.get("recommended") is bool:return false
			elif row.kind=="story":
				if not _pick(row.get("id"),STORIES) or not _valid_poll(row.get("poll"),minute):return false
			else:return false
		"efir":
			if not _int(row.get("duration"),1,MAX_MINUTE) or not _int(row.get("viewers")) or not _int(row.get("peak"),int(row.viewers)):return false
			if not _str(row.get("challenge")) or row.challenge not in ["offered","chosen","done","declined"] or not _str(row.get("result")):return false
			var modern: bool = row.has("chat_total")
			if not row.get("responses") is Array or row.responses.size()>(LIVE_RESPONSE_CAP if modern else 4):return false
			if not modern and row.responses.is_empty():return false
			if not row.get("topics") is Array or row.topics.is_empty() or row.topics.size()>3:return false
			for r in row.responses:
				if not _response_ok(r):return false
			for topic in row.topics:
				if not _pick(topic,LIVE_TOPICS):return false
			if modern and (not _valid_chat_totals(row) or not _valid_chat(row.get("chat"),LIVE_ARCHIVE_CAP,maxi(0,int(row.at)-int(row.duration)),int(row.at),int(row.chat_total))):return false
	return true
