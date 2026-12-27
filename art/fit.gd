extends SceneTree
# Body array order is frozen by the One 94 pack checksum.
var folder=OS.get_environment("D")+"/"
func block(f):
 return f.get_buffer(f.get_32())
func _initialize():
 var morph=load("res://morphs.gd").new()
 var f=FileAccess.open(folder+"body.bin",FileAccess.READ)
 var points=block(f).to_vector3_array()
 block(f)
 var ids=block(f).to_int32_array()
 var ws=block(f).to_float32_array()
 var fields=[]
 for p in points:fields.append(morph.body_offsets(p))
 for item in ["AsterTop","AsterShort"]:
  var keys=["weight","muscle","waist","shoulder","chest","chestCompact","chestLift","chestSpacing","arms"] if item=="AsterTop" else ["weight","muscle","waist","hip","legs","seatCurve","seatLift"]
  var raw=FileAccess.get_file_as_bytes(folder+item+".bin")
  var n=raw.decode_u32(0)
  var a=raw.slice(8,8+60*n).to_float32_array()
  var mesh=ArrayMesh.new()
  mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  var v=PackedVector3Array()
  var norm=PackedVector3Array()
  var uv=PackedVector2Array()
  var flags=PackedVector2Array()
  var bones=PackedInt32Array()
  var weights=PackedFloat32Array()
  var target:Array[Array]=[]
  var channels=[]
  var positions=[]
  for key in keys:
   mesh.add_blend_shape(key)
   channels.append(morph.body_keys.find(key))
   positions.append(PackedVector3Array())
  for i in n:
   var b=i*15
   var p=Vector3(a[b],a[b+1],a[b+2])
   v.append(p)
   norm.append(Vector3(a[b+3],a[b+4],a[b+5]))
   uv.append(Vector2(a[b+6],a[b+7]))
   flags.append(Vector2(a[b+8],p.y))
   var group={}
   for t in 3:
    var j=int(a[b+9+t])
    for s in 4:
     var bone=ids[j*4+s]
     var val=ws[j*4+s]*a[b+12+t]
     if val>0.00001:group[bone]=group.get(bone,0.)+val
   var order=group.keys()
   order.sort_custom(func(i,j):return group[i]>group[j])
   var total=0.
   for t in mini(4,order.size()):total+=group[order[t]]
   assert(total>0.9)
   for t in 4:
    bones.append(order[t] if t<order.size() else 0)
    weights.append(group[order[t]]/total if t<order.size() else 0.)
   for j in channels.size():
    var offset=Vector3.ZERO
    for t in 3:offset+=fields[int(a[b+9+t])][channels[j]]*a[b+12+t]
    positions[j].append(p+offset)
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[0]=v;arrays[1]=norm
  arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_TEX_UV2]=flags
  arrays[Mesh.ARRAY_BONES]=bones;arrays[Mesh.ARRAY_WEIGHTS]=weights
  arrays[Mesh.ARRAY_INDEX]=raw.slice(8+n*60).to_int32_array()
  for verts in positions:
   var one=[]
   one.resize(Mesh.ARRAY_MAX)
   one[0]=verts;one[1]=norm
   target.append(one)
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,target)
  var status=ResourceSaver.save(mesh,folder+"src/"+item+".res",ResourceSaver.FLAG_COMPRESS)
  print("FIT ",item," ",n," ",mesh.get_blend_shape_count()," ",status)
 quit()
