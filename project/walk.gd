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
 landings.append(Vector3(pos.x,end,pos.y))
 landings.append(landings.back())
 node=start
 begin_step()

func begin_step():
 var a=landings[step]
 var b=landings[step+2]
 var span=Vector2(b.x-a.x,b.z-a.z).length()
 duration=lerpf(.265,.442,smoothstep(.0,.87,span))
 if step==0 or step+3==landings.size():duration+=.052
 if step%2==1:duration*=.974
 var mid=landings[step+1]
 for end in [a,b]:
  duration=maxf(duration,Vector2(end.x-mid.x,end.z-mid.z).length()/1.17)

func advance(stage,dt):
 if not active:return
 if settling:
  weight=move_toward(weight,0.,dt*3.6)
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
 # Quadratic centre trajectory, with continuous velocity at foot exchanges.
 var root=(a+b)*.5+(b-a)*u+(a-2.*b+c)*(.5*u*u)
 var pos=Vector2(root.x,root.z)
 var heading=root.y
 var level=floor_at(pos)
 stage.pivot.position=Vector3(pos.x,base_y+level,pos.y)
 stage.angle=heading
 stage.spin=heading
 var lifted=posmod(step+support,2)
 var side=1. if lifted==0 else -1.
 var travel=clampf((u-.08)/.84,0.,1.)
 var arc=sin(PI*travel)
 var speed=Vector2(c.x-a.x,c.z-a.z).length()
 var intensity=smoothstep(.0,.86,speed)
 var phase=sin(PI*u)
 sway=-side*phase*lerpf(.34,.56,intensity)
 look=lerpf(look,clampf((c.y-heading)*.49+(d.y-c.y)*.16,-.46,.46),1.-exp(-12.*dt))
 stride=lerpf(stride,intensity,1.-exp(-10.*dt))
 var moving_pose=a.lerp(c,smoothstep(0.,1.,travel))
 for i in 2:
  var moving=i==lifted
  var pose=moving_pose if moving else b
  var target=Vector2(pose.x,pose.z)
  var ankle=Vector3(.092 if i==0 else -.092,0.,0.)
  var delta=Vector3(target.x-pos.x,(floor_at(target)-level)/stage.pivot.scale.y,target.y-pos.y)
  var offset=delta.rotated(Vector3.UP,-heading)+ankle.rotated(Vector3.UP,pose.y-heading)-ankle
  pitch[i]=0.
  if moving:
   # Lift the heel first, then bring the toes up before landing.
   var lift=arc*arc
   offset.y+=lift*(.029+intensity*(.029+.012*cos(PI*travel)))
   offset.x+=side*.012*lift
   pitch[i]=lift*intensity*(.39*cos(PI*travel)+.078)
  feet[i]=offset
  twist[i]=pose.y-heading
 var separation=feet[0].z-feet[1].z
 swing=lerpf(swing,.58*separation,1.-exp(-14.*dt))
 pelvis=-.155*separation
 if u<1.:return
 # Accept a new destination at the next clear waypoint.
 if stops.has(step+2):
  node=stops[step+2]
  if planned!=destination:
   landings.resize(step+3)
   landings.append(c)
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
 feet.fill(Vector3.ZERO)
 twist.fill(0.)
 pitch.fill(0.)
 swing=0.
 sway=0.
 look=0.
 pelvis=0.
 stride=0.
