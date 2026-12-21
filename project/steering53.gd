extends RefCounted
## Physical intent and presentation solve separate problems. No animation
## state, authored pivot rate, frame-rate-dependent lerp, or collision camera
## enters these functions. Units: metres, seconds, radians.
const TOP_WALK_MPS := 1.30
const LAUNCH := 7.8
const BRAKE := 13.0
const SIDE_RELEASE_S := .026
const TURN_RATE := 13.0
const TURN_DAMP := 19.0

static func step_heading(current:float, goal:float, dt:float)->float:
 var error=angle_difference(current,goal)
 var shift=clampf(error*(1.-exp(-TURN_DAMP*dt)),-TURN_RATE*dt,TURN_RATE*dt)
 if absf(error-shift)<.0025:shift=error
 return wrapf(current+shift,-PI,PI)

static func target_speed(amount:float)->float:
 # Exact zero at rest; a fine thumb adjustment can cover only a few cm.
 # Continuous knot at 23%, retains the accepted ordinary/fast WALK range.
 var n=clampf(amount,0.,1.)
 var knot=lerpf(.28,TOP_WALK_MPS,.23)
 return knot*n/.23 if n<.23 else lerpf(.28,TOP_WALK_MPS,n)

static func step_velocity(current:Vector3, intent:Vector3, dt:float)->Vector3:
 var n=intent.length()
 if n<=.0001:return current.move_toward(Vector3.ZERO,BRAKE*dt)
 var axis=intent/n
 var along=current.dot(axis)
 # Reject the component opposite the thumb on the very next physics tick.
 # Perpendicular velocity fades over ~2 ticks so rounded corrections are
 # smooth, without the wide sweep of steering the capsule with the skeleton.
 var side=current-axis*along
 var carry=axis*maxf(0.,along)+side*exp(-dt/SIDE_RELEASE_S)
 var top=target_speed(n)
 return carry.move_toward(axis*top,(BRAKE if along>top else LAUNCH)*dt)
