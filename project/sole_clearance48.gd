extends RefCounted
# Broad-phase oriented sole boxes, using the original shoe-profile hull.
# Restricts contact correction only; never schedules a step or creates gait.
var hull=[]
var sc=0.
func setup(profiles,index:int):
 if hull.size()==2:return
 for points in profiles.terrain_points[index]:
  var lo=Vector2(INF,INF);var hi=Vector2(-INF,-INF)
  for p:Vector3 in points:
   lo.x=minf(lo.x,p.x);lo.y=minf(lo.y,p.z)
   hi.x=maxf(hi.x,p.x);hi.y=maxf(hi.y,p.z)
  hull.append([(lo+hi)*.5,(hi-lo)*.5])
func box(s:int,pose:Transform3D,rest:Basis):
 var rot=pose.basis.orthonormalized()*rest.inverse()
 var x=Vector2(rot.x.x,rot.x.z).normalized()
 var z=Vector2(-x.y,x.x)
 var c:Vector2=hull[s][0]
 return [Vector2(pose.origin.x,pose.origin.z)+x*c.x+z*c.y,x,z,hull[s][1]]
func separation(a:Array,b:Array)->Vector2:
 var axis=Vector2.RIGHT
 var depth=INF
 var delta:Vector2=a[0]-b[0]
 for n:Vector2 in [a[1],a[2],b[1],b[2]]:
  var x=float(a[3].x)*absf(n.dot(a[1]))+float(a[3].y)*absf(n.dot(a[2]))
  var z=float(b[3].x)*absf(n.dot(b[1]))+float(b[3].y)*absf(n.dot(b[2]))
  var d=x+z-absf(n.dot(delta))
  if d<-.012:return Vector2.ZERO
  if d<depth:
   depth=d
   var sign_side=signf(n.dot(delta))
   if absf(n.dot(delta))<.007:sign_side=1. if n.x>=0. else -1.
   axis=n*sign_side
 return axis*maxf(0.,depth+.009)
