extends Node
## One resident soundtrack across scene/wardrobe changes. Bounded reusable voices,
## genuine stereo music + mono point sources; every resource is shipped in the APK.
const ROOM := preload("res://audio/ambience.gd")
const SAVE := "user://audio57.cfg"
const MUSIC := {
 "title":["menu_01","menu_02"], "editor":["editor_01","editor_02"],
 "day":["day_01","day_02"], "night":["night_01","night_02"]}
const MIX := {"master":"Master","music":"Music","ambient":"Ambience","foley":"SFX","ui":"UI"}
const DEFAULTS := {"master":.91,"music":.56,"ambient":.78,"foley":.84,"ui":.65}
# gain before bus, concurrent priority, minimum repeat interval in seconds
const COUNTS70 := {"duvet":1,"sheets":1,"linen":1,"spray":1,"flush":1,"hanger":1,"typing":5}
const FX := {
 "duvet":[-2.,2,.45],"sheets":[-2.,2,.45],"linen":[-7.,2,.45],
 "spray":[-3.,2,1.],"flush":[-4.,2,1.],"hanger":[-2.,1,.35],"typing":[-5.,1,.53],
 "cloth":[-7.,0,.18],"key":[-7.,0,.055],"mouse":[-5.,0,.06],
 "chair_sit":[-2.,2,.1],"chair_up":[-2.,2,.10],"eat":[-2.,1,.19],"yawn":[-4.,2,.80],
 "closet_open":[-1.,2,.12],"closet_close":[-1.,2,.12],"fridge_open":[-1.,2,.12],"fridge_close":[-1.,2,.12],
 "dress":[-4.,2,.14],"pc_on":[-2.,2,.20],"record_start":[-3.,2,.15],"record_end":[-3.,2,.15],
 "edit_done":[-4.,3,.15],"publish":[-3.,3,.15],"money":[-4.,3,.12],"purchase":[-3.,2,.12],
 "delivery":[-2.,3,.38],"notify":[-4.,2,.15],"level_up":[-3.,3,.25],"ui":[-4.,1,.040]}
const FX_2D := ["ui","purchase","money","publish","edit_done","notify","level_up","delivery"]
const FADE := 2.45
var levels:Dictionary=DEFAULTS.duplicate()
var stage_ref:WeakRef
var room_ref:WeakRef
var environment:Node3D
var rng:=RandomNumberGenerator.new()
var context:=""
var minute:=1080
var paused_world:=false
var initialized:=false
var sleeping:=false
var music:Array[AudioStreamPlayer]=[]
var plane:Array[AudioStreamPlayer]=[]
var space:Array[AudioStreamPlayer3D]=[]
var envelope:=[0.,0.]
var starts:=[0.,0.]
var focus:=0
var fade_age:=FADE
var next_check:=0.
var previous_track:Dictionary={}
var previous_variant:Dictionary={}
var last_event:Dictionary={}
var samples:Dictionary={}
var cloth_in:=4
var save_in:=-1.
var missing:Dictionary={}

func setup(stage:Node)->void:
 stage_ref=weakref(stage) if stage else null
 process_mode=Node.PROCESS_MODE_ALWAYS
 if initialized:return
 initialized=true
 rng.randomize()
 for bus:String in MIX:
  var label:String=MIX[bus]
  if AudioServer.get_bus_index(label)<0:
   AudioServer.add_bus()
   var i:=AudioServer.bus_count-1
   AudioServer.set_bus_name(i,label)
   AudioServer.set_bus_send(i,&"Master")
 var c:=ConfigFile.new()
 if c.load(SAVE)==OK:
  for k:String in MIX:
   var saved:Variant=c.get_value("sounds",k,DEFAULTS[k])
   if typeof(saved) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(saved)):
    levels[k]=clampf(float(saved),0.,1.)
 for k:String in MIX:_apply_gain(k)
 for i in 2:
  var p:=AudioStreamPlayer.new();p.name="Soundtrack"+str(i);p.bus=&"Music";p.volume_db=-80.
  add_child(p);music.append(p)
 for i in 5:
  var p:=AudioStreamPlayer.new();p.name="InterfaceVoice"+str(i);add_child(p);plane.append(p)
 for i in 9:
  var p:=AudioStreamPlayer3D.new();p.name="RoomVoice"+str(i)
  p.bus=&"SFX";p.unit_size=2.1;p.max_distance=17.;p.max_db=0.
  p.attenuation_filter_cutoff_hz=7500;p.attenuation_filter_db=-8.;p.panning_strength=.72
  add_child(p);space.append(p)
 set_process(true)

func _key(bus:String)->String:
 match bus.to_lower():
  "master","general","overall":return "master"
  "music":return "music"
  "ambient","ambience","ambiance","environment":return "ambient"
  "foley","sfx","effects":return "foley"
  "ui","interface":return "ui"
 return ""

func get_level(bus:String)->float:
 return float(levels.get(_key(bus),0.))

func set_level(bus:String,value:float)->void:
 var k:=_key(bus)
 if k=="" or not is_finite(value):return
 var v:=clampf(value,0.,1.)
 if is_equal_approx(v,levels[k]):return
 levels[k]=v
 if initialized:_apply_gain(k)
 # Do not write to device storage on each pointer motion.
 save_in=.32

func _apply_gain(k:String)->void:
 var b:=AudioServer.get_bus_index(MIX[k])
 if b<0:return
 var v:float=levels[k]
 AudioServer.set_bus_volume_db(b,linear_to_db(maxf(.0001,v)))
 AudioServer.set_bus_mute(b,v<=.00001)

func flush_levels()->void:
 if save_in<0.:return
 var c:=ConfigFile.new()
 for k:String in MIX:c.set_value("sounds",k,levels[k])
 var tmp:=SAVE+".tmp"
 var err:=c.save(tmp)
 if err==OK:err=DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(SAVE))
 if err!=OK:push_warning("Не удалось сохранить настройки звука: "+error_string(err))
 save_in=-1. if err==OK else 2.

func set_scene(value:String)->void:
 var next:="title" if value=="menu" else value
 if not MUSIC.has(next):return
 if not initialized:setup(get_parent())
 if next==context:return
 queued_song=null
 queued_context=""
 context=next
 _update_room()
 _switch_music()

func world_scene()->String:
 return "night" if minute<330 or minute>=1200 else "day"

func set_clock(m:int)->void:
 minute=posmod(m,1440)
 if is_instance_valid(environment):environment.set_minute(minute)
 if context in ["day","night"]:
  var next:=world_scene()
  if next!=context:set_scene(next)

func bind_room(roam:Node3D)->void:
 var old:Node=_roam()
 if old==roam and is_instance_valid(environment):return
 if is_instance_valid(environment):
  environment.set_active(false);environment.queue_free();environment=null
 for v in space:v.stop()
 cloth_in=rng.randi_range(4,7)
 room_ref=weakref(roam) if roam else null
 if roam:
  environment=ROOM.new();environment.name="AtelierRoomSound";roam.add_child(environment)
  environment.set_minute(minute)
 _update_room()

func _roam()->Node:
 return room_ref.get_ref() as Node if room_ref else null

func _update_room()->void:
 if is_instance_valid(environment):
  environment.set_active(context in ["day","night"])
  environment.set_held(paused_world)
  environment.set_suspended(sleeping)
 if context not in ["day","night"]:
  for v in space:v.stop()

func set_paused(on:bool)->void:
 if paused_world==on:return
 paused_world=on
 if on:flush_levels()
 _update_room()
 _hold_voices()

func _hold_voices()->void:
 for v in space:
  v.stream_paused=sleeping or paused_world
  # AudioStreamPlayer3D queues play until the physics tick. Cancel a pending
  # onset that has no active playback to pause yet.
  if (sleeping or paused_world) and v.playing and not v.stream_paused:v.stop()
 for v in plane:v.stream_paused=sleeping or (paused_world and v.bus!=&"UI")
 for p in music:p.stream_paused=sleeping

func set_backgrounded(on:bool)->void:
 if sleeping==on:return
 sleeping=on
 if on:flush_levels()
 _update_room()
 _hold_voices()

func _notification(what:int)->void:
 if not initialized:return
 if what==NOTIFICATION_APPLICATION_PAUSED:set_backgrounded(true)
 elif what==NOTIFICATION_APPLICATION_RESUMED:set_backgrounded(false)
 elif what==NOTIFICATION_WM_CLOSE_REQUEST:flush_levels()

func shutdown()->void:
 # Explicitly release pending and playing streams. Godot's audio mixer retires
 # playback handles asynchronously on its next mixing callback.
 if not initialized:return
 flush_levels()
 initialized=false
 context=""
 if queued_path!="":ResourceLoader.load_threaded_get(queued_path)
 queued_path=""
 queued_song=null
 set_process(false)
 if is_instance_valid(environment):environment.set_active(false)
 for pool in [music,plane,space]:
  for voice in pool:
   if not is_instance_valid(voice):continue
   voice.stream_paused=false
   voice.stop()
   voice.stream=null
 samples.clear()

func _exit_tree()->void:shutdown()

func _warn_once(path:String)->void:
 if missing.has(path):return
 missing[path]=true;push_warning("Нет локального звука: "+path)

func _pick_track()->String:
 var options:Array=MUSIC[context]
 var prev:=str(previous_track.get(context,""))
 var alternatives:Array=[]
 for name_ in options:
  if name_!=prev or options.size()==1:alternatives.append(name_)
 return str(alternatives[rng.randi_range(0,alternatives.size()-1)])

var queued_path:=""
var queued_context:=""
var queued_song:AudioStream

func _prime_next()->void:
 if queued_path!="" or queued_song!=null:return
 var path:="res://audio/music/"+_pick_track()+".ogg"
 if ResourceLoader.load_threaded_request(path,"AudioStream")==OK:
  queued_path=path
  queued_context=context

func _poll_song()->void:
 if queued_path=="":return
 if ResourceLoader.load_threaded_get_status(queued_path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
 var song:=ResourceLoader.load_threaded_get(queued_path) as AudioStream
 if queued_context==context:queued_song=song
 queued_path=""

func _switch_music()->void:
 var stem:=_pick_track()
 var path:="res://audio/music/"+stem+".ogg"
 if not ResourceLoader.exists(path):
  _warn_once(path);next_check=2.;return
 var resource:=queued_song
 queued_song=null
 if not resource or resource.resource_path!=path:resource=load(path) as AudioStream
 if not resource:return
 if resource is AudioStreamOggVorbis:resource.loop=false
 var dest:=1-focus
 # A rapidly tapped scene switch may interrupt a crossfade: replace the
 # quieter voice rather than cutting the dominant one. Never allocate a third.
 if music[0].playing and music[1].playing:dest=0 if envelope[0]<=envelope[1] else 1
 music[dest].stop()
 envelope[dest]=0.
 music[dest].stream=resource;music[dest].volume_db=-80.
 music[dest].play();music[dest].stream_paused=sleeping
 previous_track[context]=stem
 focus=dest;starts[0]=envelope[0];starts[1]=envelope[1];fade_age=0.;next_check=.16

func _process(dt:float)->void:
 if save_in>=0.:
  save_in=maxf(0.,save_in-dt)
  if save_in<=0.:flush_levels()
 if sleeping or context=="":return
 if fade_age<FADE:
  fade_age=minf(FADE,fade_age+dt)
  var k:=fade_age/FADE
  for i in 2:
   envelope[i]=sqrt(lerpf(float(starts[i])*float(starts[i]),1. if i==focus else 0.,k))
   music[i].volume_db=-3.0+linear_to_db(maxf(.0001,float(envelope[i])))
  if fade_age>=FADE:
   music[1-focus].stop();music[1-focus].stream=null
 next_check-=dt
 if next_check<=0.:
  next_check=.17
  _poll_song()
  var active:=music[focus]
  var remaining:=active.stream.get_length()-active.get_playback_position() if active.stream else INF
  if fade_age>=FADE and (not active.playing or remaining<=FADE+6.):
   _prime_next()
   if (not active.playing or remaining<=FADE) and queued_path=="":_switch_music()

func _clip(stem:String)->AudioStream:
 if samples.has(stem):return samples[stem] as AudioStream
 var path:="res://audio/sfx/"+stem+".wav"
 if not ResourceLoader.exists(path):_warn_once(path);return null
 var sound:=load(path) as AudioStream
 if sound:samples[stem]=sound
 return sound

var step_bags71:Dictionary={}
var recent71:Dictionary={}
func _step_pick71(id:String)->int:
 var bag:Array=step_bags71.get(id,[])
 var last:Array=recent71.get(id,[])
 if bag.is_empty():
  bag=[1,2,3,4,5]
  step_bags71[id]=bag
 # Five distinct takes in each bag. Exclude both recent takes at the seam.
 var choices:=0
 var pick:=0
 for i in bag.size():
  if bag[i] in last:continue
  choices+=1
  if rng.randi_range(1,choices)==1:pick=i
 var take:int=bag.pop_at(pick)
 last.append(take)
 if last.size()>2:last.pop_front()
 recent71[id]=last
 previous_variant[id]=take
 return take

func _variant(id:String,n:int)->int:
 if n==5 and id.begins_with("step_"):return _step_pick71(id)
 if n<=1:return 1
 var prev:=int(previous_variant.get(id,0))
 var choice:=rng.randi_range(1,n) if prev<=0 else (posmod(prev-1+rng.randi_range(1,n-1),n)+1)
 previous_variant[id]=choice
 return choice

func _voice(pool:Array,priority:int)->Variant:
 var best:Variant=null;var least:=priority;var oldest:=2147483647
 for v in pool:
  if not v.playing:return v
  var p:=int(v.get_meta("importance",0));var age:=int(v.get_meta("started",0))
  if p<least or (p==least and age<oldest):
   least=p;oldest=age;best=v
 return best

func _fire(stem:String,n:int,at:Vector3,flat:bool,ui:bool,gain:float,importance:int)->void:
 if sleeping or (paused_world and not ui):return
 if not initialized:return
 if not flat and (not is_instance_valid(_roam()) or context not in ["day","night"]):return
 var v:Variant=_voice(plane if flat else space,importance)
 if v==null:return
 var clip:=_clip(stem+"_"+str(_variant(stem,n)))
 if not clip:return
 v.stop()
 if not flat:v.global_position=at
 v.bus=&"UI" if ui else &"SFX"
 v.set_meta("importance",importance);v.set_meta("started",Time.get_ticks_msec())
 v.pitch_scale=rng.randf_range(.986,1.014) if flat else rng.randf_range(.955,1.045)
 if stem.begins_with("step_"):v.pitch_scale=rng.randf_range(.979,1.021)
 v.volume_db=gain+rng.randf_range(-.8,.4)
 v.stream=clip;v.stream_paused=false;v.play()

func _event_point(id:String)->Vector3:
 var r:=_roam()
 if not is_instance_valid(r):return Vector3.ZERO
 if id=="spray":return r.to_global(Vector3(4.32,1.44,1.97))
 if id=="flush":return r.to_global(Vector3(3.013,.55,3.53))
 if id in ["duvet","sheets","linen"]:return r.to_global(Vector3(-3.06,.72,-.84))
 if id=="hanger":return r.to_global(Vector3(-3.81,1.42,1.17))
 if id.begins_with("fridge"):return r.to_global(Vector3(2.93,1.02,-1.69))
 if id.begins_with("closet"):return r.to_global(Vector3(-3.80,1.08,1.15))
 if id in ["typing","key","mouse","pc_on","record_start","record_end"]:return r.to_global(Vector3(-.25,.84,-1.46))
 var body:Node3D=r.get("body") as Node3D
 if is_instance_valid(body):return body.global_position+Vector3.UP*(1.56 if id=="yawn" or id=="eat" else .80)
 return r.to_global(Vector3.ZERO)

func event(id:String)->void:
 event_at(id,_event_point(id))

func event_at(id:String,at:Vector3)->void:
 if not FX.has(id) or sleeping or (paused_world and id!="ui"):return
 var now:=Time.get_ticks_msec()
 var info:Array=FX[id]
 if now-int(last_event.get(id,-1000000))<float(info[2])*1000.:return
 last_event[id]=now
 # Dress can take place inside the separate fitting room, which has no roamer.
 var flat:bool=id in FX_2D or (id=="dress" and context=="editor")
 _fire(id,int(COUNTS70.get(id,3)),at,flat,id=="ui",float(info[0]),int(info[1]))

func footstep(surface:String,footwear:String,at:Vector3)->void:
 footfall71(surface,footwear,at,1.,.35)

func footfall71(surface:String,footwear:String,at:Vector3,speed:float,impact:float,interval:float=1.)->void:
 if not (surface in ["wood","carpet","tile"]) or not (footwear in ["bare","shoe"]):return
 if paused_world or sleeping or not context in ["day","night"] or not is_instance_valid(_roam()):return
 var energy:=.64*smoothstep(.15,1.3,speed)+.36*smoothstep(.035,.67,impact)
 var gain:=lerpf(-6.,-.7,energy)-9.*(1.-smoothstep(.07,.23,interval))
 _fire("step_"+surface+"_"+footwear,5,at,false,false,gain,2)
 # Subordinate textile movement; follows real contact events, never an idle timer.
 cloth_in-=1
 if cloth_in<=0:
  cloth_in=rng.randi_range(5,8)
  _fire("cloth",3,at+Vector3.UP*.78,false,false,gain-16.,0)
