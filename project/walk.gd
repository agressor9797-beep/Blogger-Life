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
var count=0
var next=0
var from:Vector2
var to:Vector2
var yaw=0.
var turn=0.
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
 feet.fill(Vector3.ZERO)
 twist.fill(0.)

func request(index):
 destination=index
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

func plan(stage):
 from=POINTS[node]
 next=node if node==destination else route()
 to=POINTS[next]
 yaw=stage.spin
 var heading=FACING[node] if node==destination else atan2(to.x-from.x,to.y-from.y)
 turn=angle_difference(yaw,heading)
 if absf(turn)>.008:
  next=node
  to=from
  count=ceili(absf(turn)/.61)
  duration=(count+1)*.195
 elif node!=destination:
  turn=0.
  var distance=from.distance_to(to)
  count=ceili(distance/.415)
  duration=(count+1)*clampf(distance/count/.99,.31,.42)
 else:
  settling=true
  duration=0.
 elapsed=0.

func advance(stage,dt):
 if not active:return
 if settling:
  weight=move_toward(weight,0.,dt*3.6)
  if weight==0.:reset_pose()
  return
 weight=move_toward(weight,1.,dt*3.6)
 if duration==0.:
  if weight<1. or stage.living.phone>.01 or stage.living.tidy>.01:return
  plan(stage)
  if settling:return
 elapsed=minf(duration,elapsed+dt)
 var phase=elapsed/duration*(count+1)
 var step=mini(floori(phase),count)
 var u=clampf(phase-step,0.,1.)
 # The pelvis travels half a stride on the first and last step.
 var center=step-.5+u
 if step==0:center=.5*u*u
 if step==count:center=count-.5*(1.-u)*(1.-u)
 var frac=center/count
 var pos=from.lerp(to,frac)
 var heading=yaw+turn*frac
 var level=floor_at(pos)
 stage.pivot.position=Vector3(pos.x,base_y+level,pos.y)
 stage.angle=heading
 stage.spin=heading
 var lifted=posmod(step+support,2)
 # Both soles share load briefly at the change of support.
 var travel=clampf((u-.10)/.80,0.,1.)
 var arc=sin(PI*travel)
 sway=(1. if lifted==1 else -1.)*arc*.63
 swing=0.
 for i in 2:
  var moving=i==lifted
  var start=float(maxi(0,step-1) if moving else step)/count
  var end=float(mini(count,step+1) if moving else step)/count
  var t=lerpf(start,end,smoothstep(0.,1.,travel))
  var target=from.lerp(to,t)
  var foot_yaw=yaw+turn*t
  var side=1. if i==0 else -1.
  var ankle=Vector3(.092*side,0.,0.)
  var delta=Vector3(target.x-pos.x,(floor_at(target)-level)/stage.pivot.scale.y,target.y-pos.y)
  var offset=delta.rotated(Vector3.UP,-heading)+ankle.rotated(Vector3.UP,foot_yaw-heading)-ankle
  if moving:offset.y+=arc*arc*(.048 if turn==0. else .034)
  feet[i]=offset
  twist[i]=foot_yaw-heading
  swing+=side*offset.z*.73
 if elapsed>=duration:
  node=next
  support=1-lifted
  duration=0.
  elapsed=0.
  if absf(stage.spin)>PI:
   stage.spin=wrapf(stage.spin,-PI,PI)
   stage.angle=stage.spin

func reset_pose():
 active=false
 settling=false
 feet.fill(Vector3.ZERO)
 twist.fill(0.)
 swing=0.
 sway=0.
