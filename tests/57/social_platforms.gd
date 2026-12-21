extends SceneTree
## Tests the real four platform models and the existing Channel/Save APIs.
## Godot 4.5.1: --headless --path project --script ../tests/57/social_platforms.gd
## with a disposable XDG_DATA_HOME. No graphical display or network needed.
const LIFE=preload("res://career/life.gd")
const CHANNEL=preload("res://career/channel.gd")
const SOCIAL=preload("res://career/social_platforms57.gd")
const PORTABLE=preload("res://career/portable_save.gd")
const DAY:=1440
const KADR:="kadr"
const ISKRA:="iskra"
const LENTA:="lenta"
const EFIR:="efir"
var checks:=0
var failures:PackedStringArray=[]
var prefix:="user://qa_social_platforms_"+str(Time.get_ticks_usec())

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String,detail:Variant="")->bool:
 checks+=1
 if not ok:failures.append(label);printerr("SOCIAL_PLATFORMS57_FAIL ",label," | ",detail)
 return ok

func model(which:String,created:=true)->Dictionary:
 var life=LIFE.new()
 life.save_path=prefix+"_"+which
 life.autosave=false
 if created:
  life.s.profile={"created":true,"appearance":{"name":"Проверка платформ"}}
  life.s.wardrobe={"owned":["shirt","Noir","shorts","sneakers"],"wear":{"vest":2,"foot":2}}
 return {"life":life,"social":SOCIAL.new(life),"channel":CHANNEL.new(life)}

func snap(f:Dictionary,platform:String)->Dictionary:return f.social.snapshot(platform)

func host_for(f:Dictionary):
 # Exercise the actual Game adapter (wallet, pointer-independent action
 # contract, checkpoint guards), not a copy of the scene's logic.
 var host=load("res://career/game.gd").new()
 host.life=f.life;host.social=f.social;host.channel=f.channel
 return host

func step(f:Dictionary,minutes:int)->void:
 var before:int=f.life.s.minute
 f.life.advance_minutes(minutes,"work")
 var now:int=f.life.s.minute
 f.channel.on_time_advanced(before,now,"work")
 f.social.advance(now)

func act(f:Dictionary,platform:String,id:String,value:Variant=null)->Dictionary:
 var start:int=f.life.s.minute
 var result:Dictionary=f.social.action(platform,id,value)
 if bool(result.get("ok",false)):
  check(int(f.life.s.minute)==start,"only the caller owns elapsed time: "+platform+"/"+id)
  var elapsed:=int(result.get("minutes",0))
  check(elapsed>=0 and elapsed<=120,"bounded disclosed elapsed time: "+platform+"/"+id,elapsed)
  if elapsed>0:step(f,elapsed)
 return result

func good(f:Dictionary,platform:String,id:String,value:Variant=null)->bool:
 var result:=act(f,platform,id,value)
 return check(bool(result.get("ok",false)),platform+"/"+id+" "+str(value),result)

func newest(data:Dictionary)->Dictionary:
 var rows:Variant=data.get("history",[])
 return rows[0] if rows is Array and not rows.is_empty() and rows[0] is Dictionary else {}

func views(f:Dictionary,p:String)->int:
 return int(snap(f,p).get("stats",{}).get("views",-1))

func ids(clips:Array)->Array[String]:
 var out:Array[String]=[]
 for part in clips:out.append(str(part.get("id","")) if part is Dictionary else str(part))
 return out

func vlog(f:Dictionary,fix_order:bool,title:String)->Dictionary:
 for shot in ["ending","intro","process"]:
  if not good(f,KADR,"capture",shot):return {}
 if fix_order:
  if not good(f,KADR,"move_left","intro") or not good(f,KADR,"move_right","ending"):return {}
 if not good(f,KADR,"cover","mint"):return {}
 check(not bool(act(f,KADR,"publish",title).get("ok",false)),"captured footage is not an assembled edit by itself")
 if not good(f,KADR,"assemble"):return {}
 var output:=act(f,KADR,"publish",title)
 check(bool(output.get("ok",false)),"Kadr publishes assembled vignette with chosen cover",output)
 return output

func kadr_cases()->void:
 var plain:=model("kadr_unsorted")
 check(not bool(act(plain,KADR,"publish","Нет материала").get("ok",false)),"Kadr rejects a release without scenes and cover")
 var planned:=model("kadr_sorted")
 var before:Dictionary=snap(planned,KADR).duplicate(true)
 check(not bool(act(planned,KADR,"capture","unsupported").get("ok",false)) and snap(planned,KADR)==before,"invalid scene cannot alter the project")
 var a:=vlog(plain,false,"Без монтажа")
 var b:=vlog(planned,true,"Смонтированный влог")
 if not (a.get("ok",false) and b.get("ok",false)):return
 var first:=newest(snap(plain,KADR))
 var second:=newest(snap(planned,KADR))
 var scenes: Array=second.get("scenes",[])
 check(ids(scenes)==["intro","process","ending"] and ids(first.get("scenes",[]))!=ids(scenes),"editing rearranges the captured story, not just its UI")
 check(scenes.size()==3 and scenes[0].has("entered") and scenes[0].has("dropoff") and scenes[0].has("rewatches") and scenes[0].has("retention"),"long-form result gives scene-level retention, drop-off and rewatches",scenes)
 if scenes.size()==3 and first.get("scenes",[]).size()==3:
  check(float(scenes[0].retention)>float(first.scenes[0].retention),"a proper intro improves opening retention over an ending-first cut",[first.scenes,scenes])
 check(not bool(act(planned,KADR,"publish","Дубль").get("ok",false)) and snap(planned,KADR).history.size()==1,"publish consumes draft and cannot duplicate the post")
 if not check(planned.channel.create_channel("Настоящий альбом").ok,"shared named channel remains real"):return
 check(planned.channel.start_video("vlog","morning").ok,"unrelated traditional video draft can coexist")
 var old:Dictionary=planned.life.s.career.draft.duplicate(true)
 var count:int=planned.life.s.career.publications.size()
 var video:Dictionary=b.get("main_video",{})
 var main_id:int=planned.channel.register_social_vlog(video)
 check(main_id>0 and planned.life.s.career.publications.size()==count+1,"Kadr data appends exactly one cohort to the old real channel")
 check(planned.life.s.career.draft==old,"Kadr release does not overwrite the traditional draft")
 if main_id>0:
  check(planned.life.s.career.publications.back().cover=="mint","the chosen mint cover stays mint on the old channel bridge",planned.life.s.career.publications.back().cover)
  var initial:int=planned.life.s.career.subscribers
  step(planned,2*DAY)
  check(int(planned.life.s.career.publications.back().views)>0 and int(planned.life.s.career.subscribers)>=initial,"shared cohort uses existing absolute game clock and paid-through counters")
  var cash:int=planned.life.s.cash
  var accrued:int=planned.life.s.career.subscribers
  step(planned,0)
  check(planned.life.s.cash==cash and planned.life.s.career.subscribers==accrued,"reprocessing the same cohort minute is idempotent")

func short_post(f:Dictionary,mode:String,title:String)->bool:
 return good(f,ISKRA,"record",mode) and good(f,ISKRA,"hook","question") and good(f,ISKRA,"publish",title)

func iskra_cases()->void:
 var trend:=model("iskra_trend")
 var own:=model("iskra_own")
 check(not bool(act(trend,ISKRA,"publish","Без записи").get("ok",false)),"Iskra cannot publish before recording and hook")
 if not short_post(trend,"trend","Тренд дня") or not short_post(own,"original","Своя миниатюра"):return
 var opening:=views(trend,ISKRA)
 var potential:int=int(newest(snap(trend,ISKRA)).get("potential",0))
 check(opening>=0 and potential>0 and opening<potential/2.,"most Iskra reach waits for later game-time reporting",[opening,potential])
 var wave:Array[int]=[]
 for i in 12:
  var old:=views(trend,ISKRA)
  step(trend,120);step(own,120)
  wave.append(views(trend,ISKRA)-old)
 check(views(trend,ISKRA)>opening and views(own,ISKRA)>0,"both trend and original earn audience on game time")
 var shapes:Dictionary={}
 for gain in wave:shapes[gain]=true
 check(wave.min()>=0 and shapes.size()>=3,"irregular growth stays monotone with unequal wave deltas",wave)
 check(views(trend,ISKRA)!=views(own,ISKRA),"choosing trend vs original actually changes growth")
 var before:Dictionary=snap(trend,ISKRA).duplicate(true)
 trend.social.advance(int(trend.life.s.minute));trend.social.advance(int(trend.life.s.minute))
 check(snap(trend,ISKRA)==before,"stat reports cannot award a wave twice at the same clock minute")
 check(trend.life.s.career.subscribers==0 and own.life.s.career.subscribers==0,"short-video followers/views never mutate actual long-form subscribers")

func lenta_cases()->void:
 var f:=model("lenta")
 var initial_cash:int=f.life.s.cash
 check(not act(f,LENTA,"claim_ad").get("ok",false),"Lenta does not offer unearned partner cash")
 var bare:=model("lenta_unframed")
 if not good(bare,LENTA,"photo","portrait"):return
 if not good(f,LENTA,"location","bedroom") or not good(f,LENTA,"composition","center") or not good(f,LENTA,"photo","portrait"):return
 var framed:=newest(snap(f,LENTA))
 check(framed.get("location")=="bedroom" and framed.get("composition")=="center" and views(f,LENTA)>views(bare,LENTA),"photo location and composition are persisted and affect reach",framed)
 var prior:Dictionary=snap(f,LENTA).duplicate(true)
 check(not act(f,LENTA,"photo","portrait").get("ok",false) and snap(f,LENTA)==prior,"repeat photo subject cannot farm same-day loyalty")
 if not good(f,LENTA,"photo","workspace"):return
 check(not act(f,LENTA,"photo","detail").get("ok",false),"third photo today is rejected instead of crediting duplicate loyalty")
 if not good(f,LENTA,"story","morning") or not good(f,LENTA,"poll","next"):return
 var before_poll:Dictionary=snap(f,LENTA)
 var old_poll:Array=before_poll.get("active",{}).get("poll",{}).get("votes",[])
 var old_votes:int=int(old_poll[0])+int(old_poll[1]) if old_poll.size()==2 else -1
 step(f,240)
 var later:Dictionary=snap(f,LENTA)
 var later_poll:Array=later.get("active",{}).get("poll",{}).get("votes",[])
 var new_votes:int=int(later_poll[0])+int(later_poll[1]) if later_poll.size()==2 else -1
 check(new_votes>old_votes and old_votes>=0,"a story poll gains actual votes over game time",[old_votes,new_votes,later.get("active",{})])
 check(not act(f,LENTA,"poll","theme").get("ok",false),"one active story cannot reuse a second poll to farm engagement")
 check(not act(f,LENTA,"story","behind").get("ok",false),"one active story at a time")
 check(not snap(f,LENTA).get("sponsor",{}).get("available",false),"one active day alone cannot qualify for partnership")
 step(f,DAY)
 var rec:Dictionary=snap(f,LENTA).get("recommendation",{})
 if not check(not rec.is_empty() and not str(rec.get("subject","")).is_empty(),"resolved story poll influences the next photo recommendation",rec):return
 if not good(f,LENTA,"photo",rec.subject):return
 check(newest(snap(f,LENTA)).get("recommended",false) and snap(f,LENTA).get("recommendation",{}).is_empty(),"matching the poll recommendation consumes and credits the preference exactly once")
 for i in 6:
  if snap(f,LENTA).get("sponsor",{}).get("available",false):break
  step(f,DAY)
  if not good(f,LENTA,"photo","portrait") or not good(f,LENTA,"photo","detail") or not good(f,LENTA,"story","behind"):return
  if not good(f,LENTA,"poll","theme"):return
  step(f,240)
 var stats:Dictionary=snap(f,LENTA).get("stats",{})
 check(int(stats.get("regulars",0))>=18 and int(stats.get("days",0))>=2 and snap(f,LENTA).sponsor.available,"regulars and active days actually unlock a partner offer",snap(f,LENTA))
 var payout:=model("sponsor_adapter")
 payout.life.s=f.life.s.duplicate(true)
 payout.life.autosave=true
 var host=host_for(payout)
 var ledger_size:int=payout.life.s.ledger.size()
 var claim:Dictionary=host.social_action(LENTA,"claim_ad")
 check(claim.get("ok",false) and int(payout.life.s.cash)==initial_cash+260 and payout.life.s.ledger.size()==ledger_size+1 and int(payout.life.s.ledger.back().amount)==260,"actual Game payment posts one partner credit to the existing wallet ledger")
 check(not host.social_action(LENTA,"claim_ad").get("ok",false) and payout.life.s.cash==initial_cash+260 and payout.life.s.ledger.size()==ledger_size+1,"actual Game cannot double-credit sponsorship")
 host.free()
 var paid:=model("paid_sponsor_reload",false)
 paid.life.save_path=payout.life.save_path
 if check(paid.life.load_game() and paid.life.s.cash==initial_cash+260 and paid.life.s.ledger.size()==ledger_size+1 and snap(paid,LENTA).sponsor.claimed,"sponsor receipt and claimed status survive immediate A/B reload together"):
  var paid_host=host_for(paid)
  check(not paid_host.social_action(LENTA,"claim_ad").get("ok",false) and paid.life.s.cash==initial_cash+260,"relaunch cannot redeem an already credited sponsor")
  paid_host.free()
 var offered:=act(f,LENTA,"claim_ad")
 check(offered.get("ok",false) and int(offered.get("rub",0))==260,"qualified partnership authorizes exactly ₽260 for Game to commit",offered)
 check(not act(f,LENTA,"claim_ad").get("ok",false) and f.life.s.cash==initial_cash,"same partner offer cannot be claimed again and model does not directly charge or pay")
 check(f.life.s.career.subscribers==0,"photo and story loyalty do not change the original subscriber counter")

func efir_cases()->void:
 var f:=model("efir")
 check(not act(f,EFIR,"respond","answer").get("ok",false) and not act(f,EFIR,"end").get("ok",false),"no reaction or payout is available outside a live session")
 if not good(f,EFIR,"start","chat"):return
 var initial:Dictionary=snap(f,EFIR).get("active",{})
 check(initial.get("topic")=="chat" and not initial.get("chat",[]).is_empty() and initial.get("challenge_votes",[]).size()==2,"live opens real chat, challenge votes and the chosen subject",initial)
 check(not act(f,EFIR,"start","setup").get("ok",false) and snap(f,EFIR).active==initial,"cannot restart over a running live session")
 if not good(f,EFIR,"respond","answer") or not good(f,EFIR,"topic","challenge"):return
 var switched:Dictionary=snap(f,EFIR).active
 check(switched.topic=="challenge" and str(switched.get("responses"))!=str(initial.get("responses")),"mid-session topic switch changes live state after a real chat answer")
 if not good(f,EFIR,"respond","challenge") or not good(f,EFIR,"respond","demo"):return
 check(snap(f,EFIR).active.challenge_state=="done" and int(snap(f,EFIR).active.round)==4,"demonstration completes the accepted challenge in four actual live beats")
 check(good(f,EFIR,"respond","answer") and int(snap(f,EFIR).active.round)==5,"a completed challenge doesn't lock continuing chat after the fourth live beat")
 if not good(f,EFIR,"end"):return
 var finished:=snap(f,EFIR)
 check(finished.get("active",{}).is_empty() and finished.get("history",[]).size()==1 and int(finished.stats.views)>0,"finishing deposits an actual replay and simulated viewers exactly once",finished)
 check(not act(f,EFIR,"end").get("ok",false) and snap(f,EFIR)==finished,"ending a completed live again cannot duplicate metrics")
 check(f.life.s.career.subscribers==0,"live viewers never count as own shared-channel subscribers")

func migrates()->void:
 var old:=model("old_code")
 old.channel.create_channel("Старый канал")
 old.life.s.career.subscribers=MINI_SUBS
 old.life.sms_update(MINI_SUBS)
 old.life.sms_pay("internet",int(old.life.sms_thread("internet").sequence))
 old.life.sms_reply("collab","pitch")
 old.life.s.towel_mode=true
 old.life.s.hygiene=42.5
 old.life._carry=.25
 old.life.begin_sleep(2)
 var prior:Dictionary=old.life.s.duplicate(true)
 prior.erase("social")
 var bytes:PackedByteArray=old.life._encode_snapshot({"magic":LIFE.SAVE_MAGIC,"version":1,"revision":11,"carry":.25,"state":prior})
 var code:=PORTABLE.encode(bytes)
 var dest:=model("restored_old",false)
 if not check(code.ok and dest.life.inspect_portable_save(code.text).ok and dest.life.import_portable_save(code.text).ok,"real legacy version-one portable save without social state imports unchanged"):return
 var opened:=model("old_scene_reload",false)
 opened.life.save_path=dest.life.save_path
 if not check(opened.life.load_game(),"native Life reads committed import after actual new-model reload"):return
 check(opened.life.s.sms==prior.sms and opened.life.s.cash==prior.cash and opened.life.s.career==prior.career,"legacy restore preserves paid SMS, collab answer and original audience")
 check(opened.life.s.towel_mode and opened.life.s.hygiene==42.5 and opened.life.activity().get("kind")=="sleep" and is_equal_approx(opened.life._carry,.25),"legacy timed sleep and wardrobe/hygiene are not rewritten")
 for platform in [KADR,ISKRA,LENTA,EFIR]:
  check(snap(opened,platform).get("history",[]).is_empty(),"legacy save has clean initial state for "+platform)
 var native:=model("old_native",false)
 var old_slot:=FileAccess.open(native.life.save_path+".a",FileAccess.WRITE)
 if not check(old_slot!=null,"old native A/B fixture opens in a disposable profile"):return
 old_slot.store_buffer(bytes);old_slot.close()
 check(native.life.load_game() and native.life.s.sms==prior.sms and native.life.activity()==prior.personal_action,"old native A/B also loads with ongoing action and existing SMS")

const MINI_SUBS:=100001

func persists()->void:
 var src:=model("active_source")
 src.channel.create_channel("Переносимый блог")
 if not good(src,KADR,"capture","intro") or not short_post(src,"original","В очереди") or not good(src,LENTA,"story","behind") or not good(src,LENTA,"poll","theme") or not good(src,EFIR,"start","setup"):return
 var state:Dictionary=src.life.s.social.duplicate(true)
 var result:Dictionary=src.life.export_portable_save()
 if not check(result.ok,"mixed draft, delayed post, active story poll and live can export together",result):return
 var importer:=model("active_dest",true)
 if not short_post(importer,"trend","Старое видео с незакрытой статистикой"):return
 if not check(importer.life.import_portable_save(result.text,true).ok,"portable import commits all four formats over an existing disposable career"):return
 var previous:Dictionary=importer.life.s.duplicate(true)
 var host=host_for(importer)
 check(not host.social_action(LENTA,"photo","portrait").get("ok",false) and importer.life.s==previous,"actual old Game scene cannot apply a social action after import")
 host._on_career_minute(int(importer.life.s.minute),int(importer.life.s.minute)+240,"idle")
 check(importer.life.s==previous,"actual old Game time callback does not settle stale platform counters after import")
 host.free()
 var dst:=model("active_dest_reload",false)
 dst.life.save_path=importer.life.save_path
 if not check(dst.life.load_game(),"fresh Life and already-constructed Social observe the imported save"):return
 check(dst.life.s.social==state and dst.life.s.minute==src.life.s.minute,"same global minute and exact social state after reload")
 for platform in [KADR,ISKRA,LENTA,EFIR]:
  check(snap(src,platform)==snap(dst,platform),"same view after restoring "+platform)
 # Live expiry (if any) and delayed waves must be evaluated using the same
 # absolute minute irrespective of whether the story was loaded.
 step(src,360);step(dst,360)
 check(src.life.s.social==dst.life.s.social,"equal positive time after restore advances polls/reach exactly once")
 for choice in ["root type","other platform","bad metric","unsound edit","invalid live replies","string claimed","malformed trend bool","future publication"]:
  var corrupted:Dictionary=src.life.s.duplicate(true)
  match choice:
   "root type":corrupted.social=false
   "other platform":corrupted.social["not_a_platform"]={}
   "bad metric":corrupted.social.lenta.stats.views=false
   "unsound edit":corrupted.social.kadr.draft.assembled=true
   "invalid live replies":corrupted.social.efir.active.responses={}
   "string claimed":corrupted.social.lenta.claimed="false"
   "malformed trend bool":corrupted.social.iskra.history[0].fresh_trend="false"
   "future publication":corrupted.social.iskra.history[0].at=int(corrupted.minute)+1
  var raw:PackedByteArray=src.life._encode_snapshot({"magic":LIFE.SAVE_MAGIC,"version":1,"revision":17,"carry":.25,"state":corrupted})
  var code:=PORTABLE.encode(raw)
  check(not src.life._valid_state(corrupted) and code.ok and not src.life.inspect_portable_save(code.text).ok,"malformed social save cannot enter game: "+choice)

func interleaved_publications()->void:
 var f:=model("interleaved")
 var host=host_for(f)
 f.life.minute_hook=host._on_career_minute
 if not check(host.social_action(KADR,"name_channel","Кадр и старые ролики").get("ok",false) and f.channel.start_video("vlog","morning").ok,"traditional editor reserves a draft ID before Kadr release"):
  f.life.minute_hook=Callable();host.free();return
 check(f.life.begin_sleep(1),"fixture starts normal blocking sleep")
 var original:Dictionary=f.life.s.social.duplicate(true)
 check(not host.social_action(KADR,"capture","intro").get("ok",false) and f.life.s.social==original and f.life.activity().get("kind")=="sleep","actual Game keeps interactive capture out of an already running personal action")
 f.life.advance_minutes(60)
 for shot in ["intro","process","ending"]:
  check(host.social_action(KADR,"capture",shot).get("ok",false),"actual Game routes a Kadr scene: "+shot)
 if not check(host.social_action(KADR,"assemble").get("ok",false) and host.social_action(KADR,"cover","mint").get("ok",false) and host.social_action(KADR,"publish","Новая работа: Кадр").get("ok",false),"actual Game commits Kadr draft into the owned channel while old draft waits"):
  f.life.minute_hook=Callable();host.free();return
 for name in ["prepare","record","edit"]:
  if not check(f.channel.start_stage(name).ok,"old draft resumes its existing stage: "+name):
   f.life.minute_hook=Callable();host.free();return
  var action:Dictionary=f.life.activity()
  f.life.advance_minutes(int(action.end)-int(f.life.s.minute))
 if not check(f.channel.publish("Раньше начатый выпуск","sun").ok,"older ID can validly publish after the newer Kadr cohort"):
  f.life.minute_hook=Callable();host.free();return
 var timeline:Array=f.life.s.career.publications
 check(timeline.size()==2 and int(timeline[0].id)>int(timeline[1].id),"cohorts stay in chronological order even when their IDs are not monotone",timeline.size())
 f.life.advance_minutes(2*DAY)
 var chron:Dictionary=host.social_snapshot(KADR)
 var video:=newest(chron)
 check(timeline[0].cover=="mint" and video.get("channel_id")==timeline[0].id and video.get("views")==timeline[0].views and video.get("followers")==timeline[0].subscribers,"actual Kadr analytics finds the older-published higher-ID cohort and displays real metrics",[video.get("views"),timeline[0].views])
 check(chron.channel_subscribers==f.life.s.career.subscribers and chron.channel_views==f.life.s.career.views,"shared Kadr channel heading keeps authoritative long-form account totals")
 f.life.minute_hook=Callable()
 host.free()

func run()->void:
 if OS.get_environment("XDG_DATA_HOME").is_empty():printerr("Use an isolated XDG_DATA_HOME.");quit(2);return
 kadr_cases()
 iskra_cases()
 lenta_cases()
 efir_cases()
 migrates()
 persists()
 interleaved_publications()
 print("SOCIAL_PLATFORMS57_RESULT ",checks," checks failures=",failures)
 quit(0 if failures.is_empty() else 1)
