extends SceneTree
const NewPolicy = preload("res://adaptive_scale521.gd")
var OldPolicy = load(get_script().resource_path.get_base_dir()+"/legacy.gd")
var failures := 0
func ensure(ok:bool, message:String) -> void:
 if not ok:
  failures += 1
  push_error(message)
func measure(policy:RefCounted, interval:int, is_ultra:bool, desired:float) -> int:
 var now := 0
 policy.reset(.85, now, is_ultra)
 for i in range(1500):
  now += interval
  policy.sample(now)
  if policy.scale_value()<=desired+.001:
   return now
 return -1
func _initialize():
 var old65 := measure(OldPolicy.new(),66667,true,.65)
 var new65 := measure(NewPolicy.new(),66667,true,.65)
 var old50 := measure(OldPolicy.new(),66667,true,.50)
 var new50 := measure(NewPolicy.new(),66667,true,.50)
 print("SYNTHETIC_15FPS to65_ms old=",old65/1000.," new=",new65/1000.," to50_ms old=",old50/1000.," new=",new50/1000.)
 ensure(new65>0 and new65<old65 and new50>0 and new50<old50,"Ultra must respond more quickly to sustained severe load")
 for rate in [22,25]:
  var dt:=roundi(1000000.0/rate)
  var old:=measure(OldPolicy.new(),dt,true,.5)
  var new:=measure(NewPolicy.new(),dt,true,.5)
  ensure(new==old,"Moderate load policy changed (%d FPS)"%rate)
 var old_legacy:=measure(OldPolicy.new(),66667,false,.5)
 var new_legacy:=measure(NewPolicy.new(),66667,false,.5)
 ensure(new_legacy==old_legacy,"Legacy mode changed")
 var p:=NewPolicy.new()
 var now:=0
 p.reset(.85,now,true)
 for i in range(240):
  now+=120000 if i==200 else 33333
  p.sample(now)
 ensure(p.scale_value()>=.85,"Isolated hitch degraded resolution")
 p.reset(.5,now,true)
 for i in range(10000):
  now+=33333
  p.sample(now)
 ensure(is_equal_approx(p.scale_value(),1.0),"Healthy recovery to native scale broken")
 p.reset(.85,0,true)
 now=0
 for i in 200:
  now+=90000 if i%7==0 else 33333
  p.sample(now)
 print("recurring hitches scale=",p.scale_value())
 ensure(p.scale_value()<.85,"no reaction to recurring hitches")
 print("ULTRA732_GOVERNOR failures=",failures)
 quit(1 if failures else 0)
