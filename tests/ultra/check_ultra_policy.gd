extends SceneTree
const G=preload("res://graphics49.gd")
const A=preload("res://adaptive_scale521.gd")
var failures:=0
func check(ok:bool,what:String):
 if not ok:
  failures+=1
  push_error(what)
func _initialize():
 var g=G.new()
 var u=g._preset_values(3)
 check(u.fps==30 and not u.adaptive_30 and u.scale==1.0,"Explicit Ultra profile is fixed native 100% with a 30-FPS target")
 check(u.shadows==3 and u.textures==2 and u.lighting==2 and u.aa==2 and u.detail==3,"Ultra art controls were changed")
 check(1.1 in G.SCALES and 60 in G.OPTIONS.fps,"Fixed quality override missing")
 var a=A.new()
 var t:=0
 a.reset(.85,t,true)
 check(is_equal_approx(a.scale_value(),.85),"Wrong entry scale")
 for i in 1200:t+=50000;a.sample(t)
 check(is_equal_approx(a.scale_value(),.5),"Cannot shed sustained load")
 for i in 10000:t+=33333;a.sample(t)
 check(is_equal_approx(a.scale_value(),1.0),"Cannot recover to native resolution")
 for i in 400:t+=110000 if i==200 else 33333;a.sample(t)
 check(is_equal_approx(a.scale_value(),1.0),"Single transient caused quality regression")
 a.reset(.85,t,false)
 check(is_equal_approx(a.scale_value(),.65),"Changed legacy adaptive range")
 g.free()
 print("ULTRA_POLICY failures=",failures)
 quit(1 if failures>0 else 0)
