extends SceneTree
## Exact production Life/Game transaction and original offline portable path;
## only disposable slot names are used. No simulated test payment is real.
const Game=preload("res://career/game.gd")
const Life=preload("res://career/life.gd")
const Channel=preload("res://career/channel.gd")
const Social=preload("res://career/social_platforms57.gd")
var g
var failures:PackedStringArray=[]
var count:=0
var paths:PackedStringArray=[]

func _initialize()->void:_run.call_deferred()

func _slot(label:String)->String:
	var p:="user://donations_bridge57_%s_%d_%d"%[label,OS.get_process_id(),Time.get_ticks_usec()]
	paths.append(p)
	return p

func _check(ok:bool,label:String)->bool:
	count+=1
	if not ok:
		failures.append(label)
		printerr("DONATIONS_BRIDGE_FAIL ",label)
	return ok

func _finish()->void:
	if is_instance_valid(g):g.free()
	g=null
	for p in paths:
		for ext in [".a",".b",".a.writing",".b.writing"]:
			DirAccess.remove_absolute(p+ext)
	print("DONATIONS_BRIDGE57_RESULT ",count," checks failures=",failures)
	quit(0 if failures.is_empty() else 1)

func _run()->void:
	g=Game.new()
	g.life.save_path=_slot("source")
	g.life.s.profile={"created":true,"appearance":{"name":"One"}}
	g.channel=Channel.new(g.life)
	g.social=Social.new(g.life)
	g.life.minute_hook=g._on_career_minute
	var original:int=g.life.s.cash
	var initial_ledger:int=g.life.s.ledger.size()
	_check(g.life.save_game(),"initial state persists")
	_check(g.social_action("efir","start","setup").ok and g.social_action("efir","respond","answer").ok and g.social_action("efir","respond","demo").ok,"real creative actions enter donation gate")
	for i in 12:
		if int(g.donation_snapshot().balance)>0:break
		g.life.advance_minutes(1,"idle")
	var view:Dictionary=g.donation_snapshot()
	if not _check(view.balance>0 and view.history.size()==1,"real hook credits first qualified donation"):
		_finish();return
	var gift:Dictionary=view.history[0]
	var amount:int=view.balance
	var quote:={"amount":amount,"revision":int(view.wallet_revision)}
	_check(amount>=4 and amount<=12 and not gift.question.is_empty() and gift.options.size()>=2,"intro gift is modest and includes concrete Q&A")
	_check(int(g.life.s.cash)==original and g.life.s.ledger.size()==initial_ledger,"unwithdrawn funds are missing from player cash and bank ledger")
	_check(not g.donation_action("withdraw",{"amount":amount,"revision":int(view.wallet_revision)-1}).ok,"older display quote cannot trigger transfer")
	var response:Dictionary={"id":int(gift.id),"option":str(gift.options[0].id)}
	var cash_before:int=g.life.s.cash
	var old_path:String=g.life.save_path
	g.life.save_path=old_path+"/missing/ledger"
	_check(not g.donation_action("withdraw",quote).ok and g.donation_snapshot().balance==amount and g.life.s.cash==cash_before and g.life.s.ledger.size()==initial_ledger,"write failure rolls both sides back")
	_check(not g.social_action("efir","donation_answer",response).ok and g.donation_snapshot().history[0].answer=="","write failure rolls back question answer")
	g.life.save_path=old_path
	_check(g.social_action("efir","donation_answer",response).ok,"choose the real topic reply in live chat")
	var chat:Array=g.social_snapshot("efir").active.chat
	_check(chat.any(func(row:Dictionary):return row.kind=="host" and str(gift.options[0].text) in str(row.text)),"host reply with chosen text appears in real Efir chat")
	_check(not g.donation_action("answer",response).ok and g.donation_snapshot().history[0].answer==response.option,"second copy of same answer cannot overwrite choice")
	_check(g.donation_snapshot().balance==amount and g.life.s.cash==cash_before,"answer does not grant a reward")
	_check(g.donation_action("withdraw",quote).ok and g.life.s.cash==cash_before+amount and g.life.s.ledger.size()==initial_ledger+1,"explicit all-balance receipt transfer posts exactly one bank row")
	_check(not g.donation_action("withdraw",quote).ok and g.life.s.cash==cash_before+amount and g.donation_snapshot().balance==0,"duplicate receipt cannot pay again")
	var disk=Life.new();disk.save_path=old_path
	_check(disk.load_game() and disk.s.donations==g.life.s.donations and disk.s.cash==g.life.s.cash,"cash and wallet survive in the same version-1 A/B snapshot")
	var copy:Dictionary=g.life.export_portable_save()
	if _check(bool(copy.get("ok",false)),"version-1 portable export with active Efir and paid wallet"):
		var imported=Life.new();imported.save_path=_slot("target")
		_check(bool(imported.import_portable_save(copy.text).get("ok",false)),"fresh profile accepts code")
		_check(imported.load_game() and imported.s.donations==g.life.s.donations and imported.s.social==g.life.s.social,"active chat, answered question and receipt survive transfer")
	_finish()
