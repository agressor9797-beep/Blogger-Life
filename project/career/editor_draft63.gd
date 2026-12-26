extends RefCounted
## A draft is not a career. Double-buffered, bounded, and readable after a torn write.
const FILES := ["user://one_creator_draft_a.json","user://one_creator_draft_b.json"]
const MAX_BYTES := 65536
var serial := 0

func latest() -> Dictionary:
	var best := {}
	for path: String in FILES:
		var file := FileAccess.open(path,FileAccess.READ)
		if not file or file.get_length()>MAX_BYTES:continue
		var raw_parser:=JSON.new()
		if raw_parser.parse(file.get_as_text())!=OK:continue
		var raw:Variant=raw_parser.data
		if not raw is Dictionary:continue
		var payload:Variant=raw.get("payload")
		if not payload is String or payload.sha256_text()!=raw.get("digest"):continue
		var body_parser:=JSON.new()
		if body_parser.parse(payload)!=OK:continue
		var data:Variant=body_parser.data
		if not data is Dictionary or data.get("schema")!=1 or not data.get("appearance") is Dictionary:continue
		var n:=int(data.get("serial",0))
		if n>int(best.get("serial",0)):best=data
	serial=int(best.get("serial",0))
	return best

func write(appearance:Dictionary,editor:Dictionary) -> bool:
	var next:=serial+1
	var payload:=JSON.stringify({"schema":1,"serial":next,"appearance":appearance,"editor":editor})
	var envelope:=JSON.stringify({"payload":payload,"digest":payload.sha256_text()})
	if envelope.length()>MAX_BYTES:return false
	var file:=FileAccess.open(FILES[next%2],FileAccess.WRITE)
	if not file:return false
	file.store_string(envelope)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if ok:serial=next
	return ok

func clear() -> void:
	for path:String in FILES:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	serial=0
