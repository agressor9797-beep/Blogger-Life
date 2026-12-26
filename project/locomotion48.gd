extends "res://walk.gd"
# One apartment motion driver. This has no write access to the world's pawn:
# the caller passes displacement AFTER move_and_slide(). Measured clips only
# supply pose, speed calibration, yaw rate, and the sole-contact intervals.
const DIR="res://data/mocap48/"
const TAKE_KEYS=["walk01","walk02","walk03","walk04","walk05"]
const EXTRA=["turn_left180","turn_right180","walk_start","walk_stop","turn_left45","turn_right45","turn_left90","turn_right90"]
var tracks={}
var leg_indices=[]
var bones=[]
var take="walk02"
var explicit_take=false
var ik_enabled=true
var root_motion_debug=false
var stride_scale=1.
var state_key="idle"
var active_clip=""
var active_time=0.
var previous_clip=""
var previous_time=0.
var previous_rate=1.
var previous_pose=[]
var previous_hip=Vector3.ZERO
var previous_contacts=Vector2.ZERO
var frame_pose=[]
var frame_hip=Vector3.ZERO
var contacts=Vector2.ZERO
var transition=1.
var transition_seconds=.22
var playback_rate=1.
var kinematic_speed=0.
var clip_speed=0.
var authored_motion=Vector3.ZERO
var last_heading=0.
var angular_speed=0.
var intent_strength=0.
var intent_error=0.
var blocked_time=0.
var time_in_state=0.
var waiting_for_pose=false
var missing_bank=false

func bind_bank(owner:Node):
 # The editor owns the bounded immutable decoder cache, so it survives a
 # room revisit but is released with the editor (no process-static refs).
 var cache=owner.get_meta("walk_bank49",[])
 if cache.is_empty():
  for key in TAKE_KEYS+EXTRA:
   var path=DIR+key+".json"
   if not ResourceLoader.exists(path,"JSON"):continue
   var res=load(path)
   if res!=null and res.data is Dictionary:add_track(key,res.data)
  for i in bones.size():
   var key:String=bones[i]
   if key.begins_with("Thigh") or key.begins_with("Shin"):leg_indices.append(i)
  owner.set_meta("walk_bank49",[tracks,bones,leg_indices])
 else:
  tracks=cache[0];bones=cache[1];leg_indices=cache[2]
 landings.resize(5)
 widths=[.09,.09,.09,.09,.09]
 var args=OS.get_cmdline_user_args()
 for arg in args:
  if arg=="--ik=off":ik_enabled=false
  if arg=="--root-motion":root_motion_debug=true
  if arg.begins_with("--take=") and tracks.has(arg.trim_prefix("--take=")):
   take=arg.trim_prefix("--take=");explicit_take=true
 if not tracks.has(take):
  for key in TAKE_KEYS:
   if tracks.has(key):take=key;break
 missing_bank=not tracks.has(take)

func add_track(key:String,src:Dictionary):
 if not src.has_all(["bones","rot","hip","period","contact"]):return
 if src.rot.size()<4 or src.rot.size()!=src.hip.size() or src.rot.size()!=src.contact.size():return
 if src.bones.is_empty() or (not bones.is_empty() and src.bones!=bones):return
 var rec={}
 rec["rows"]=[]
 rec["hip"]=[]
 rec["contact"]=[]
 rec["travel"]=[]
 rec["yaw"]=[]
 rec["period"]=maxf(.08,float(src.period))
 rec["loop"]=bool(src.get("loop",false))
 rec["distance"]=float(src.get("distance",0.))
 var end=src.get("travel_end",[])
 rec["travel_end"]=Vector3(end[0],end[1],end[2]) if end.size()==3 else Vector3.ZERO
 rec["half"]=int(src.get("half",int(src.rot.size()/2.)))
 rec["source"]=str(src.get("source",""))
 for j in src.rot.size():
  if src.rot[j].size()!=src.bones.size():return
  var pose=[]
  for q in src.rot[j]:
   pose.append(Quaternion(q[0],q[1],q[2],q[3]).normalized())
  rec.rows.append(pose)
  var h=src.hip[j]
  rec.hip.append(Vector3(h[0],h[1],h[2]))
  var c=src.contact[j]
  rec.contact.append(Vector2(clampf(c[0],0.,1.),clampf(c[1],0.,1.)))
  if src.has("travel") and src.travel.size()>j:
   var p=src.travel[j];rec.travel.append(Vector3(p[0],p[1],p[2]))
  if src.has("yaw") and src.yaw.size()>j:rec.yaw.append(float(src.yaw[j]))
 if bones.is_empty():bones=src.bones
 tracks[key]=rec

func select_take(key:String)->bool:
 if state_key!="idle" or not key in TAKE_KEYS or not tracks.has(key):return false
 take=key;explicit_take=true
 return true
func floor_at(_p):
 return 0.
func free_flat_surface()->bool:
 return true
func advance(_stage,_dt):
 pass
func read_intent(strength:float,error:float):
 intent_strength=strength
 intent_error=error
func travel_position(rec:Dictionary,time:float)->Vector3:
 if rec.travel.size()!=rec.rows.size():return Vector3.ZERO
 var p=phase(rec,time)
 var i=int(p.x);var j=int(p.y)
 var result:Vector3=rec.travel[i].lerp(rec.travel[j]+(rec.travel_end if rec.loop and j<i else Vector3.ZERO),p.z)
 if rec.loop:result+=rec.travel_end*floor(time/float(rec.period))
 return result
func native_velocity(time:float)->Vector3:
 if not tracks.has(active_clip):return Vector3.ZERO
 var rec:Dictionary=tracks[active_clip]
 return (travel_position(rec,time+.026)-travel_position(rec,maxf(0.,time-.026)))/.052
func desired_speed()->float:
 if intent_strength<.001:return 0.
 var speed=lerpf(.28,1.30,intent_strength)
 if intent_strength<.23:speed=lerpf(.0,.51,intent_strength/.23)
 if state_key=="start" and tracks.has(active_clip):
  # Follow the measured launch envelope rather than pulling One down
  # the hallway during the performer's preparatory weight transfer.
  var launch=native_velocity(active_time+.072).length()
  speed=minf(speed,maxf(.16,launch*1.36+.11))
 return speed
func diagnostic_root_velocity(heading:float,aim:Vector3)->Vector3:
 # Comparison mode only: extracted travel can drive the collision body,
 # still using move_and_slide(). Pose-only default is more steerable.
 if not root_motion_debug or aim.length_squared()<.001 or not tracks.has(active_clip):return aim
 var v=native_velocity(active_time)*maxf(.27,playback_rate)
 v.x=clampf(v.x,-.23,.23)
 v.y=0.
 if state_key!="pivot":v.z=maxf(0.,v.z)
 return v.limit_length(aim.length()*1.08).rotated(Vector3.UP,heading)
func natural_turn_rate()->float:
 var base=lerpf(3.55,2.52,smoothstep(.12,1.23,kinematic_speed))
 if state_key!="pivot" or not tracks.has(active_clip):return base
 var rec:Dictionary=tracks[active_clip]
 if rec.yaw.size()<4:return base
 var n:int=rec.yaw.size()
 var coverage=absf(rec.yaw[n-1]-rec.yaw[0])
 if coverage<.22:return base
 var p=clampf(active_time/float(rec.period),0.,1.)*(n-1)
 var k=mini(floori(p),n-2)
 var lo=maxi(0,k-1)
 var hi=mini(n-1,k+3)
 var recorded=absf(float(rec.yaw[hi])-float(rec.yaw[lo]))*float(n-1)/maxf(1.,float(hi-lo))/float(rec.period)
 return clampf(recorded*maxf(.66,playback_rate)+base*.19,.68,3.8)
func phase(rec:Dictionary,time:float)->Vector3:
 var count:int=rec.rows.size()
 var u=fposmod(time,float(rec.period))/float(rec.period) if rec.loop else clampf(time/float(rec.period),0.,1.)
 var f=u*float(count if rec.loop else count-1)
 var i=mini(floori(f),count-1)
 var j=(i+1)%count if rec.loop else mini(i+1,count-1)
 return Vector3(i,j,f-floor(f))
func choose_walk(mode:String)->String:
 if explicit_take:return take
 if mode=="slow" and tracks.has("walk01"):return "walk01"
 if mode=="fast" and tracks.has("walk04"):return "walk04"
 return take
func begin(key:String,clip:String,blend:float,seek=-1.):
 if state_key==key and active_clip==clip:return
 var sync=.0
 if tracks.has(active_clip) and tracks[active_clip].loop and tracks.has(clip) and tracks[clip].loop:
  sync=fposmod(active_time/float(tracks[active_clip].period),1.)
 elif tracks.has(clip) and tracks[clip].loop and frame_pose.size()==bones.size():
  # Match the incoming foot support pattern rather than always playing
  # frame zero after a running transition, pivot, or cancelled stop.
  var cand:Dictionary=tracks[clip]
  var best=INF
  for i in range(0,cand.rows.size(),2):
   var cost=(contacts-cand.contact[i]).length_squared()*.65
   for k in leg_indices:cost+=(1.-absf(frame_pose[k].dot(cand.rows[i][k])))*3.1
   if cost<best:best=cost;sync=float(i)/float(cand.rows.size())
 # Transition snapshots retain the visible last blend for interruption
 # rather than jumping back to its unblended outgoing source.
 previous_clip=active_clip;previous_time=active_time;previous_rate=playback_rate
 previous_pose=frame_pose.duplicate();previous_hip=frame_hip;previous_contacts=contacts
 transition=0.;transition_seconds=blend
 state_key=key;active_clip=clip;time_in_state=0.
 active_time=maxf(0.,(seek if seek>=0. else sync)*float(tracks[clip].period)) if tracks.has(clip) else 0.
 if not data_pose and key!="idle":plan_serial+=1
func sync_physical(pos:Vector3,heading:float,speed:Vector3,dt:float):
 if missing_bank:return
 kinematic_speed=speed.length()
 var turn=angle_difference(last_heading,heading)/maxf(dt,.001)
 last_heading=heading
 angular_speed=lerpf(angular_speed,turn,1.-exp(-dt*13.))
 route_gain=lerpf(route_gain,smoothstep(.08,1.27,kinematic_speed),1.-exp(-dt*9.))
 turn_gain=lerpf(turn_gain,clampf(angular_speed*.34,-1.,1.),1.-exp(-dt*9.))
 var pressing=intent_strength>.03
 var want_pivot=pressing and (absf(intent_error)>(.30 if state_key=="pivot" else .62) or absf(angular_speed)>.93) and kinematic_speed<.237
 if pressing and kinematic_speed<.046 and absf(angular_speed)<.17:blocked_time+=dt
 else:blocked_time=0.
 var blocked=blocked_time>.16
 var pace="slow" if kinematic_speed<.61 else ("fast" if kinematic_speed>1.10 else "walk")
 if active_clip==choose_walk("slow") and state_key=="slow" and kinematic_speed<.67:pace="slow"
 if state_key=="fast" and kinematic_speed>1.03:pace="fast"
 if want_pivot and not blocked:
  if state_key!="pivot":
   # BVH headings are in One space (+Z forward): enter the selected
   # mirrored-name bank clip from the actual sign of applied rotation.
   var direction="left" if intent_error>0. else "right"
   var turn_key="turn_"+direction+("90" if absf(intent_error)>.95 else "45")
   if absf(intent_error)>2.36 and tracks.has("turn_"+direction+"180"):turn_key="turn_"+direction+"180"
   if not tracks.has(turn_key):turn_key="turn_"+direction+"90"
   if tracks.has(turn_key):
    # Skip empty leading idle in the capture; the turn itself still drives
    # hips/feet and the steering-rate proposal from its actual yaw markers.
    var yaw_list:Array=tracks[turn_key].yaw
    var m=0
    while m<yaw_list.size()/3 and absf(float(yaw_list[m]))<.13:m+=1
    var seek_at=float(m)/maxf(1.,float(yaw_list.size()-1))
    begin("pivot",turn_key,.17,seek_at)
 elif not pressing or blocked:
  if state_key!="idle" and state_key!="stop":
   if blocked and tracks.has("walk_stop"):begin("stop","walk_stop",.20,.49)
   elif tracks.has("walk_stop"):begin("stop","walk_stop",.20,.16)
   else:begin("idle","",.23)
 elif state_key=="idle" or state_key=="stop" or state_key=="pivot":
  if state_key=="idle" and tracks.has("walk_start") and kinematic_speed>.035:
   begin("start","walk_start",.18,.23)
  elif kinematic_speed>.06:
   begin(pace,choose_walk(pace),.22)
 elif state_key=="start":
  if active_time>=float(tracks[active_clip].period)*.72 and kinematic_speed>.07:
   begin(pace,choose_walk(pace),.23)
 elif state_key!=pace:
  begin(pace,choose_walk(pace),.21)
 if state_key=="stop" and tracks.has(active_clip) and kinematic_speed<.055 and (active_time>=float(tracks[active_clip].period)*.70 or (blocked and time_in_state>.25)):
  begin("idle","",.22)
 active=state_key!="idle" or weight>.005
 data_pose=active
 settling=state_key in ["stop","idle"]
 time_in_state+=dt
 transition=minf(1.,transition+dt/maxf(transition_seconds,.001))
 weight=move_toward(weight,float(state_key!="idle"),dt*5.2)
 if tracks.has(active_clip):
  var rec:Dictionary=tracks[active_clip]
  clip_speed=float(rec.distance)/float(rec.period)
  if rec.loop:
   var stride=lerpf(.80,1.06,smoothstep(.22,maxf(.23,clip_speed),kinematic_speed))
   var rate=clampf(kinematic_speed/maxf(.16,clip_speed*stride),.27,1.48)
   if kinematic_speed<.025:rate=.0
   playback_rate=lerpf(playback_rate,rate,1.-exp(-dt*16.))
  else:
   var rate=.88
   if state_key=="start":rate=1.14
   if state_key=="stop":rate=1.21
   if state_key=="pivot":rate=clampf(absf(angular_speed)*.41+.42,.54,1.38)
   playback_rate=lerpf(playback_rate,rate,1.-exp(-dt*13.))
  var raw_stride=clampf(kinematic_speed/maxf(.25,clip_speed*playback_rate),.58,1.18) if rec.loop else 1.
  stride_scale=lerpf(stride_scale,raw_stride,1.-exp(-dt*12.))
  active_time+=dt*playback_rate
  # One frame lookup and no transient pose/metadata arrays.
  var p=phase(rec,active_time)
  var a=int(p.x);var b=int(p.y);var f=p.z
  var alpha=smoothstep(0.,1.,transition)
  var has_prev=previous_pose.size()==bones.size()
  var left:Array=rec.rows[a]
  var right:Array=rec.rows[b]
  frame_pose.resize(bones.size())
  for i in bones.size():
   var q:Quaternion=left[i].slerp(right[i],f).normalized()
   var prev:Quaternion=previous_pose[i] if has_prev else q
   frame_pose[i]=prev.slerp(q,alpha).normalized()
  frame_hip=previous_hip.lerp(rec.hip[a].lerp(rec.hip[b],f),alpha)
  contacts=previous_contacts.lerp(rec.contact[a].lerp(rec.contact[b],f),alpha)
  authored_motion=rec.travel[a].lerp(rec.travel[b],f) if rec.travel.size()==rec.rows.size() else Vector3.ZERO
  var frame=p.x+p.z
  var half=float(rec.half)
  var left_swing=rec.loop and frame>=half
  if not rec.loop:left_swing=contacts.x<contacts.y
  lifted=0 if left_swing else 1
  sample_u=clampf((frame-half)/(float(rec.rows.size())-half),0.,1.) if left_swing and rec.loop else clampf(frame/half,0.,1.)
  step=1
  var place=Vector3(pos.x,heading,pos.z)
  var ahead=Vector3(pos.x,heading+angular_speed*.13,pos.z)
  for k in 4:landings[k]=place
  landings[4]=ahead
 else:
  contacts=contacts.lerp(Vector2.ZERO,1.-exp(-dt*10.))
  if weight<=.0001:
   frame_pose.clear();frame_hip=Vector3.ZERO;data_pose=false;active=false
