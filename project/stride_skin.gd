extends RefCounted

# One shoe must not follow the other foot. The sparse map is generated
# offline from welded rest-mesh components, not from the sign of an
# individual vertex at the narrow inner edge. Keep UVs, geometry,
# the original weights and the correct same-leg influences.
const CORRECTIONS=preload("res://data/stride_skin_corrections.json")
static func bind_remaps(skin:Skin) -> Array:
 var binds={}
 for i in skin.get_bind_count():binds[str(skin.get_bind_name(i))]=i
 var remaps=[{},{}]
 for key in ["Foot","Shin","Thigh","Knee"]:
  var l=binds.get(key+".L",-1)
  var r=binds.get(key+".R",-1)
  if l>=0 and r>=0:
   remaps[0][r]=l
   remaps[1][l]=r
 return remaps

static func repair(arrays:Array,remaps:Array) -> int:
 var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var stride=joints.size()/vertices.size()
 var replacements=0
 var map=CORRECTIONS.data
 for i in vertices.size():
  var p=vertices[i]
  var key="%d,%d,%d"%[roundi(p.x*100000.),roundi(p.y*100000.),roundi(p.z*100000.)]
  var side=map.get(key,"")
  if side.is_empty():continue
  var reassign=remaps[0 if side=="L" else 1]
  for k in stride:
   var j=i*stride+k
   if weights[j]>0. and reassign.has(joints[j]):
    joints[j]=reassign[joints[j]]
    replacements+=1
 arrays[Mesh.ARRAY_BONES]=joints
 return replacements
