extends SceneTree
const Life = preload("res://career/life.gd")
const Channel = preload("res://career/channel.gd")
const Portable = preload("res://career/portable_save.gd")
const FROM := "user://portable57_source"
const TO := "user://portable57_destination"
const FAIL := "user://portable57_failure"
const EMPTY := "user://portable57_empty"
var count:=0
var failures:Array[String]=[]

func _initialize()->void:
	run.call_deferred()

func ck(value:bool,label:String,detail:Variant="")->bool:
	count+=1
	if not value:
		failures.append(label)
		print("PORTABLE57_FAIL ",label," ",detail)
	return value

func model(path:String,with_profile:=false):
	var life=Life.new()
	life.save_path=path
	life.autosave=false
	if with_profile:
		life.s.profile={"created":true,"appearance":{"name":"Алиса","skin":3,"quality":1,"eye":1}}
		life.s.wardrobe={"owned":["shirt","Noir","shorts","sneakers"],"wear":{"color":3,"batch_top":""}}
	return life

func wire(life):
	var channel=Channel.new(life)
	life.minute_hook=channel.on_time_advanced
	return channel

func cases()->void:
	var from=model(FROM,true)
	var channel=wire(from)
	from.s.cash=2800
	ck(channel.create_channel("Настоящий тест").ok,"create real career channel")
	ck(channel.start_video("vlog","morning").ok,"take real draft")
	for stage in ["prepare","record","edit"]:
		ck(channel.start_stage(stage).ok,"start phase "+stage)
		from.advance_minutes(int(from.activity().end)-int(from.s.minute))
	ck(channel.publish("Обычный ролик","mint").ok,"publish real video")
	ck(from.order_food({"oats":1}),"record a pending delivery")
	ck(channel.start_job(channel.jobs()[0].id).ok,"record unfinished ordinary commission")
	var saved:Dictionary=from.s.duplicate(true)
	var export:Dictionary=from.export_portable_save()
	if not ck(export.ok and export.text.length()<Portable.MAX_TEXT_CHARS,"export a realistic career",export.get("message","")):
		return
	ck(not FileAccess.file_exists(FROM+".a") and from.s==saved,"export reads live state without writing or mutating it")
	var pre:Dictionary=from.inspect_portable_save("\n"+export.text+"\n")
	ck(pre.ok and pre.preview.name=="Алиса" and pre.preview.cash==from.s.cash and pre.preview.clock==from.clock_text(),"preview uses sparse player-facing summary")
	var old=model(TO,true)
	old.s.profile.appearance.name="Старый профиль"
	old.s.cash=812
	ck(old.save_game(),"seed existing A slot")
	old.s.cash=813
	ck(old.save_game(),"seed existing B slot")
	var slot_a:=FileAccess.get_file_as_bytes(TO+".a")
	var slot_b:=FileAccess.get_file_as_bytes(TO+".b")
	var old_state:Dictionary=old.s.duplicate(true)
	var no:Dictionary=old.import_portable_save(export.text)
	ck(not no.ok and no.get("needs_confirmation",false),"overwrite requires explicit confirmation")
	ck(old.s==old_state and FileAccess.get_file_as_bytes(TO+".a")==slot_a and FileAccess.get_file_as_bytes(TO+".b")==slot_b,
		"unconfirmed overwrite leaves memory and both slots byte-identical")
	for bad in ["not a code", "x".repeat(Portable.MAX_TEXT_CHARS+1), "BLA57-SAVE-2:100:AAAA", "BLA57-SAVE-1:99999999:AAAA", "BLA57-SAVE-1:120:AA@A", export.text.left(export.text.length()-1)]:
		ck(not old.import_portable_save(bad,true).ok,"reject malformed, oversized, future or truncated code")
	var raw:PackedByteArray=Portable.decode(export.text).snapshot
	raw[0]=raw[0]^1
	ck(not old.import_portable_save(Portable.encode(raw).text,true).ok,"reject transport with damaged embedded integrity check")
	var damaged:Dictionary=saved.duplicate(true)
	damaged.profile.appearance.color=2147483647
	var invalid:Dictionary=Portable.encode(from._encode_snapshot({"magic":Life.SAVE_MAGIC,"version":1,"revision":1,"carry":0.,"state":damaged}))
	ck(not old.import_portable_save(invalid.text,true).ok,"reject impossible appearance index before application startup")
	damaged=saved.duplicate(true)
	damaged.career.publications[0]["live_audience"]={"posts":[12]}
	invalid=Portable.encode(from._encode_snapshot({"magic":Life.SAVE_MAGIC,"version":1,"revision":1,"carry":0.,"state":damaged}))
	ck(not old.import_portable_save(invalid.text,true).ok,"reject malformed published audience rows")
	ck(FileAccess.get_file_as_bytes(TO+".a")==slot_a and FileAccess.get_file_as_bytes(TO+".b")==slot_b,"all rejected imports preserve both snapshots exactly")
	var accepted:Dictionary=old.import_portable_save(export.text,true)
	ck(accepted.ok and old.s==old_state,"confirmed restore persists without replacing already-live scene state",accepted)
	ck(FileAccess.get_file_as_bytes(TO+".b")==slot_b,"new restore preserves previous newest slot verbatim")
	ck(not old.save_game() and not old.export_portable_save().ok,"stale app pause/close cannot overwrite new storage")
	old.tick(1234.0)
	ck(old.s==old_state,"old live model stops advancing until reload")
	var loaded=model(TO)
	ck(loaded.load_game() and loaded.s==saved,"next Life loads newest restored career exactly, incl. pending order/commission")
	var receiver=wire(loaded)
	var money:int=loaded.s.cash
	var expected:int=loaded.s.career.work.pay
	loaded.advance_minutes(int(loaded.activity().end)-int(loaded.s.minute))
	ck(int(loaded.s.cash)>=money+expected and loaded.s.career.work.is_empty(),"restored unfinished job pays on ordinary runtime path")
	money=loaded.s.cash
	receiver.tick()
	ck(loaded.s.cash==money,"restored completed job cannot double pay")
	var failed_write=model(FAIL,true)
	ck(failed_write.save_game(),"seed failure destination")
	var stable:=FileAccess.get_file_as_bytes(FAIL+".a")
	DirAccess.make_dir_absolute(FAIL+".b")
	ck(not failed_write.import_portable_save(export.text,true).ok and FileAccess.get_file_as_bytes(FAIL+".a")==stable,
		"failed atomic replace leaves latest valid snapshot unchanged")
	var legacy:Dictionary=saved.duplicate(true)
	legacy.gear.erase("tripod")
	legacy.erase("personal_action")
	var old_slot:PackedByteArray=from._encode_snapshot({"magic":Life.SAVE_MAGIC,"version":1,"revision":28,"carry":.25,"state":legacy})
	var old_code:Dictionary=from.portable_code_from_backup(old_slot)
	ck(old_code.ok and from.portable_backup_snapshot(old_slot).revision==28,"user-held genuine old version-1 slot converts locally")
	var empty=model(EMPTY)
	ck(old_code.ok and empty.import_portable_save(old_code.text).ok,"first restore in empty app requires no overwrite")
	var fresh=model(EMPTY)
	ck(fresh.load_game() and fresh.s.gear.get("tripod")==0 and fresh.s.personal_action.is_empty() and fresh.s.cash==saved.cash,
		"compatible old snapshot uses existing missing-field defaults")
	from.minute_hook=Callable()
	loaded.minute_hook=Callable()

func run()->void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Use an isolated XDG_DATA_HOME.");quit(2);return
	for path in [FROM,TO,FAIL,EMPTY]:
		if FileAccess.file_exists(path+".a") or FileAccess.file_exists(path+".b") or DirAccess.dir_exists_absolute(path+".b"):
			printerr("Test saves already exist. Use fresh XDG_DATA_HOME.");quit(2);return
	cases()
	print("PORTABLE57_RESULT ",count," checks failures=",failures)
	quit(0 if failures.is_empty() else 1)
