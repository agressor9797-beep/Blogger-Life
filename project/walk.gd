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
var ground_clearance=.115
var pelvis=0.
var support=1
var base_y=0.
var settling=false
var weight=0.
var sway=0.
var swing=0.
var feet=[Vector3.ZERO,Vector3.ZERO]
var twist=[0.,0.]

func floor_at(p):
 var rug=minf(.78-absf(p.y-.662),1.21-absf(p.x+.431))
 return .028*smoothstep(-.055,.055,rug)+.024*smoothstep(1.36,1.52,p.x)*smoothstep(-.05,.08,p.y)

func reset():
 node=0
 destination=0
 active=false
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
  var n=ceili(delta.length()/(.49*stage.morphs.leg_scale))
  node=next
  var outgoing=POINTS[route()]-POINTS[node] if node!=planned else Vector2.ZERO
  var target=atan2(outgoing.x,outgoing.y) if node!=planned else FACING[node]
  var lead=clampf(angle_difference(heading,target)*.48,-.42,.42)
  for j in range(1,n+1):
   var point=pos+delta*float(j)/n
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
 var seconds=lerpf(.28,.446,smoothstep(.0,.88,span))
 if index==0 or index+3==landings.size():seconds+=.048
 if index%2==1:seconds*=.982
 for end in [a,b]:
  seconds=maxf(seconds,Vector2(end.x-mid.x,end.z-mid.z).length()/1.16)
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

# Swing starts over the ball of the foot and ends over the heel. Pitch in
# radians, clearance in model metres. The supporting foot remains stationary.
func roll_foot(t,power,i,offset):
 var push=smoothstep(.0,.294,t)*(1.-smoothstep(.294,.665,t))
 var heel=smoothstep(.55,.786,t)*(1.-smoothstep(.786,1.,t))
 var angle=power*(.62*push-.182*heel)
 pitch[i]=angle
 var pivot=Vector3(0,-ground_clearance,.148 if angle>0. else -.091)
 var roll=pivot-pivot.rotated(Vector3.RIGHT,angle)
 var air=smoothstep(.105,.375,t)*(1.-smoothstep(.375,.893,t))
 offset+=roll.rotated(Vector3.UP,twist[i])
 offset.y+=lerpf(.018*sin(PI*t)**2,.043*air+.012*sin(PI*t)**2,power)
 return offset

func advance(stage,dt):
 if not active:return
 if settling:
  weight=move_toward(weight,0.,dt*3.6)
  var damping=exp(-dt*14.)
  swing*=damping
  follow*=damping
  pelvis*=damping
  load_depth*=damping
  shoulder*=damping
  if weight==0.:reset_pose()
  return
 weight=move_toward(weight,1.,dt*4.6)
 if duration==0.:
  if weight<1. or stage.living.phone>.01 or stage.living.tidy>.01:return
  plan(stage)
 elapsed+=dt
 var u=minf(1.,elapsed/duration)
 var a=landings[step]
 var b=landings[step+1]
 var c=landings[step+2]
 var d=landings[mini(step+3,landings.size()-1)]
 var root=trajectory(a,b,c,u)
 var pos=Vector2(root.x,root.z)
 var heading=root.y
 var level=floor_at(pos)
 stage.pivot.position=Vector3(pos.x,base_y+level,pos.y)
 stage.angle=heading
 stage.spin=heading
 var lifted=posmod(step+support,2)
 var side=1. if lifted==0 else -1.
 var travel=clampf((u-.066)/.868,0.,1.)
 var arc=sin(PI*travel)
 var speed=Vector2(c.x-a.x,c.z-a.z).length()
 var intensity=smoothstep(.0,.86,speed)
 var phase=sin(PI*u)
 # Weight transfer leads the passing ankle. Lower the pelvis on loading.
 sway=-side*phase*(1.+.18*cos(PI*u))*lerpf(.30,.51,intensity)
 load_depth=(.014+.012*cos(TAU*(u-.083)))*stride
 var arm_phase=-side*cos(PI*u)*stride
 shoulder=lerpf(shoulder,arm_phase,1.-exp(-20.*dt))
 look=lerpf(look,clampf((c.y-heading)*.49+(d.y-c.y)*.16,-.46,.46),1.-exp(-12.*dt))
 stride=lerpf(stride,intensity,1.-exp(-10.*dt))
 var progress=smoothstep(.081,.971,travel)
 var moving_pose=a.lerp(c,progress)
 for i in 2:
  var moving=i==lifted
  var pose=moving_pose if moving else b
  var target=Vector2(pose.x,pose.z)
  var ankle=Vector3(.092 if i==0 else -.092,0.,0.)
  var delta=Vector3(target.x-pos.x,(floor_at(target)-level)/stage.pivot.scale.y,target.y-pos.y)
  var offset=delta.rotated(Vector3.UP,-heading)+ankle.rotated(Vector3.UP,pose.y-heading)-ankle
  var width=lerpf(widths[step],widths[step+2],progress) if moving else widths[step+1]
  offset+=Vector3(signf(ankle.x)*(width-.092),0.,0.).rotated(Vector3.UP,pose.y-heading)
  twist[i]=pose.y-heading
  pitch[i]=0.
  if moving:
   offset=roll_foot(travel,intensity,i,offset)
   offset.x+=side*.009*arc*arc
  feet[i]=offset
 var separation=feet[0].z-feet[1].z
 # Proximal to distal lag, with a slower wrist than upper arm.
 var drive=.33*separation+.108*shoulder
 swing=lerpf(swing,drive,1.-exp(-18.*dt))
 follow=lerpf(follow,swing,1.-exp(-10.*dt))
 pelvis=lerpf(pelvis,-.168*separation,1.-exp(-25.*dt))
 if u<1.:return
 # Accept a new destination at the next clear waypoint.
 if stops.has(step+2):
  node=stops[step+2]
  if planned!=destination:
   landings.resize(step+3)
   landings.append(c)
   # Waypoints always land at neutral width so redirection cannot shift the planted foot.
   widths[step+3]=.092
   step_times.resize(step+2)
   step_times[step+1]=step_time(step+1)
 step+=1
 elapsed-=duration
 if step+2<landings.size():
  begin_step()
  var remainder=elapsed
  elapsed=0.
  if remainder>0.:advance(stage,remainder)
  return
 support=1-lifted
 duration=0.
 elapsed=0.
 stage.spin=wrapf(stage.spin,-PI,PI)
 stage.angle=stage.spin
 settling=node==destination and planned==destination

func reset_pose():
 active=false
 settling=false
 load_depth=0.
 shoulder=0.
 follow=0.
 feet.fill(Vector3.ZERO)
 twist.fill(0.)
 pitch.fill(0.)
 swing=0.
 sway=0.
 look=0.
 pelvis=0.
 stride=0.
