extends RefCounted
## Offline clipboard transport. The checkpoint payload uses the existing
## validated A/B snapshot format; no object deserialization or external storage.
const WardrobeMigration = preload("res://career/wardrobe_migration61.gd")
const PREFIX := "BLA57-SAVE-1"
const MAX_TEXT_CHARS := 384 * 1024
const MAX_SNAPSHOT_BYTES := 32 * 1024 * 1024
const MAX_NUMBER := 9000000000000
const TOPICS := ["games","talk","reviews","react","vlog"]
const HYGIENE_ACTION_MINUTES := {"toilet": 6, "shower": 12}
const APPEARANCE_LIMITS := {"aster_color":3,"skin":5,"eye":3,"hair":4,"hue":8,"tips":8,"color":10,"trouser":10,"trainer":10,
	"linen":10,"leather":10,"strap":10,"quality":3,"foot":4,"vest":4,"denims":5,"hosiery":2,"hosiery_color":2}
const APPEARANCE_SLIDERS := ["roots","ombre","length","volume","density","waist","hip","shoulder","height",
	"weight","muscle","face","eyeSize","lips","nose","chin","jaw","cheekHeight","cheeks","chinWidth",
	"eyeTilt","spacing","browHeight","arch","noseLength","noseWidth","mouth","chest","chestLift","chestSpacing","seatCurve","seatLift","arms","legs","legLength","torso"]

static func failure(message: String) -> Dictionary:
	return {"ok":false,"message":message}

static func encode(snapshot: PackedByteArray) -> Dictionary:
	if snapshot.size()<36 or snapshot.size()>MAX_SNAPSHOT_BYTES:
		return failure("Сохранение превышает допустимый размер.")
	var compressed:=snapshot.compress(FileAccess.COMPRESSION_DEFLATE)
	if compressed.is_empty():return failure("Не удалось подготовить код переноса.")
	var text:="%s:%d:%s" % [PREFIX,snapshot.size(),Marshalls.raw_to_base64(compressed)]
	if text.length()>MAX_TEXT_CHARS:
		return failure("Сохранение слишком велико для переноса через буфер обмена.")
	return {"ok":true,"message":"Код переноса готов.","text":text}

static func decode(text: String) -> Dictionary:
	if text.length()>MAX_TEXT_CHARS:
		return failure("Код переноса слишком длинный.")
	var pieces:=text.strip_edges().split(":",true,2)
	if pieces.size()!=3 or pieces[0]!=PREFIX:
		return failure("Неизвестный формат кода переноса.")
	if pieces[1].length()>8 or not pieces[1].is_valid_int():
		return failure("Код повреждён или скопирован не полностью.")
	var size:=int(pieces[1])
	if str(size)!=pieces[1] or size<36 or size>MAX_SNAPSHOT_BYTES:
		return failure("Недопустимый размер сохранения в коде.")
	var b64:=pieces[2]
	if b64.is_empty() or b64.length()%4!=0:
		return failure("Код повреждён или скопирован не полностью.")
	var content_end:=b64.length()
	while content_end>0 and b64[content_end-1]=="=":content_end-=1
	if b64.length()-content_end>2 or content_end<2:
		return failure("Код повреждён или скопирован не полностью.")
	for i in content_end:
		var c:=b64.unicode_at(i)
		if not ((c>=65 and c<=90) or (c>=97 and c<=122) or (c>=48 and c<=57) or c==43 or c==47):
			return failure("В коде переноса есть недопустимые символы.")
	var compressed:=Marshalls.base64_to_raw(b64)
	if compressed.is_empty() or Marshalls.raw_to_base64(compressed)!=b64:
		return failure("Код повреждён или скопирован не полностью.")
	var snapshot:=compressed.decompress(size,FileAccess.COMPRESSION_DEFLATE)
	if snapshot.size()!=size:
		return failure("Не удалось полностью прочитать сохранение из кода.")
	return {"ok":true,"snapshot":snapshot}

static func integer(v: Variant, low: int=0, high: int=MAX_NUMBER) -> bool:
	return v is int and v>=low and v<=high

static func number(v: Variant, low: float=0., high: float=100.) -> bool:
	return (v is float or v is int) and is_finite(float(v)) and float(v)>=low and float(v)<=high

static func plain_tree(v: Variant) -> bool:
	# Traversal budget is independent of compressed sizes and application state.
	var pending:Array=[[v,0]]
	var budget:=240000
	while not pending.is_empty():
		var node:Array=pending.pop_back()
		var value:Variant=node[0]
		var depth:int=node[1]
		budget-=1
		if budget<0 or depth>20:return false
		match typeof(value):
			TYPE_DICTIONARY:
				if value.size()>budget-pending.size():return false
				for k in value:
					if not k is String or k.length()>256:return false
					pending.append([value[k],depth+1])
			TYPE_ARRAY:
				if value.size()>budget-pending.size():return false
				for x in value:pending.append([x,depth+1])
			TYPE_STRING, TYPE_STRING_NAME:
				if str(value).length()>16384:return false
			TYPE_FLOAT:
				if not is_finite(value):return false
			TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_COLOR, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4:
				pass
			_:return false
	return true

static func appearance(v: Variant) -> bool:
	if not v is Dictionary:return false
	if not WardrobeMigration.valid_legacy_flag(v):return false
	if v.has("outfit") and (not v.outfit is String or v.outfit not in ["aster","ivory"]):return false
	for set_id in ["rehearsal62","pinkcozy","kittydreams"]:
		if v.has(set_id) and not v[set_id] is bool:return false
	if v.has("name") and (not v.name is String or v.name.length()>28):return false
	for key in v:
		if APPEARANCE_LIMITS.has(key) and not integer(v[key],0,APPEARANCE_LIMITS[key]):return false
		if key in APPEARANCE_SLIDERS and not integer(v[key],0,100):return false
		if (key.begins_with("batch_") and (key.ends_with("_primary") or key.ends_with("_detail"))) and not integer(v[key],0,10):return false
	return true

static func request_is_valid(info: Variant) -> bool:
	if not info is Dictionary:return false
	if info.is_empty():return true
	for k in ["id","subject","name","author","source_title","ask"]:
		if not info.get(k) is String:return false
	return info.get("topic") in TOPICS and integer(info.get("source_id"),1)

static func audience_is_valid(info: Variant) -> bool:
	if not info is Dictionary or not info.get("posts",[]) is Array or not request_is_valid(info.get("request",{})):return false
	if not info.get("answered","") is String or info.get("vlog_focus","") not in ["","desk","presenter"]:return false
	var posts:Array=info.get("posts",[])
	if posts.size()>16:return false
	for post in posts:
		if not post is Dictionary or not post.get("author") is String or not post.get("text") is String:return false
		if post.has("reference_id") and not integer(post.reference_id):return false
	return true

# Optional in every pre-hygiene version-1 snapshot. The model supplies defaults on load.
static func hygiene_fields_are_valid(s: Dictionary) -> bool:
	return (not s.has("hygiene") or number(s.hygiene)) and (not s.has("towel_mode") or s.towel_mode is bool)

static func personal_action_is_valid(personal: Variant, minute: int) -> bool:
	if not personal is Dictionary:return false
	if personal.is_empty():return true
	var kind: Variant = personal.get("kind")
	if not kind is String or (kind not in ["sleep","rest","eat","help"] and not HYGIENE_ACTION_MINUTES.has(kind)):return false
	if not integer(personal.get("end"),0,2147483647) or not integer(personal.get("start"),0,int(personal.end)):return false
	if not number(personal.get("nutrition")) or not personal.get("done") is String:return false
	if HYGIENE_ACTION_MINUTES.has(kind):
		return personal.get("label") is String and float(personal.nutrition) == 0.0 and int(personal.end) - int(personal.start) == int(HYGIENE_ACTION_MINUTES[kind]) and int(personal.start) <= minute and minute < int(personal.end)
	return true

static func state_is_portable(s: Dictionary) -> bool:
	if not plain_tree(s) or s.profile.get("created",false)!=true or not s.profile.get("created") is bool:
		return false
	if not integer(s.minute,0,2147483647) or not integer(s.cash) or not hygiene_fields_are_valid(s):return false
	if not appearance(s.profile.get("appearance",{})) or not appearance(s.wardrobe.get("wear",{})):return false
	var form:Variant=s.profile.get("desktop_video_form",{})
	if not form is Dictionary:return false
	if not form.get("title","") is String or not form.get("cover","") is String:return false
	if not s.wardrobe.get("owned",[]) is Array:return false
	if s.wardrobe.get("wear",{}).get("outfit","aster")=="ivory" and "ivory" not in s.wardrobe.get("owned",[]):return false
	for set_id in ["rehearsal62","pinkcozy","kittydreams"]:
		if s.wardrobe.get("wear",{}).get(set_id,false) and set_id not in s.wardrobe.owned:return false
	for item in s.wardrobe.get("owned",[]):
		if not item is String:return false
	for row in s.deliveries:
		if not integer(row.get("id"),1) or not integer(row.get("due"),0,2147483647):return false
	for row in s.ledger:
		if not row is Dictionary or not integer(row.get("at"),0,2147483647) or not integer(row.get("amount"),-MAX_NUMBER) or not integer(row.get("balance")) or not row.get("label") is String:return false
	for row in s.notices:
		if not row is Dictionary or not integer(row.get("at"),0,2147483647) or not row.get("text") is String:return false
	for k in ["last_order_id","last_help_day"]:
		if s.has(k) and not integer(s[k]):return false
	if not personal_action_is_valid(s.get("personal_action",{}),int(s.minute)):return false
	var c:Dictionary=s.career
	if c.is_empty():return true
	if c.has("schema") and c.schema!=1:return false
	if not c.get("name","") is String or not c.get("job_claims",[]) is Array:return false
	for claim in c.get("job_claims",[]):
		if not claim is String:return false
	for k in ["draft","work","skills"]:
		if not c.get(k,{}) is Dictionary:return false
	for k in ["seq","views","likes","comments","subscribers","income"]:
		if not integer(c.get(k,0)):return false
	if not integer(c.get("last_stats",-1),-1,2147483647):return false
	for xp in c.get("skills",{}).values():
		if not integer(xp,0,1000000000):return false
	var draft:Dictionary=c.get("draft",{})
	if not draft.is_empty():
		if draft.get("stage") not in ["prepare","record","edit","publish"] or draft.get("topic") not in TOPICS or not integer(draft.get("id"),1):return false
		if not request_is_valid(draft.get("viewer_request",{})) or draft.get("vlog_focus","") not in ["","desk","presenter"]:return false
		for k in ["idea","idea_name","topic_name"]:
			if not draft.get(k) is String:return false
		for score in ["prep_score","record_score","edit_score"]:
			if not number(draft.get(score)):return false
	var work:Dictionary=c.get("work",{})
	if not work.is_empty():
		if work.get("kind") not in ["job","prepare","record","edit"] or not integer(work.get("start"),0,2147483647):return false
		if not integer(work.get("end"),int(work.start)+1,2147483647) or not work.get("label") is String:return false
		if not work.get("capture",{}) is Dictionary or work.get("vlog_focus","") not in ["","desk","presenter"]:return false
		if work.has("deadline") and not integer(work.deadline,int(work.end),2147483647):return false
		if work.kind=="job":
			if not work.get("job_id") is String or not integer(work.get("pay"),1) or not integer(work.get("level"),1,100):return false
		elif not integer(work.get("draft_id"),1) or not integer(work.get("effort"),0,2) or not number(work.get("quality")):
			return false
	var publications:Variant=c.get("publications",[])
	if not publications is Array or not integer(c.get("settled",0),0,publications.size()):return false
	for row in publications:
		if not row is Dictionary or row.get("topic") not in TOPICS or not row.get("comment_samples") is Array:return false
		if not audience_is_valid(row.get("live_audience",{})) or not row.get("audience",{}) is Dictionary:return false
		for sample in row.comment_samples:
			if not sample is String:return false
		for k in ["id","published_at","potential","views","likes","comments","subscribers","income","cents_per_view"]:
			if not integer(row.get(k)):return false
		for k in ["likes_rate","comment_rate","sub_rate"]:
			if not number(row.get(k),0.,1.):return false
		if row.views>row.potential or not row.get("title") is String:return false
	return true
