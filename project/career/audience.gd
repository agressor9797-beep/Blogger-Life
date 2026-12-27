extends RefCounted
## Pure, bounded audience model. Receives old or new publication dictionaries
## and adds no required save keys. Only future publications store a cohort.
const WINDOW := 4
const TREND_START := 76

static func recent(pubs: Array) -> Array[Dictionary]:
	var sample: Array[Dictionary] = []
	for i in range(pubs.size()-1, maxi(-1,pubs.size()-1-WINDOW), -1):
		var release: Variant = pubs[i]
		if release is Dictionary and not String(release.get("topic","")).is_empty():
			sample.append(release)
	return sample

static func reputation(sample: Array[Dictionary], names: Dictionary) -> Dictionary:
	var counts := {}
	var labels: Array[String] = []
	for release in sample:
		var topic := String(release.get("topic",""))
		counts[topic] = int(counts.get(topic,0))+1
		labels.append(String(names.get(topic,topic)))
	var focus := ""
	var best := 1
	var tied := false
	for topic in counts:
		var n := int(counts[topic])
		if n>best:
			best=n; focus=String(topic); tied=false
		elif n==best:
			tied=true
	if tied:
		focus=""
	return {"focus":focus,"name":String(names.get(focus,"")), "count":best if not focus.is_empty() else 0,
		"sample":sample.size(),"topics":labels,"window":WINDOW}

static func plan(sample: Array[Dictionary], topic: String, idea: String, interest: int) -> Dictionary:
	var same_count := 0
	var different_ideas := {}
	for release in sample:
		if String(release.get("topic","")) != topic:
			continue
		same_count+=1
		var previous := String(release.get("idea",""))
		if not previous.is_empty() and previous!=idea:
			different_ideas[previous]=true
	# Split a common base into returning and new cohorts. The boosts act on
	# their own cohorts; neither taking a new direction nor staying in a
	# niche subtracts reach. Forecasts are for today's interest, not a promise.
	var continuity := .20*mini(different_ideas.size(),3)
	var novelty := .12 if same_count==0 and sample.size()>=2 else .0
	var trend := clampf((interest-TREND_START+1)*.004,.0,.08)
	var returning_base := .075*sample.size()
	var returning_weight := returning_base*(1.+continuity)
	var discovery_weight := (1.-returning_base)*(1.+novelty+trend)
	var reach := returning_weight+discovery_weight
	var shares := clampi(roundi(1000.*returning_weight/reach),0,1000)
	var new_bonus_pct := roundi(100.*(novelty+trend))
	var return_bonus_pct := roundi(100.*continuity)
	var clue := ""
	var why := ""
	var cue := ""
	if return_bonus_pct>0:
		clue="Продолжение темы: больше вернувшихся зрителей."
		why="Новый сюжет в знакомой зрителям теме помог вернуть аудиторию."
		cue="Сработала серия."
	elif novelty>0.:
		clue="Новая тема для канала: больше новых зрителей."
		why="Тема отличается от недавних выпусков и помогла найти новых зрителей."
		cue="Новая тема расширила охват."
	if trend>0.:
		clue+=" Тема в тренде." if not clue.is_empty() else "Тема в тренде: больше новых зрителей."
		why+=" Тренд привлёк новых зрителей." if not why.is_empty() else "Тема в тренде и привлекла новых зрителей."
		if cue.is_empty():
			cue="Сработал интерес к теме."
	if why.is_empty():
		why="Это первый выпуск канала." if sample.is_empty() else "Публикация получила обычный прогноз охвата."
	return {"factor":reach,"return_share":shares,"return_boost":return_bonus_pct,
		"discovery_boost":new_bonus_pct,"hint":clue,"reason":why,"cue":cue}

static func views_by_cohort(video: Dictionary) -> Dictionary:
	var data: Variant = video.get("audience",{})
	if not data is Dictionary or not data.has("return_share"):
		return {"tracked":false}
	var total := maxi(0,int(video.get("views",0)))
	var existing := floori(float(total)*clampi(int(data.get("return_share",0)),0,1000)/1000.)
	return {"tracked":true,"title":String(video.get("title","")),"returning":existing,
		"new":total-existing,"reason":String(data.get("reason","")),
		"return_boost":int(data.get("return_boost",0)),"discovery_boost":int(data.get("discovery_boost",0))}
