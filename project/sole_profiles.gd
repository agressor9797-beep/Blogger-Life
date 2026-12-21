extends RefCounted
# Geometry in One's rig rest coordinates, relative to each ankle, with no pivot
# scale included. Packed once; no mesh readback / raycast in the frame loop.
const PROFILES=preload("res://data/sole_profiles.json")
const ATLAS=preload("res://data/walk_surface.json")
static var flat_points=[]
static var terrain_points=[]
static var hull_data=[]
static var field:PackedByteArray
static var uniform:PackedByteArray
static var w:int
static var h:int
static var ox:float
static var oz:float
static var inv_spacing:float
static func _static_init():
 for prof in PROFILES.data:
  var row0=[];var row1=[]
  for side in prof:
   var f=PackedVector3Array();var t=PackedVector3Array()
   for p in side.flat:f.append(Vector3(p[0],p[1],p[2]))
   for p in side.terrain:t.append(Vector3(p[0],p[1],p[2]))
   row0.append(f);row1.append(t)
  flat_points.append(row0);terrain_points.append(row1)
 hull_data=PROFILES.data
 var a=ATLAS.data
 w=int(a.w);h=int(a.h);ox=a.x;oz=a.z;inv_spacing=1./float(a.dx)
 field=Marshalls.base64_to_raw(a.height).decompress(w*h,FileAccess.COMPRESSION_DEFLATE)
 uniform=Marshalls.base64_to_raw(a.flat).decompress(w*h,FileAccess.COMPRESSION_DEFLATE)
 assert(field.size()==w*h and uniform.size()==w*h)
static func kind(shoe:int)->int:return [0,1,1,2,3][clampi(shoe,0,4)]
static func pivots(shoe:int,s:int)->Vector2:
 var p=hull_data[kind(shoe)][s]
 return Vector2(p.heel,p.toe)
static func depth(shoe:int,s:int)->float:return hull_data[kind(shoe)][s].depth
static func rest_pivot_y(shoe:int)->float:
 var a=hull_data[kind(shoe)]
 return maxf(a[0].pivot_y,a[1].pivot_y)+.00012
static func surface_at(x:float,z:float)->float:
 var fx=clampf((x-ox)*inv_spacing,0.,w-1.001);var fz=clampf((z-oz)*inv_spacing,0.,h-1.001)
 var ix=int(fx);var iz=int(fz);var i=iz*w+ix
 return lerpf(lerpf(field[i],field[i+1],fx-ix),lerpf(field[i+w],field[i+w+1],fx-ix),fz-iz)*.00025
static func required_y(shoe:int,s:int,rot:Basis,xz:Vector2,scale_y:float,_walk)->float:
 var k=kind(shoe)
 var i=clampi(roundi((xz.y-oz)*inv_spacing),0,h-1)*w+clampi(roundi((xz.x-ox)*inv_spacing),0,w-1)
 var y=Vector3(rot.x.y,rot.y.y,rot.z.y)*scale_y
 var res=-1.
 if _walk!=null and _walk.has_method("free_flat_surface"):
  for p in flat_points[k][s]:res=maxf(res,-y.dot(p))
  return res+.00030+(.00125 if shoe==4 else 0.)
 if uniform[i]:
  for p in flat_points[k][s]:res=maxf(res,-y.dot(p))
  res+=field[i]*.00025
 else:
  for p in terrain_points[k][s]:
   var d=rot*p
   res=maxf(res,surface_at(xz.x+d.x,xz.y+d.z)-d.y*scale_y)
 # Tiny skin/bind rounding tolerance. Stride has a small shin influence on
 # ankle edge, measured separately. Higher values waste the grounded contact.
 return res+.00030+(.00125 if shoe==4 else 0.)
