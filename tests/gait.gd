extends SceneTree
# Check continuous turning and timing independently of the renderer.
var spin=-.08
var angle=spin
var pivot=Node3D.new()
var living={"phone":0.,"tidy":0.}
var morphs={"leg_scale":1.}
func _initialize():
 var times=[]
 for fps in [24,30,60,90]:
  spin=-.08
  var walk=preload("res://walk.gd").new()
  var start=walk.POINTS[0]
  pivot.position=Vector3(start.x,.028,start.y)
  walk.request(3)
  var peak_pitch=0.
  var corner_speed=0.
  var elapsed=0.
  var dt=1./fps
  while walk.active and elapsed<10:
   var before=pivot.position
   walk.advance(self,dt)
   var speed=pivot.position.distance_to(before)/dt
   assert(speed<1.35)
   if Vector2(before.x,before.z).distance_to(walk.POINTS[5])<.15:
    corner_speed=maxf(corner_speed,speed)
   peak_pitch=maxf(peak_pitch,absf(walk.pitch[0]))
   elapsed+=dt
  assert(not walk.active and walk.node==3)
  assert(peak_pitch>.1 and corner_speed>.5)
  times.append(elapsed)
  print(fps," fps, ",elapsed," s, corner ",corner_speed)
 assert(times.max()-times.min()<.13)
 pivot.free()
 print("PASS gait")
 quit()
