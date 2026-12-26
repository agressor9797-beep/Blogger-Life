extends Node3D
## Small, genuinely positional room bed: all recordings are mono. The engine
## derives stereo pan and attenuation from the active 3D camera/listener.
const BASE := "res://audio/room_tone/"
const DESK_WINDOW := Vector3(-.34,1.66,-2.36)
const BED_WINDOW := Vector3(-3.35,1.62,-2.36)
const FRIDGE := Vector3(2.925,.66,-1.765)
const DESK := Vector3(-.22,.90,-1.79)
const PIPES := Vector3(3.55,.97,2.50)
var rng := RandomNumberGenerator.new()
var beds: Dictionary = {}
var spots: Dictionary = {}
var memory: Dictionary = {}
var last: Dictionary = {}
var timers := {"car":3.8,"bird":1.8,"house":21.}
var active := false
var held := false
var minute := 1080
var car_left := true
var car_length := 1.
var low_tick := .0
var suspension := false

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 rng.randomize()
 beds["city"] = _speaker("WindowStreet", DESK_WINDOW, 2.25, 16., -9.)
 beds["night"] = _speaker("BedroomNight", BED_WINDOW, 2.2, 15., -13.)
 beds["fridge"] = _speaker("RefrigeratorCompressor", FRIDGE, 1.0, 7.5, -12.)
 beds["pc"] = _speaker("ComputerFan", DESK, .8, 6.5, -14.)
 spots["car"] = _speaker("PassingTraffic",DESK_WINDOW,2.4,18.,-7.)
 spots["bird"] = _speaker("WindowBird",DESK_WINDOW,1.8,14.,-12.)
 spots["house"] = _speaker("BuildingFoley",PIPES,1.5,11.,-12.)
 for pair in [["city","window_city"],["night","night_air"],["fridge","fridge_motor"],["pc","pc_air"]]:
  var p:AudioStreamPlayer3D = beds[pair[0]]
  var res := _get_clip(pair[1])
  if res is AudioStreamOggVorbis:
   # Only beds loop, never the transient actors sharing the same file cache.
   res.loop=true
  p.stream=res
 _gains()
 _apply_state()

func _speaker(label:String,at:Vector3,near_distance:float,outer:float,db:float)->AudioStreamPlayer3D:
 var p := AudioStreamPlayer3D.new()
 p.name=label
 p.bus=&"Ambience"
 p.unit_size=near_distance
 p.max_distance=outer
 p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
 p.max_db=0.
 p.attenuation_filter_cutoff_hz=6300
 p.attenuation_filter_db=-13.
 p.panning_strength=.72
 p.volume_db=db
 add_child(p);p.position=at
 return p

func _get_clip(stem:String)->AudioStream:
 if memory.has(stem):return memory[stem] as AudioStream
 var path:=BASE+stem+".ogg"
 if not ResourceLoader.exists(path):
  push_warning("Нет локального звука окружения: "+path);return null
 var clip:=load(path) as AudioStream
 memory[stem]=clip
 return clip

func set_active(on:bool)->void:
 if active==on:return
 active=on
 if is_node_ready():_apply_state()

func set_held(on:bool)->void:
 if held==on:return
 held=on
 if is_node_ready():_apply_state()

func set_suspended(on:bool)->void:
 if suspension==on:return
 suspension=on
 if is_node_ready():_apply_state()

func set_minute(value:int)->void:
 var m:=posmod(value,1440)
 if minute==m:return
 minute=m
 if is_node_ready():_gains()

func _night()->float:
 var h:=minute/60.
 if h<=4.75:return 1.
 if h<7.5:return 1.-smoothstep(4.75,7.5,h)
 return smoothstep(18.5,22.,h)

func _gains()->void:
 var n:=_night()
 beds["city"].volume_db=lerpf(-9.,-21.,n)
 beds["night"].volume_db=lerpf(-65.,-12.,n)
 if active and not held and not suspension:
  _sync_night()

func _sync_night()->void:
 var p:AudioStreamPlayer3D=beds["night"]
 if _night()<=.008:
  if p.playing:p.stop()
 elif p.stream and not p.playing:
  p.play(rng.randf()*p.stream.get_length())

func _apply_state()->void:
 for key:String in beds:
  var p:AudioStreamPlayer3D=beds[key]
  if not active:
   p.stop()
  elif held or suspension:
   if p.playing:p.stream_paused=true
  elif key=="night" and _night()<=.008:
   p.stop()
  elif p.stream:
   p.stream_paused=false
   if not p.playing:p.play(rng.randf()*p.stream.get_length())
 for p:AudioStreamPlayer3D in spots.values():
  if not active:p.stop()
  else:p.stream_paused=held or suspension
 set_process(active and not held and not suspension)

func _variant(id:String)->int:
 var prev:=int(last.get(id,0))
 var x:=rng.randi_range(1,3) if prev==0 else posmod(prev-1+rng.randi_range(1,2),3)+1
 last[id]=x
 return x

# Warm one transient at a time in the background. Keep only the nine
# variants already used by the room cache. Never wait during a playback tick.
var pending_clip := ""
var warm_queue := ["birds_1","car_1","birds_2","car_2","birds_3","car_3","house_1","house_2","house_3"]

func _warm_step() -> void:
 if pending_clip!="":
  var path:=BASE+pending_clip+".ogg"
  if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
  var clip:=ResourceLoader.load_threaded_get(path) as AudioStream
  if clip:memory[pending_clip]=clip
  pending_clip=""
 if not warm_queue.is_empty():
  var stem:String=warm_queue.pop_front()
  if not memory.has(stem) and ResourceLoader.load_threaded_request(BASE+stem+".ogg","AudioStream")==OK:
   pending_clip=stem

func _exit_tree()->void:
 if pending_clip!="":
  ResourceLoader.load_threaded_get(BASE+pending_clip+".ogg")
  pending_clip=""

func _spot(id:String)->void:
 var p:AudioStreamPlayer3D=spots[id]
 match id:
  "car":
   car_left=rng.randf()>.5
   p.position=Vector3(-4.2 if car_left else 1.2,1.22,-3.15)
   p.volume_db=rng.randf_range(-10.,-6.)-4.*_night()
  "bird":
   p.position=(BED_WINDOW if rng.randf()>.52 else DESK_WINDOW)+Vector3(rng.randf_range(-.46,.46),.28,-.35)
   p.volume_db=rng.randf_range(-14.,-10.)
  "house":
   p.position=PIPES if rng.randf()>.5 else FRIDGE
 var stem: String=("birds" if id=="bird" else id)+"_"+str(_variant(id))
 if not memory.has(stem):
  timers[id]=.25
  return
 p.stream=memory[stem]
 if p.stream:
  p.pitch_scale=rng.randf_range(.965,1.035)
  p.play()
  if id=="car":car_length=maxf(.01,p.stream.get_length())

func _process(dt:float)->void:
 # 12.5 Hz is sufficient for a diffuse car heard through a shut window.
 if pending_clip!="" or not warm_queue.is_empty():_warm_step()
 low_tick+=dt
 if low_tick<.08:return
 var step:=low_tick;low_tick=0.
 var car:AudioStreamPlayer3D=spots["car"]
 if car.playing:
  var t:=clampf(car.get_playback_position()/car_length,0.,1.)
  car.position.x=lerpf(-4.2,1.2,smoothstep(.02,.98,t) if car_left else 1.-smoothstep(.02,.98,t))
 for id:String in timers:
  timers[id]=float(timers[id])-step
  if float(timers[id])>0.:continue
  match id:
   "car":timers[id]=rng.randf_range(14.,29.)*lerpf(1.,2.15,_night())
   "bird":
    timers[id]=rng.randf_range(7.,17.)
    if minute<305 or minute>=655:continue
   "house":timers[id]=rng.randf_range(32.,70.)
  _spot(id)
