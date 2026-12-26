extends RefCounted
# x,z in Starter.blend. Stops 0..4 correspond to the apartment buttons.
const POINTS=[Vector2(-.49,.43),Vector2(-1.37,-.63),Vector2(-.26,-.37),
 Vector2(1.72,-.76),Vector2(1.967,1.137),Vector2(.83,-.72),Vector2(.96,1.20)]
const FACING=[-.08,-PI/2,PI,PI,PI]
# A tree of clear aisles around the chair, the kitchen partition and the bath door.
const PARENT=[-1,0,0,5,6,0,0]
var node=0
var destination=0
var active=false
var elapsed=0.
var duration=0.
# Each landing stores x, continuous heading, z. The root travels between
# successive midpoints of these footprints, including through corners.
var landings:Array[Vector3]=[]
var stops={}
var step=0
var planned=0
var pitch=[0.,0.]
var look=0.
var stride=0.
var step_times=[]
var widths=[]
var follow=0.
var load_depth=0.
var shoulder=0.
# Secondary gait offsets belong to the skeleton, not to the collision path.
var hip_ahead=0.
var lean=0.
var chest_turn=0.
# Flexibility target (radians) for the planted knee, not a knee angle override.
var knee_floor=[0.,0.]
var ground_clearance=.115
var rocker_shoe=0
var pelvis=0.
var support=1
var plan_serial=0
var sample_u=0.
var lifted=1
var route_gain=0.
var turn_gain=0.
var data_pose=false
var base_y=0.
var settling=false
var weight=0.
var sway=0.
var swing=0.
var feet=[Vector3.ZERO,Vector3.ZERO]
var twist=[0.,0.]
# These values describe the current support phase, not physical impulses.
var contact_blend=0.
var heel_contact=false
var load_left=.5

func floor_at(p):
 var rug=minf(.78-absf(p.y-.662),1.21-absf(p.x+.431))
 return .028*smoothstep(-.055,.055,rug)+.024*smoothstep(1.36,1.52,p.x)*smoothstep(-.05,.08,p.y)

func reset():
 node=0
 destination=0
 active=false
 data_pose=false
 duration=0.
 weight=0.
 swing=0.
 sway=0.
 settling=false
 reset_pose()

func request(index):
 destination=index
 if settling and node!=index:active=false
 if not active and node!=index:
  active=true
  settling=false
  duration=0.
  elapsed=0.

func route():
 var child=destination
 while child>=0:
  if PARENT[child]==node:return child
  child=PARENT[child]
 return PARENT[node]

func add_turn(point,heading,limit):
 var start=landings.back().y
 var diff=angle_difference(start,heading)
 var n=ceili(absf(diff)/limit)
 for i in range(1,n):
  landings.append(Vector3(point.x,start+diff*i/n,point.y))

func plan(stage):
 plan_serial+=1
 planned=destination
 stops.clear()
 landings.clear()
 step=0
 elapsed=0.
 var start=node
 var pos=POINTS[node]
 landings.append(Vector3(pos.x,stage.spin,pos.y))
 landings.append(landings[0])
 while node!=planned:
  var next=route()
  var delta=POINTS[next]-pos
  var heading=atan2(delta.x,delta.y)
  add_turn(pos,heading,.79)
  heading=landings.back().y+angle_difference(landings.back().y,heading)
  var n=ceili(delta.length()/(.59*stage.morphs.leg_scale))
  # The anticipatory weight shift starts from two feet together, not
  # a steady-state stride. Shorten that very first translating step
  # without changing any corner/arrival point. Spread the remainder
  # through the aisle rather than overreaching then sinking the pelvis.
  var direct_start:=landings.size()==2 and n>1
  var first_scale=.72 if direct_start else 1.
  node=next
  var outgoing=POINTS[route()]-POINTS[node] if node!=planned else Vector2.ZERO
  var target=atan2(outgoing.x,outgoing.y) if node!=planned else FACING[node]
  var lead=clampf(angle_difference(heading,target)*.48,-.42,.42)
  for j in range(1,n+1):
   var along=float(j)/n
   if direct_start:along=lerpf(first_scale/n,1.,float(j-1)/(n-1))
   var point=pos+delta*along
   landings.append(Vector3(point.x,heading+(lead if j==n else 0.),point.y))
  pos=POINTS[node]
  stops[landings.size()-1]=node
 add_turn(pos,FACING[planned],.72)
 var end=landings.back().y+angle_difference(landings.back().y,FACING[planned])
 if absf(landings.back().y-end)>.001:landings.append(Vector3(pos.x,end,pos.y))
 landings.append(landings.back())
 # Width belongs to each landing, so a planted foot never slides inwards.
 widths.clear()
 step_times.clear()
 for i in landings.size():
  var narrow=0.
  if i>=2 and i<landings.size()-2 and not stops.has(i):
   var delta=landings[i+1]-landings[i-1]
   narrow=.017*smoothstep(.36,.84,Vector2(delta.x,delta.z).length())*(1.-smoothstep(.3,1.1,absf(delta.y)))
  widths.append(.092-narrow)
  if i+2<landings.size():step_times.append(step_time(i))
 node=start
 begin_step()

func step_time(index):
 var a=landings[index]
 var b=landings[index+2]
 var mid=landings[index+1]
 var span=Vector2(b.x-a.x,b.z-a.z).length()
 var seconds=lerpf(.49,.623,smoothstep(.0,1.06,span))
 if index==0 or index+3==landings.size():seconds+=.052
 for end in [a,b]:
  seconds=maxf(seconds,Vector2(end.x-mid.x,end.z-mid.z).length()/1.25)
 return seconds

func begin_step():
 duration=step_times[step]

# Cubic interpolation with matched velocities across different step durations.
func trajectory(a,b,c,u):
 var p=(a+b)*.5
 var q=(b+c)*.5
 var v=(b-a)*2.*duration/(duration+step_times[maxi(0,step-1)])
 var w=(c-b)*2.*duration/(duration+step_times[mini(step+1,step_times.size()-1)])
 return p.lerp(q,u*u*(3.-2.*u))+u*(1.-u)*((1.-u)*v-u*w)


# Route coordinates only. All body poses and the swing timing now come from
# marker capture, not procedural bone oscillators. Traverse every phase at
# the matching step duration, even when the Android render interval varies.
func advance(stage,dt):
 if not active:return
 if settling:
  weight=move_toward(weight,0.,dt*3.1)
  if weight<=0.:reset_pose()
  return
 if duration==0.:
  if stage.living.phone>.01 or stage.living.tidy>.01:return
  plan(stage)
 weight=move_toward(weight,1.,dt*2.75)
 elapsed+=dt
 sample_u=minf(1.,elapsed/duration)
 var a=landings[step]
 var b=landings[step+1]
 var c=landings[step+2]
 var r=trajectory(a,b,c,sample_u)
 var level=floor_at(Vector2(r.x,r.z))
 stage.pivot.position=Vector3(r.x,base_y+level,r.z)
 stage.angle=r.y
 stage.spin=r.y
 lifted=posmod(step+support,2)
 var speed=Vector2(c.x-a.x,c.z-a.z).length()
 route_gain=lerpf(route_gain,smoothstep(.0,1.07,speed),1.-exp(-8.*dt))
 turn_gain=lerpf(turn_gain,clampf(angle_difference(a.y,c.y)/1.15,-1.,1.),1.-exp(-6.*dt))
 data_pose=true
 if sample_u<1.:return
 if stops.has(step+2):
  node=stops[step+2]
  if planned!=destination:
   landings.resize(step+3)
   landings.append(c)
   widths.resize(step+4)
   widths[step+3]=.092
   step_times.resize(step+2)
   step_times[step+1]=step_time(step+1)
 var remain=elapsed-duration
 if step+3<landings.size():
  step+=1
  elapsed=0.
  begin_step()
  sample_u=0.
  lifted=posmod(step+support,2)
  if remain>0.:advance(stage,remain)
  return
 # Preserve last sampled contact pose throughout the fade to idle.
 duration=0.
 elapsed=0.
 stage.spin=wrapf(stage.spin,-PI,PI)
 stage.angle=stage.spin
 settling=node==destination and planned==destination
 if not settling:support=1-lifted

func reset_pose():
 active=false
 settling=false
 data_pose=false
 route_gain=0.
 turn_gain=0.
 weight=0.
 duration=0.
 sample_u=0.
