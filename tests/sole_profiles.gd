extends SceneTree
const S=preload("res://sole_profiles.gd")
func _initialize():call_deferred("run")
func run():
 var t=Time.get_ticks_usec()
 var low=INF;var total=0.
 for shoe in range(5):
  for side in 2:
   assert(S.depth(shoe,side)>.110 and S.depth(shoe,side)<.123)
   var zero=S.required_y(shoe,side,Basis.IDENTITY,Vector2(-2.5,.31),1.,null)
   var mat=S.required_y(shoe,side,Basis.IDENTITY,Vector2(-.431,.662),1.,null)
   assert(absf(zero-S.depth(shoe,side)-.00030-(.00125 if shoe==4 else 0.))<.00002)
   assert(mat-zero>.021 and mat-zero<.030)
   for i in 30:
    var p=Vector2(-.5+i*.055,-.04+i*.006)
    var r=Basis(Vector3.RIGHT,lerpf(-.6,.9,i/29.))*Basis(Vector3.BACK,.04)
    var yi=S.required_y(shoe,side,r,p,1.,null)
    low=minf(low,yi);total+=yi
 assert(low>0. and is_finite(total))
 print("PASS all shoe profiles, raised rug, terrain transforms; 320 queries usec=",Time.get_ticks_usec()-t)
 quit()
