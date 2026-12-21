extends "res://walk.gd"
# Keep the captured swing and sole solver aligned to the physical pawn.
# One phase, one swing identity, one set of anchors per rendered pose.
var first_step=true
var last_heading=0.0
var places=[Vector3.ZERO,Vector3.ZERO]
var landing=Vector3.ZERO
var angular_velocity=0.0
var next_step=false
var planted_recovery=false
var idle_origin=Vector3.ZERO
var stop_blend=0.0
var swing_width=.106
var land_widths=[.106,.106]
var express_turn=0.0

func floor_at(_p):
 return 0.0
func free_flat_surface()->bool:
 return true
func advance(_stage,_dt):
 pass # CharacterBody is the sole motion source.

func safe_stride_speed(pos:Vector3,velocity:Vector3)->float:
 if not data_pose or next_step or settling or velocity.length_squared()<.001:return 1.
 var anchor:Vector3=places[1-lifted]
 var offset=Vector3(pos.x-anchor.x,0.,pos.z-anchor.z)
 var projected=offset.dot(velocity.normalized())
 # A held stick must not outrun the trailing stance leg before the
 # next foot is available, especially after reversing out of a collision.
 return 1.-.86*smoothstep(.295,.414,projected)

func sync_pose(pos:Vector3, heading:float, speed:Vector3, dt:float):
 var here=Vector3(pos.x,heading,pos.z)
 var turn=angle_difference(last_heading,heading)/maxf(dt,.001)
 last_heading=heading
 angular_velocity=lerpf(angular_velocity,turn,1.-exp(-10.*dt))
 var travel=speed.length()
 var moving=travel>.037 or absf(turn)>.17
 if not data_pose:
  if not moving:return
  first_step=true
  idle_origin=here
  places=[here,here]
  land_widths=[.092,.092]
  landing=here
  lifted=0 if turn>.32 and travel<.22 else 1
  plan_serial+=1
  active=true;data_pose=true;settling=false;planted_recovery=false;next_step=false
  duration=.43;elapsed=0.;sample_u=0.
 if settling:
  if not moving:
   # Both soles are already placed. Blend the upper-body pose back to idle
   # without a meaningless second walking cycle on the spot.
   weight=move_toward(weight,0.,dt*4.8)
   stop_blend=1.
   if weight<=0.:reset_pose()
   return
  settling=false;planted_recovery=false;next_step=true
 if next_step:
  # Previous tick showed the outgoing foot's *own* exact plant. Only now
  # roll into the next half capture and hand support to the other foot.
  lifted=1-lifted
  first_step=false
  planted_recovery=not moving
  next_step=false
  elapsed=0.
  var pace=clampf(travel/1.07,0.,1.)
  duration=.30 if planted_recovery else lerpf(.55,.465,pace)
  var origin:Vector3=places[lifted]
  landing=Vector3(here.x,origin.y+angle_difference(origin.y,here.y),here.z)
 route_gain=lerpf(route_gain,smoothstep(.03,1.08,travel),1.-exp(-8.*dt))
 turn_gain=lerpf(turn_gain,clampf(turn*.32,-1.,1.),1.-exp(-7.*dt))
 express_turn=lerpf(express_turn,clampf(turn*.65,-1.,1.),1.-exp(-10.*dt))
 stop_blend=lerpf(stop_blend,float(not moving),1.-exp(-dt*12.))
 weight=move_toward(weight,1.,dt*3.55)
 elapsed+=dt
 sample_u=minf(1.,elapsed/duration)
 # The support foot is a world anchor. Only the swinging foot can
 # revise a future landing. Room-scale pace keeps the planted shoe
 # near the body on turns and gives the collision exit room to brake.
 var horizon=duration*(1.43-sample_u) if moving else 0.
 var ahead=(speed*horizon).limit_length(.38)
 var head=heading+angular_velocity*horizon*.30
 var plant:Vector3=places[1-lifted]
 var old:Vector3=places[lifted]
 var sign_side=1. if lifted==0 else -1.
 var predicted=Vector3(pos.x+ahead.x,head,pos.z+ahead.z)
 var right=Vector3(cos(head),0.,-sin(head))
 var prior_right=Vector3(cos(plant.y),0.,-sin(plant.y))
 var turn_radius=absf(express_turn)*(1.-route_gain*.45)
 var width=lerpf(.106,.122,maxf(turn_radius,stop_blend*.18))
 if planted_recovery:
  # Bring the back foot through to the resting stance without rocking
  # to the next start position and without producing another power step.
  predicted=here
  width=.092
 var true_support=Vector3(plant.x,0.,plant.z)-sign_side*land_widths[1-lifted]*prior_right
 var true_goal=Vector3(predicted.x,0.,predicted.z)+sign_side*width*right
 var overlap=.125-sign_side*right.dot(true_goal-true_support)
 if overlap>0.:
  predicted.x+=right.x*sign_side*minf(overlap,.17)
  predicted.z+=right.z*sign_side*minf(overlap,.17)
 if sample_u<.76:
  var rate=1. if sample_u<.08 else (1.-exp(-dt*19.))*(1.-smoothstep(.51,.76,sample_u))
  landing=Vector3(lerpf(landing.x,predicted.x,rate),landing.y+angle_difference(landing.y,predicted.y)*rate,lerpf(landing.z,predicted.z,rate))
  swing_width=lerpf(swing_width,width,rate)
 # Vector3 mixes headings (not angles) in the retarget solver so the
 # target must be lifted into the same local angular branch as its origin.
 var target=landing
 var future=Vector3(predicted.x,target.y+angle_difference(target.y,predicted.y),predicted.z)
 if first_step:
  step=0
  landings.assign([old,plant,target,future])
  widths=[land_widths[lifted],land_widths[1-lifted],swing_width,swing_width]
 else:
  step=1
  landings.assign([plant,old,plant,target,future])
  widths=[land_widths[1-lifted],land_widths[lifted],land_widths[1-lifted],swing_width,swing_width]
 if sample_u<1.:return
 places[lifted]=target
 land_widths[lifted]=swing_width
 var support_error=Vector2(plant.x-pos.x,plant.z-pos.z).length()
 if not moving and (planted_recovery or support_error<.078):
  settling=true
  return
 next_step=true

