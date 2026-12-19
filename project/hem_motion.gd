extends RefCounted

# Torsion (rad), lateral displacement (m), flare (m).
var offset:=Vector3.ZERO
var speed:=Vector3.ZERO
var last_spin:=0.
var active:=false

func step(dt:float, spin:float, sway:float, worn:bool) -> Vector3:
 if not worn or not active or dt>.18:
  offset=Vector3.ZERO
  speed=Vector3.ZERO
  last_spin=spin
  active=worn
  return offset
 if dt<=0.:return offset
 var omega=clampf(angle_difference(last_spin,spin)/dt,-5.,5.)
 last_spin=spin
 var target=Vector3(-.021*omega,.006*sway,.00048*omega*omega)
 # Semi-implicit damped spring, bounded steps for low phone frame rates.
 var count=ceili(dt*120.)
 var h=dt/count
 for i in count:
  speed+=((target-offset)*99.-speed*12.)*h
  offset+=speed*h
 offset=offset.clamp(Vector3(-.13,-.008,0.),Vector3(.13,.008,.016))
 return offset
