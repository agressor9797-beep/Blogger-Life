extends RefCounted
## Scripted, simulated readers. Their reactions are fixed at publication and
## only become visible when comments accrue. No randomness or outside service.
const WINDOW := 8
const FEED_LIMIT := 3
const REQUEST_LIMIT := 3
const LEAD := "Марта Монтирует"
const READERS := {"games":"Илья до титров","talk":"Вера слушает","reviews":"Саша крупным планом",
	"react":"Вера слушает","vlog":"Нина у окна"}
const SECOND_VOICE := {
	"games":"В следующий раз оставь и неудачную попытку. Такие моменты я и жду.",
	"talk":"Нравится, когда есть конкретный пример. Так проще примерить совет на себя.",
	"reviews":"Спасибо, что не спешишь с выводом. Мне полезно знать, что не сработало.",
	"react":"Мне интереснее всего момент, где ты поменяла мнение.",
	"vlog":"Люблю фрагменты между делами: в них чувствуется сама квартира."}
# Each ask pairs with a concrete optional draft. IDs describe a persistent
# subject for the existing anti-repeat rule, while request IDs identify posts.
const PROMPTS := {
	"games":[["games_miss","Один игровой промах и как я его исправила","Покажешь, как исправила один из промахов?"],
		["games_retry","Повторяю один сложный момент без подсказок","Попробуешь один сложный момент без подсказок?"]],
	"talk":[["talk_example","Один совет, который я проверила за день","Покажешь, как этот совет работает в обычный день?"],
		["talk_opposite","Совет, который у меня не сработал","Расскажешь, какой похожий совет тебе не помог?"]],
	"reviews":[["review_after","Повторный обзор после недели использования","Проверишь эту вещь ещё раз после недели использования?"],
		["review_detail","Одна деталь, которая меняет выбор","Покажешь одну деталь, которая повлияла на твой выбор?"]],
	"react":[["react_recheck","Что оказалось правдой после повторной проверки","Проверишь совет второй раз и сравнишь результат?"],
		["react_counter","Разбираю возражение к прошлому выпуску","Разберёшь самое убедительное возражение к этому выпуску?"]],
	"vlog":[["vlog_start","Что осталось за кадром моего утра","Снимешь, что обычно остаётся за кадром твоего утра?"],
		["vlog_after","Мой вечер после съёмки","Покажешь, как проводишь вечер после съёмки?"]],
	"desk":[["vlog_desk_order","Раскладываю вещи на столе перед съёмкой","Покажешь, в каком порядке раскладываешь вещи перед записью?"],
		["vlog_desk_kit","Три детали на моём рабочем столе","Покажешь три вещи на столе, без которых не начинаешь съёмку?"]],
	"presenter":[["vlog_presenter_ritual","Как я настраиваюсь перед камерой","Расскажешь, как настраиваешься перед записью?"],
		["vlog_presenter_take","Одна история из неудачного дубля","Расскажешь, что делаешь, когда дубль не удался?"]]}
const FOCUS_LINES := {"desk":"Когда показала рабочий стол, стало понятнее, чем ты снимаешь.",
	"presenter":"Ты осталась в кадре, и получилось как разговор, а не обзор техники."}

static func _short(words: String, cap: int = 33) -> String:
	return words if words.length()<=cap else words.substr(0,cap-1)+"…"

static func _look_back(archives: Array, topic: String) -> Dictionary:
	for i in range(archives.size()-1,maxi(-1,archives.size()-1-WINDOW),-1):
		var release: Dictionary = archives[i]
		if String(release.get("topic",""))==topic:
			return release
	return archives.back() if not archives.is_empty() else {}

static func compose(archives: Array, draft: Dictionary, title: String) -> Dictionary:
	var id := int(draft.get("id",0))
	var topic := String(draft.get("topic",""))
	var focus := String(draft.get("vlog_focus","")) if topic=="vlog" else ""
	if not FOCUS_LINES.has(focus):
		focus=""
	var source := _look_back(archives,topic)
	var replied: Dictionary = draft.get("viewer_request",{})
	var entry: Array = PROMPTS.get(focus if not focus.is_empty() else topic,PROMPTS["vlog"])
	var proposal: Array = entry[posmod(id,entry.size())]
	if String(replied.get("subject",""))==String(proposal[0]):
		proposal=entry[posmod(id+1,entry.size())]
	var intro := "Люблю выпуски с одной понятной мыслью."
	var follow_up_to := 0
	if not replied.is_empty():
		intro="Спасибо, что сняла ответ после «%s»." % _short(String(replied.get("source_title","выпуска")))
		follow_up_to=int(replied.get("source_id",0))
	elif not source.is_empty():
		intro="Помню «%s» и ждала ещё один выпуск." % _short(String(source.get("title","прошлый выпуск")))
		follow_up_to=int(source.get("id",0))
	if not focus.is_empty():
		# Precisely reflect a real, frozen recording choice. Do not infer this
		# from framing, gear, theme, or missing legacy metadata.
		intro=intro+" "+String(FOCUS_LINES[focus]) if not source.is_empty() or not replied.is_empty() else String(FOCUS_LINES[focus])
	var request := {"id":"viewer:%d" % id,"subject":String(proposal[0]),"name":String(proposal[1]),
		"author":LEAD,"topic":topic,"source_id":id,"source_title":title,"ask":String(proposal[2])}
	var posts := [
		{"author":LEAD,"text":intro+" "+String(proposal[2]),"reference_id":follow_up_to},
		{"author":String(READERS.get(topic,"Нина у окна")),"text":String(SECOND_VOICE.get(topic,SECOND_VOICE["vlog"]))}]
	return {"posts":posts,"request":request,"answered":String(replied.get("id","")),"vlog_focus":focus}

static func line(video: Dictionary, index: int) -> String:
	var data: Dictionary = video.get("live_audience",{})
	var posts: Array = data.get("posts",[])
	if index<0 or index>=posts.size():
		return ""
	var post: Dictionary = posts[index]
	return "%s: %s"%[String(post.author),String(post.text)]

static func digest(archives: Array, draft: Dictionary) -> Dictionary:
	var feed: Array[Dictionary] = []
	var requests: Array[Dictionary] = []
	var taken := {}
	var active: Dictionary = draft.get("viewer_request",{})
	if active.has("id"):
		taken[String(active.id)]=true
	for i in range(archives.size()-1,maxi(-1,archives.size()-1-WINDOW),-1):
		var release: Dictionary = archives[i]
		var live: Dictionary = release.get("live_audience",{})
		var answered := String(live.get("answered",""))
		if not answered.is_empty():
			taken[answered]=true
		var matured := int(release.get("comments",0))
		if matured<1:
			continue
		var posts: Array = live.get("posts",[])
		for j in mini(matured,posts.size()):
			if feed.size()>=FEED_LIMIT:
				break
			var post: Dictionary = posts[j].duplicate(true)
			post["video_title"]=String(release.get("title",""))
			post["video_id"]=int(release.get("id",0))
			feed.append(post)
		var proposal: Dictionary = live.get("request",{})
		if not proposal.is_empty() and not taken.has(String(proposal.get("id",""))) and requests.size()<REQUEST_LIMIT:
			requests.append(proposal.duplicate(true))
	return {"posts":feed,"requests":requests}
