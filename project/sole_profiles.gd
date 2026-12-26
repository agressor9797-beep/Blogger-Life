extends RefCounted
# Geometry in One's rig rest coordinates, relative to each ankle, with no pivot
# scale included. Packed once; no mesh readback / raycast in the frame loop.
const PROFILES=preload("res://data/sole_profiles.json")
const ATLAS=preload("res://data/walk_surface.json")
const SUPPORT=preload("res://data/sole_support732.json")
const SHOE_KINDS=[0,1,1,2,3,4]
static var support_cells:Array[PackedVector3Array]=[]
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
 build_support_cells()
 hull_data=PROFILES.data.duplicate(true)
 var a=ATLAS.data
 w=int(a.w);h=int(a.h);ox=a.x;oz=a.z;inv_spacing=1./float(a.dx)
 field=Marshalls.base64_to_raw(a.height).decompress(w*h,FileAccess.COMPRESSION_DEFLATE)
 uniform=Marshalls.base64_to_raw(a.flat).decompress(w*h,FileAccess.COMPRESSION_DEFLATE)
 assert(field.size()==w*h and uniform.size()==w*h)
# Keep each original sole vertex in source order. The offline table removes a
# vertex only if it cannot be the lowest point for ANY direction in that bin.
# A changed shoe mesh safely uses the entire original list until rebaked.
static func build_support_cells()->void:
 var digest:=HashingContext.new()
 digest.start(HashingContext.HASH_SHA256)
 for pair in flat_points:
  for points:PackedVector3Array in pair:digest.update(points.to_byte_array())
 var tab:Dictionary=SUPPORT.data
 if digest.finish().hex_encode()!=tab.hulls_sha256 or int(tab.n)!=8:return
 var count:int=int(tab.cells)
 var refs:int=int(tab.references)
 if count!=flat_points.size()*2*6*64:return
 var bytes:=Marshalls.base64_to_raw(tab.offsets).decompress((count+1)*4,FileAccess.COMPRESSION_DEFLATE)
 var ids:=Marshalls.base64_to_raw(tab.indices).decompress(refs*2,FileAccess.COMPRESSION_DEFLATE)
 if bytes.size()!=(count+1)*4 or ids.size()!=refs*2:return
 var offsets:=bytes.to_int32_array()
 if offsets[0]!=0 or offsets[count]!=refs:return
 var cells:Array[PackedVector3Array]=[];cells.resize(count)
 for i in count:
  var begin:int=offsets[i];var end:int=offsets[i+1]
  if begin<0 or end<=begin or end>refs:return
  var points:PackedVector3Array=flat_points[i/768][(i/384)%2]
  var cell:=PackedVector3Array();cell.resize(end-begin)
  for j in range(begin,end):
   var id:=ids.decode_u16(j*2)
   if id>=points.size():return
   cell[j-begin]=points[id]
  cells[i]=cell
 support_cells=cells

# Construct the independent support table only if the player first tries these shoes.
# Existing shoes retain exactly their original precomputed cells, startup time and pivot.
static var _kitty_attempted:=false
static func _load_kitty_profile()->void:
 if _kitty_attempted:return
 _kitty_attempted=true
 var kitty_file="res://data/kitty/sole_profile.json"
 if ResourceLoader.exists(kitty_file):
  var prof=load(kitty_file).data
  var row0=[];var row1=[]
  for side in prof:
   var f=PackedVector3Array();var t=PackedVector3Array()
   for p in side.flat:f.append(Vector3(p[0],p[1],p[2]))
   for p in side.terrain:t.append(Vector3(p[0],p[1],p[2]))
   row0.append(f);row1.append(t)
  flat_points.append(row0);terrain_points.append(row1);hull_data.append(prof)
  build_kitty_support()
# Fifth calibrated hull pair, 768 cells; previous 3072 remain unchanged.
static func build_kitty_support()->void:
 if support_cells.size()!=3072:return
 var path="res://data/kitty/sole_support_kitty.json"
 if not ResourceLoader.exists(path):return
 var tab:Dictionary=load(path).data
 var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256)
 for points:PackedVector3Array in flat_points[4]:digest.update(points.to_byte_array())
 if digest.finish().hex_encode()!=tab.hulls_sha256 or int(tab.n)!=8 or int(tab.cells)!=768:return
 var refs:int=int(tab.references)
 var bytes:=Marshalls.base64_to_raw(tab.offsets).decompress(769*4,FileAccess.COMPRESSION_DEFLATE)
 var ids:=Marshalls.base64_to_raw(tab.indices).decompress(refs*2,FileAccess.COMPRESSION_DEFLATE)
 if bytes.size()!=769*4 or ids.size()!=refs*2:return
 var offsets:=bytes.to_int32_array()
 if offsets[0]!=0 or offsets[768]!=refs:return
 var cells:Array[PackedVector3Array]=[];cells.resize(768)
 for i in 768:
  var begin:int=offsets[i];var end:int=offsets[i+1]
  if begin<0 or end<=begin or end>refs:return
  var points:PackedVector3Array=flat_points[4][i/384]
  var cell:=PackedVector3Array();cell.resize(end-begin)
  for j in range(begin,end):
   var id:=ids.decode_u16(j*2)
   if id>=points.size():return
   cell[j-begin]=points[id]
  cells[i]=cell
 support_cells.append_array(cells)

static func flat_candidates(k:int,s:int,d:Vector3)->PackedVector3Array:
 if support_cells.is_empty() or not d.is_finite() or (k*2+s)*384>=support_cells.size():return flat_points[k][s]
 var axis:=d.abs().max_axis_index()
 var denom:=absf(d[axis])
 if denom<1.e-12:return flat_points[k][s]
 var u:=clampi(int((d[(axis+1)%3]/denom+1.)*4.),0,7)
 var v:=clampi(int((d[(axis+2)%3]/denom+1.)*4.),0,7)
 var face:=2*axis+int(d[axis]<0.)
 return support_cells[(k*2+s)*384+face*64+v*8+u]

static func kind(shoe:int)->int:
 if shoe==5:
  if flat_points.size()==4:_load_kitty_profile()
  return 4 if flat_points.size()>4 else 0
 return SHOE_KINDS[clampi(shoe,0,4)]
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
 var y=Vector3(rot.x.y,rot.y.y,rot.z.y)*scale_y
 var res=-1.
 if _walk!=null and _walk.has_method("free_flat_surface"):
  for p:Vector3 in flat_candidates(k,s,y):res=maxf(res,-y.dot(p))
  return res+.00030+(.00125 if shoe==4 else 0.)
 var i=clampi(roundi((xz.y-oz)*inv_spacing),0,h-1)*w+clampi(roundi((xz.x-ox)*inv_spacing),0,w-1)
 if uniform[i]:
  for p:Vector3 in flat_candidates(k,s,y):res=maxf(res,-y.dot(p))
  res+=field[i]*.00025
 else:
  for p in terrain_points[k][s]:
   var d=rot*p
   res=maxf(res,surface_at(xz.x+d.x,xz.y+d.z)-d.y*scale_y)
 # Tiny skin/bind rounding tolerance. Stride has a small shin influence on
 # ankle edge, measured separately. Higher values waste the grounded contact.
 return res+.00030+(.00125 if shoe==4 else 0.)
