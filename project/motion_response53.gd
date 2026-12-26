extends "res://locomotion48.gd"
## Presentation adapter for the #48 capture bank. The accepted clips, rest
## pose, joint retargeting and post-pose foot contact solver stay untouched.
## The motor never reads this adapter to decide whether it may move.
func begin(key:String,clip:String,blend:float,seek=-1.):
 if key=="stop" and clip=="walk_stop":
  # ~42% begins the recorded double-support settle. Do not start a whole
  # airborne step after a touch release or on contact with a closed wall.
  seek=maxf(.42,seek)
  blend=minf(blend,.145)
 super.begin(key,clip,blend,seek)

func sync_physical(pos:Vector3,heading:float,speed:Vector3,dt:float):
 # A strong command can outrun the start performer's preparatory transfer.
 # Join a speed-appropriate captured cycle at the closest existing foot/leg
 # phase, rather than dragging the launch pose across the apartment.
 var actual=speed.length()
 if state_key=="start" and time_in_state>=.10 and intent_strength>.03 and tracks.has(active_clip):
  var captured=native_velocity(active_time+.05).length()
  if actual>captured+.26:
   var pace="fast" if actual>1.10 else ("slow" if actual<.61 else "walk")
   begin(pace,choose_walk(pace),.15)
 super.sync_physical(pos,heading,speed,dt)
