extends SceneTree
## Bounded disposable production Game/Phone adapter test. The native UI and
## touch action are also exercised independently with the apartment renderer.
const Game=preload("res://career/game.gd")
const Life=preload("res://career/life.gd")
const Channel=preload("res://career/channel.gd")
const Social=preload("res://career/social_platforms57.gd")
const Phone=preload("res://career/phone.gd")
var g
var failures:PackedStringArray=[]
var count:=0
var paths:PackedStringArray=[]

func _initialize()->void:_run.call_deferred()

func _slot(label:String)->String:
	var p:="user://moderation_bridge57_%s_%d_%d"%[label,OS.get_process_id(),Time.get_ticks_usec()]
	paths.append(p)
	return p

func _check(ok:bool,label:String)->bool:
	count+=1
	if not ok:
		failures.append(label)
		printerr("MODERATION_BRIDGE_FAIL ",label)
	return ok

func _finish()->void:
	if is_instance_valid(g):g.free()
	g=null
	for p in paths:
		for ext in [".a",".b",".a.writing",".b.writing"]:
			DirAccess.remove_absolute(p+ext)
	print("MODERATION_BRIDGE57_RESULT ",count," checks failures=",failures)
	quit(0 if failures.is_empty() else 1)

func _run()->void:
	root.size=Vector2i(1280,720)
	g=Game.new()
	root.add_child(g)
	g.life.save_path=_slot("source")
	g.life.s.profile={"created":true,"appearance":{"name":"One"}}
	g.channel=Channel.new(g.life)
	g.social=Social.new(g.life)
	g.life.minute_hook=g._on_career_minute
	g.phone=Phone.new()
	g.add_child(g.phone)
	g.phone.setup(g.life,g.channel)
	g.phone.setup_social(g.social_snapshot,g.social_action_from_phone)
	var fresh:Dictionary=g.moderation_snapshot()
	var quote:={"price":int(fresh.fee),"revision":int(fresh.revision)}
	var balance:int=g.life.s.cash
	var ledger_size:int=g.life.s.ledger.size()
	_check(g.life.save_game(),"initial profile saves")
	_check(not g.social_action("efir","moderation_hire",quote).ok and g.life.s.cash==balance,"common route cannot hire")
	_check(not g.moderation_action("hire",quote,true).ok,"forged phone flag without visible Efir denied")
	g.phone.open_app("efir")
	await process_frame
	_check(g.phone.app=="efir" and g.phone.visible,"real Efir app open while offline")
	_check(not g.social_action("efir","moderation_hire",quote).ok,"common PC route remains denied even with phone currently open")
	var save:String=g.life.save_path
	g.life.save_path=save+"/missing/disk"
	_check(not g.social_action_from_phone("efir","moderation_hire",quote).ok and not g.moderation_snapshot().active and g.life.s.cash==balance and g.life.s.ledger.size()==ledger_size,"failed save rolls charge and term back")
	g.life.save_path=save
	var hired:Dictionary=g.social_action_from_phone("efir","moderation_hire",quote)
	var week:Dictionary=g.moderation_snapshot()
	_check(hired.ok and week.active and int(week.until)-int(g.life.s.minute)==10080,"phone paid for exactly 7 game days")
	_check(g.life.s.cash==balance-140 and g.life.s.ledger.size()==ledger_size+1,"one exact bank charge")
	_check(not g.social_action_from_phone("efir","moderation_hire",quote).ok and g.life.s.cash==balance-140,"stale hire cannot double charge")
	_check(not g.social_action_from_phone("efir","moderation_hire",{"price":week.fee,"revision":week.revision}).ok and g.life.s.cash==balance-140,"fresh quote cannot stack an active term")
	g.life.advance_minutes(int(week.until)-int(g.life.s.minute)-1,"idle")
	_check(g.moderation_snapshot().active,"staff active one minute before expiry")
	g.life.advance_minutes(1,"idle")
	_check(not g.moderation_snapshot().active and g.life.s.cash==balance-140 and g.life.s.ledger.size()==ledger_size+1,"term expires exactly, without any renewal or extra charge")
	if not _check(g.social_action("efir","start","setup").ok,"actual Game starts a fresh stream"):
		_finish();return
	g.life.s.social.efir.stats.followers=20000
	var red:Dictionary={}
	for i in 200:
		g.life.advance_minutes(1,"idle")
		for row:Dictionary in g.social_snapshot("efir").active.chat:
			if row.kind=="offensive":red=row;break
		if not red.is_empty():break
	if not _check(not red.is_empty(),"authored red event arrives through actual clock and snapshot"):
		_finish();return
	var actual:Dictionary=g.life.s.social.efir.active
	_check(not actual.chat.any(func(row:Dictionary):return row.kind=="offensive"),"legacy saved chat remains independent of moderation lane")
	var wrong:={"id":int(red.moderation_id),"session":int(red.session)+1}
	_check(not g.social_action("efir","moderation_block",wrong).ok,"stale same event from another session rejected")
	var target:={"id":int(red.moderation_id),"session":int(red.session)}
	_check(g.social_action("efir","moderation_block",target).ok,"actual offensive message can be blocked")
	_check(not g.social_snapshot("efir").active.chat.any(func(row:Dictionary):return row.get("moderation_id",0)==target.id),"blocked red message disappears immediately")
	var moderation:Dictionary=g.moderation_snapshot()
	_check(moderation.blocked.size()==1 and int(g.life.s.cash)==balance-140,"manual block costs nothing")
	var disk=Life.new();disk.save_path=save
	_check(disk.load_game() and disk.s.moderation==g.life.s.moderation and disk.s.cash==g.life.s.cash,"real A/B restores manual block and single bank charge")
	var portable:Dictionary=g.life.export_portable_save()
	if _check(bool(portable.get("ok",false)),"portable v1 exports moderated live stream and existing wallet"):
		var imported=Life.new();imported.save_path=_slot("target")
		_check(bool(imported.import_portable_save(portable.text).get("ok",false)),"fresh profile accepts transfer")
		_check(imported.load_game() and imported.s.moderation==g.life.s.moderation and imported.s.donations==g.life.s.donations,"portable preserves exact blocks and wallet")
	if not moderation.blocked.is_empty():
		var entry:Dictionary=moderation.blocked[0]
		_check(g.social_action("efir","moderation_unblock",{"author":str(entry.nick_id)}).ok and g.moderation_snapshot().blocked.is_empty(),"manual unblock succeeds through signed nickname")
	_finish()
