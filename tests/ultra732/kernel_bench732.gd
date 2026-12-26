extends SceneTree
# Same source executes on baseline and optimized source. Warm up before timing.
const S=preload("res://sole_profiles.gd")
class Flat:
 extends RefCounted
 func free_flat_surface():return true
var flat=Flat.new()
var rots:Array[Basis]=[]
var checks:=0.
func batch()->void:
 for i in 20000:
  checks+=S.required_y(i%5,(i/5)%2,rots[i%rots.size()],Vector2(.1,.2),1.04,flat)
func _initialize():
 for i in 360:
  rots.append(Basis.from_euler(Vector3(.45*sin(i*.057),.31*sin(i*.043),.17*sin(i*.133))))
 batch()
 var times:=PackedInt32Array()
 for i in 5:
  var begin:=Time.get_ticks_usec()
  batch();times.append(Time.get_ticks_usec()-begin)
 times.sort()
 print("SOLE_KERNEL exact_checksum=",checks," query_median_us=",float(times[2])/20000.," batches_total_microseconds=",times)
 quit(0)
