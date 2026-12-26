extends SceneTree
# Run with official 4.5.1, --headless --path project -s ABS_PATH_TO_THIS_FILE.
# All original ordered hulls remain the verification oracle, including ties.
const S=preload("res://sole_profiles.gd")
class Flat:
 extends RefCounted
 func free_flat_surface():return true
var flat=Flat.new()
var checks:=0
var terrain_checks:=0
var uniform_checks:=0
var candidate_min:=10000
var candidate_max:=0
var total_candidates:=0
var total_full:=0
var errors:=0
func inspect(k:int,side:int,dir:Vector3,ys:float,xz:Vector2):
 var original:PackedVector3Array=S.flat_points[k][side]
 var shortlist:=S.flat_candidates(k,side,dir)
 var rot:=Basis(Vector3(0,dir.x,0),Vector3(0,dir.y,0),Vector3(0,dir.z,0))
 var y:=Vector3(rot.x.y,rot.y.y,rot.z.y)*ys
 var full_h:float=-1.
 var winner:=Vector3.ZERO
 var best_y:float=INF
 for p:Vector3 in original:
  full_h=maxf(full_h,-y.dot(p))
  if (rot*p).y<best_y:
   best_y=(rot*p).y;winner=p
 var candidate_winner:=Vector3.ZERO;var val:float=INF
 for p:Vector3 in shortlist:
  if (rot*p).y<val:
   val=(rot*p).y;candidate_winner=p
 var shoe:int=[0,1,3,4][k]
 var oracle:=full_h+.00030+(.00125 if shoe==4 else 0.)
 var got:=S.required_y(shoe,side,rot,xz,ys,flat)
 if got!=oracle or candidate_winner!=winner:
  errors+=1
  if errors<5:push_error("sole mismatch k=%d s=%d dir=%s result=%s ref=%s"%[k,side,dir,got,oracle])
 candidate_min=mini(candidate_min,shortlist.size())
 candidate_max=maxi(candidate_max,shortlist.size())
 total_candidates+=shortlist.size();total_full+=original.size();checks+=1
func _initialize():
 if S.support_cells.size()!=3072:push_error("expected verified acceleration table");quit(2);return
 var rng:=RandomNumberGenerator.new();rng.seed=234190
 for k in 4:
  for side in 2:
   # All 3,072 bins, directional ties, exact grid edges and epsilon offsets.
   for axis in 3:
    for sign_value in [-1.,1.]:
     for iy in 17:
      for ix in 17:
       for offset in [0.,1.0e-7,-1.0e-7]:
        var d:=Vector3.ZERO;d[axis]=sign_value
        d[(axis+1)%3]=-1.+ix*.125+offset
        d[(axis+2)%3]=-1.+iy*.125-offset
        inspect(k,side,d,1.08,Vector2.ZERO)
   for i in 4096:
    var d:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.)).normalized()
    inspect(k,side,d,rng.randf_range(.8,1.22),Vector2(rng.randf_range(-3,3),rng.randf_range(-3,3)))
 # Non-planar legacy routes still require *all terrain points*: the direction
 # bin is not a terrain height bound. Also exercise the uniform-field shortcut.
 for index in S.w*S.h:
  var is_flat:bool=S.uniform[index]!=0
  if (is_flat and uniform_checks>=512) or (not is_flat and terrain_checks>=512):continue
  var xz:=Vector2(S.ox+(index%S.w)/S.inv_spacing,S.oz+(index/S.w)/S.inv_spacing)
  var rot:=Basis.from_euler(Vector3(rng.randf_range(-.65,.65),rng.randf_range(-3.,3.),rng.randf_range(-.5,.5)))
  var shoe:=index%5;var side:=index%2;var ys:=rng.randf_range(.8,1.22)
  var expected:=-1.
  if is_flat:
   uniform_checks+=1
   var y:=Vector3(rot.x.y,rot.y.y,rot.z.y)*ys
   for point:Vector3 in S.flat_points[S.kind(shoe)][side]:expected=maxf(expected,-y.dot(point))
   expected+=S.field[index]*.00025
  else:
   terrain_checks+=1
   for point:Vector3 in S.terrain_points[S.kind(shoe)][side]:
    var d:=rot*point
    expected=maxf(expected,S.surface_at(xz.x+d.x,xz.y+d.z)-d.y*ys)
  expected=expected+.00030+(.00125 if shoe==4 else 0.)
  if S.required_y(shoe,side,rot,xz,ys,null)!=expected:errors+=1
  if uniform_checks>=512 and terrain_checks>=512:break
 if terrain_checks<512 or uniform_checks<512:errors+=1
 print("SOLE_EXACT uniform=",uniform_checks," terrain=",terrain_checks," checked=",checks," errors=",errors," avg_candidates=",float(total_candidates)/checks," avg_full=",float(total_full)/checks," min=",candidate_min," max=",candidate_max)
 quit(0 if errors==0 else 1)
