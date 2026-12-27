import bpy,math
from mathutils import Vector
sc=bpy.context.scene
d=bpy.context.evaluated_depsgraph_get()
h=432;w=336;scale=1.255
for x in [231,235,240,245,250,255,260,265,270]:
 y=175+(x-229)*36/42
 for dy in [-1,-.5,0,.5,1.]:
  co=Vector((2.3,(x-w/2)*scale/h,1.145+(h/2-y-dy)*scale/h));hit,pt,n,i,o,mat=sc.ray_cast(d,co,Vector((-1,0,0)))
  if hit and o and o.name!='Studio backdrop':print('HIT',x,round(y+dy,1),o.name,i,tuple(round(s,3) for s in pt))
