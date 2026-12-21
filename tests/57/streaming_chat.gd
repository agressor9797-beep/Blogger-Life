extends SceneTree
## Fictional live chat and active/archived career migration. No device input,
## wall clock or network needed; use Godot 4.5.1 and fresh XDG_DATA_HOME.
const LIFE=preload("res://career/life.gd")
const SOCIAL=preload("res://career/social_platforms57.gd")
const PORTABLE=preload("res://career/portable_save.gd")
# Synthetic fixture generated through normal APIs of the published baseline
# 291134542ca1937d1e34295f420c9288fcf34f96. Old {author,text} chat rows,
# one archived and one active broadcast, live poll, pending sleep and SMS.
const LEGACY_CODE="BLA57-SAVE-1:6832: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"
const LIVE:="efir"
const TAIL_CAP:=24
var checks:=0
var failures:PackedStringArray=[]
var prefix:="user://qa_stream57_"+str(Time.get_ticks_usec())

class StageProbe extends Node:
 var state:Dictionary={"name":"", "height":50}
 func apply()->void:pass

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String,detail:Variant="")->bool:
 checks+=1
 if not ok:failures.append(label);printerr("STREAMING_CHAT57_FAIL ",label," | ",detail)
 return ok

func model(which:String,created:=true)->Dictionary:
 var life=LIFE.new()
 life.save_path=prefix+"_"+which
 life.autosave=false
 if created:
  life.s.profile={"created":true,"appearance":{"name":"Проверка эфира"}}
  life.s.wardrobe={"owned":["shirt","Noir","shorts","sneakers"],"wear":{"vest":2,"foot":2}}
 return {"life":life,"social":SOCIAL.new(life)}

func snapshot(f:Dictionary)->Dictionary:return f.social.snapshot(LIVE)
func active(f:Dictionary)->Dictionary:return snapshot(f).get("active",{})

func step(f:Dictionary,minutes:int)->void:
 f.life.advance_minutes(minutes,"idle")
 f.social.advance(int(f.life.s.minute))

func act(f:Dictionary,id:String,value:Variant=null)->Dictionary:
 var before:int=f.life.s.minute
 var result:Dictionary=f.social.action(LIVE,id,value)
 if result.get("ok",false):
  check(f.life.s.minute==before,"service does not advance host time itself: "+id)
  var cost:=int(result.get("minutes",0))
  if cost>0:step(f,cost)
 return result

func good(f:Dictionary,id:String,value:Variant=null)->bool:
 var res:=act(f,id,value)
 return check(bool(res.get("ok",false)),"actual Efir action: "+id+" "+str(value),res)

func start(which:String,followers:int)->Dictionary:
 var f:=model(which)
 f.life.s.social.efir.stats.followers=followers
 if not good(f,"start","setup"):return {}
 return f

func total(a:Dictionary)->int:return int(a.get("chat_total",-1))

func tail_valid(rows:Variant,ending:int)->bool:
 if not rows is Array or rows.is_empty() or rows.size()>TAIL_CAP:return false
 var last_id:=-1
 var last_at:=-1
 for row in rows:
  if not row is Dictionary or not row.get("id") is int or not row.get("at") is int:return false
  if not row.get("kind") is String or not row.get("author") is String or not row.get("text") is String:return false
  if row.id<=last_id or row.at<last_at or row.at>ending:return false
  last_id=row.id;last_at=row.at
 return true

func cadence()->void:
 var quiet:=start("quiet",0)
 var crowded:=start("busy",400)
 if quiet.is_empty() or crowded.is_empty():return
 var low:=active(quiet)
 var high:=active(crowded)
 check(int(low.viewers)<int(high.viewers) and quiet.life.s.minute==crowded.life.s.minute,"same starting time and topic, different genuine Efir audiences")
 check(low.get("batch_minutes")==2 and high.get("batch_minutes")==2 and int(high.messages_per_batch)>int(low.messages_per_batch),"audience tier changes message density, not the underlying game clock")
 var low_before:=total(low)
 var high_before:=total(high)
 step(quiet,36);step(crowded,36)
 low=active(quiet);high=active(crowded)
 var a:=total(low)-low_before
 var b:=total(high)-high_before
 check(a>0 and b>a and int(low.elapsed)==int(high.elapsed),"same elapsed minutes generate more chat for the crowded stream",[a,b,low.get("elapsed"),high.get("elapsed")])
 check(tail_valid(low.chat,int(quiet.life.s.minute)) and tail_valid(high.chat,int(crowded.life.s.minute)),"stream rows carry sorted and bounded timestamps/IDs")
 check(high.chat.size()<=TAIL_CAP and total(high)>high.chat.size(),"visible chat is a bounded tail, not an always-growing save")
 var stable:Dictionary=high.duplicate(true)
 crowded.social.advance(int(crowded.life.s.minute));crowded.social.advance(int(crowded.life.s.minute)-17)
 check(active(crowded)==stable,"same-minute or older-minute catch-up cannot rewind or duplicate the chat")
 print("STREAM57_RATE quiet=",a," crowded=",b," interval=",low.get("batch_minutes")," viewer_counts=",low.viewers,"/",high.viewers)

func skips()->void:
 for level in [0,400]:
  var ticks:=start("incremental_"+str(level),level)
  var jump:=start("single_skip_"+str(level),level)
  if ticks.is_empty() or jump.is_empty():continue
  # Enough for all low and high audience tails to saturate. Replaying a
  # minute-by-minute session and jumping through the same game interval
  # must yield the same accrued count, visible lines and time stamps.
  for i in 180:step(ticks,1)
  step(jump,180)
  var a:=active(ticks)
  var b:=active(jump)
  check(a.chat.size()==TAIL_CAP and b.chat.size()==TAIL_CAP,"skipped and minute-by-minute tail reach the same bound at audience "+str(level))
  check(a.chat==b.chat and total(a)==total(b) and a.viewer_messages==b.viewer_messages and a.elapsed==b.elapsed and a.viewers==b.viewers and a.peak==b.peak,"deterministic skip produces identical live chat, audience and peak at audience "+str(level),[a.chat.size(),b.chat.size(),total(a),total(b)])
 var massive:=start("long_skip",600)
 if massive.is_empty():return
 var before:=total(active(massive))
 step(massive,90*1440)
 var a:=active(massive)
 check(total(a)-before>1000 and a.chat.size()==TAIL_CAP and tail_valid(a.chat,int(massive.life.s.minute)),"90 in-game days catch up arithmetically without unbounded chat storage")
 var original:Dictionary=a.duplicate(true)
 check(not massive.social.advance(int(massive.life.s.minute)) and active(massive)==original,"very large skip is also idempotent on a repeated minute")
 var silent:=start("quiet_finish",0)
 if not silent.is_empty():
  check(not act(silent,"end").get("ok",false),"cannot end an unplayed stream before its first timed chat batch")
  step(silent,1)
  check(good(silent,"end") and snapshot(silent).history.size()==1,"quiet stream can end after two game minutes without a forced reply")

func interactions()->Dictionary:
 var f:=model("interactive")
 var amount:int=f.life.s.cash
 check(not act(f,"reply","Чат выключен").get("ok",false) and not act(f,"webcam",false).get("ok",false),"reply and fictional webcam controls require an active stream")
 if not good(f,"start","setup"):return {}
 var first:=active(f)
 check(first.get("webcam")==true and first.get("can_reply")==true,"new stream starts with the in-game webcam and reply controls enabled")
 check(not act(f,"webcam","false").get("ok",false) and active(f).get("webcam")==true,"webcam mode rejects a string posing as bool")
 if not good(f,"webcam",false):return {}
 check(active(f).get("webcam")==false,"webcam switch changes presentation intent, not the live session")
 var stable:=active(f)
 check(not act(f,"reply","").get("ok",false) and not act(f,"reply","x".repeat(121)).get("ok",false) and active(f)==stable,"empty and oversized replies are rejected without time or session mutation")
 var before:int=f.life.s.minute
 var res:=act(f,"reply","  Спасибо, покажу рабочий уголок!  ")
 var now:=active(f)
 check(res.get("ok",false) and int(f.life.s.minute)==before+1 and int(now.get("host_replies",0))==1,"valid text reply consumes exactly one fictional game minute")
 var posted:=false
 for row:Dictionary in now.chat:
  if row.text=="Спасибо, покажу рабочий уголок!":posted=true
 check(posted,"reply appears in the actual rolling local chat, containing the player's trimmed text")
 if not good(f,"topic","challenge") or not good(f,"respond","challenge") or not good(f,"respond","demo"):return {}
 check(active(f).get("topic")=="challenge" and active(f).get("challenge_state")=="done","changing topic and completing an elected challenge still affects the stream")
 for i in 6:
  if not good(f,"respond","answer"):return {}
 check(int(active(f).round)>4 and active(f).get("can_reply")==true,"continuous chat is not blocked after the old four-response limit")
 check(f.life.s.cash==amount and f.life.s.career.get("subscribers",0)==0,"interactive live chat does not debit money or impersonate actual Kadr subscribers")
 return f

func modern_reload(src:Dictionary)->void:
 var pre:=active(src).duplicate(true)
 var portfolio:Dictionary=src.life.export_portable_save()
 if not check(portfolio.ok,"an active modern stream with host replies can export",portfolio.get("message","")):return
 var importer:=model("import_modern",false)
 if not check(importer.life.inspect_portable_save(portfolio.text).ok and importer.life.import_portable_save(portfolio.text).ok,"modern streaming session portable round trip accepted"):return
 var next:=model("modern_resume",false)
 next.life.save_path=importer.life.save_path
 if not check(next.life.load_game(),"fresh Life loads modern portable A/B generation"):return
 check(active(next)==pre and next.life.s.minute==src.life.s.minute,"portable resume keeps webcam OFF, exact chat/choices/clock and counters")
 step(src,12);step(next,12)
 check(active(next)==active(src),"same game minutes after reloading continue the exact same stream chat")
 var last:=active(next)
 if not good(next,"end"):return
 var archived:Dictionary=snapshot(next).history[0]
 check(active(next).is_empty() and int(archived.get("chat_total",-1))>=total(last) and int(archived.get("host_replies",0))==1,"ending archives one stream with total activity and host-response counter")
 check(tail_valid(archived.get("chat",[]),int(next.life.s.minute)) and archived.responses.size()>=4,"archive contains a bounded real transcript and retained choices")
 var recorded:Dictionary=snapshot(next)
 check(not act(next,"end").get("ok",false) and snapshot(next)==recorded,"repeat end cannot deposit another archive or duplicate metrics")
 if not check(next.life.save_game(),"archived live chat saves in ordinary A/B format"):return
 var again:=model("archive_native",false)
 again.life.save_path=next.life.save_path
 check(again.life.load_game() and snapshot(again)==recorded,"archive, replies and statistics persist after another launch")

func legacy_migration()->void:
 var decoded:=PORTABLE.decode(LEGACY_CODE)
 if not check(decoded.ok,"genuine old fixture transport opens"):return
 # The constant is written by the old program itself; the model must still
 # accept its version and exact state through the normal public import flow.
 var inbox:=model("legacy_portable",false)
 if not check(inbox.life.inspect_portable_save(LEGACY_CODE).ok and inbox.life.import_portable_save(LEGACY_CODE).ok,"previous four-app version-1 portable career imports"):return
 var restored:=model("legacy_portable_resume",false)
 restored.life.save_path=inbox.life.save_path
 var game=load("res://career/game.gd").new()
 var stage:=StageProbe.new()
 game.life=restored.life
 game.setup(stage)
 restored.social=game.social
 if not check(not active(restored).is_empty() and restored.life.s.social.efir.active.has("chat_cursor"),"actual Game startup primes migrated live at loaded time before the first tick"):
  restored.life.minute_hook=Callable();game.free();stage.free();return
 var e:=active(restored)
 check(restored.life.s.minute==690 and is_equal_approx(restored.life._carry,.37) and restored.life.s.cash==380,"legacy fixture retains minute, fractional time and wallet")
 check(restored.life.s.towel_mode and restored.life.s.hygiene==42.5 and restored.life.activity().get("kind")=="sleep" and restored.life.activity().get("end")==810,"legacy towel/hygiene/pending sleep remain intact")
 check(restored.life.sms_thread("internet").get("status")=="paid" and restored.life.sms_thread("collab").get("status")=="pitched" and restored.life.s.career.subscribers==101003,"existing SMS receipt, collab response and real channel survive")
 check(e.get("topic")=="challenge" and e.get("challenge_state")=="chosen" and e.get("webcam")==true and e.get("elapsed")==8,"old in-progress broadcast becomes a webcam-enabled stream without restarting the saved topic/challenge",e)
 check(tail_valid(e.get("chat",[]),690) and total(e)>=4,"old author/text rows are normalized without dropping their history",e.get("chat"))
 var old_archive:Array=snapshot(restored).history
 check(old_archive.size()==1 and int(old_archive[0].views)>0,"broadcast archived before the update is still readable")
 var iskra:Dictionary=restored.social.snapshot("iskra")
 var lenta:Dictionary=restored.social.snapshot("lenta")
 var kadr:Dictionary=restored.social.snapshot("kadr")
 check(iskra.history.size()==1 and iskra.draft.get("format")=="original" and iskra.draft.get("hook")=="question","hidden Iskra retains both published short and unsubmitted draft")
 check(lenta.history.size()==2 and lenta.active.get("poll",{}).get("id")=="next" and not lenta.active.poll.get("votes",[]).is_empty(),"hidden Lenta retains photo, story, and active participating poll")
 check(kadr.draft.get("cover")=="mint" and kadr.draft.get("clips",[]).size()==1,"Kadr draft survives the same legacy migration")
 var native:=model("legacy_native",false)
 var file:=FileAccess.open(native.life.save_path+".a",FileAccess.WRITE)
 if not check(file!=null,"disposable native legacy slot created"):return
 file.store_buffer(decoded.snapshot);file.close()
 check(native.life.load_game() and active(native)==e and native.life.activity()==restored.life.activity(),"native A/B and portable migration produce the same legacy active session")
 var old_words:Array=e.chat.map(func(row:Dictionary):return row.text)
 var before_total:=total(e)
 step(restored,18)
 var resumed:=active(restored)
 check(total(resumed)>before_total and resumed.chat.any(func(row:Dictionary):return row.text in old_words),"migrated session continues rather than replacing legacy messages with a new chat")
 var new_code:Dictionary=restored.life.export_portable_save()
 check(LIFE.SAVE_VERSION==1 and new_code.ok and inbox.life.portable_backup_snapshot((PORTABLE.decode(new_code.text)).snapshot).ok,"migrated old/new active state still writes a valid version-1 save")
 restored.life.minute_hook=Callable();game.free();stage.free()

func invalid_chat(src:Dictionary)->void:
 var before:Dictionary=src.life.s.duplicate(true)
 for choice in ["string webcam","bool id","reversed order","future timestamp","wrong row kind","count smaller than tail","cursor in the future","too many host replies"]:
  var state:Dictionary=before.duplicate(true)
  var broadcast:Dictionary=state.social.efir.active
  match choice:
   "string webcam":broadcast.webcam="false"
   "bool id":broadcast.chat[0].id=true
   "reversed order":broadcast.chat.reverse()
   "future timestamp":broadcast.chat.back().at=int(state.minute)+1
   "wrong row kind":broadcast.chat[0].kind="external"
   "count smaller than tail":broadcast.chat_total=1
   "cursor in the future":broadcast.chat_cursor+=900
   "too many host replies":broadcast.host_replies=int(broadcast.round)+1
  var raw:PackedByteArray=src.life._encode_snapshot({"magic":LIFE.SAVE_MAGIC,"version":1,"revision":30,"carry":.37,"state":state})
  var code:=PORTABLE.encode(raw)
  check(not src.life._valid_state(state) and code.ok and not src.life.inspect_portable_save(code.text).ok,"malformed modern live save safely rejected: "+choice)

func run()->void:
 if OS.get_environment("XDG_DATA_HOME").is_empty():printerr("Use an isolated XDG_DATA_HOME.");quit(2);return
 cadence()
 skips()
 var f:=interactions()
 if not f.is_empty():
  invalid_chat(f)
  modern_reload(f)
 legacy_migration()
 print("STREAMING_CHAT57_RESULT ",checks," checks failures=",failures)
 quit(0 if failures.is_empty() else 1)
