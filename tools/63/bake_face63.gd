extends SceneTree
# Godot 4.5.1 --headless --path project -s ../tools/63/bake_face63.gd
# Bake mesh-gradient frames in the engine's exact imported vertex order. No
# cross-seam weld, no recomputation of One's neutral normals. No Android CPU work.
const NEG = ["nose_min63","lips_min63"]
const SRC_SHA="ec44e3e2f3e963ba635e69229dc1f58564cf93d4906274f5e9aac987a1f038b7"
func _initialize():call_deferred("bake")

func basis_frame(n:Vector3,t:Vector3)->Basis:
 n=n.normalized()
 t=(t-n*n.dot(t)).normalized()
 return Basis(t,n.cross(t),n)

func ring_frames(pts:PackedVector3Array,uv:PackedVector2Array,ix:PackedInt32Array)->Array:
 var norms:=PackedVector3Array()
 var tangs:=PackedVector3Array()
 norms.resize(pts.size());tangs.resize(pts.size())
 for k in range(0,ix.size(),3):
  var a:=ix[k];var b:=ix[k+1];var c:=ix[k+2]
  var e:=pts[b]-pts[a];var f:=pts[c]-pts[a]
  var an:=e.cross(f)
  var u:=uv[b]-uv[a];var v:=uv[c]-uv[a];var det:=u.cross(v)
  var tn:=Vector3.ZERO
  if absf(det)>1e-12:
   tn=((e*v.y-f*u.y)/det).normalized()*an.length()
  norms[a]+=an;norms[b]+=an;norms[c]+=an
  tangs[a]+=tn;tangs[b]+=tn;tangs[c]+=tn
 return [norms,tangs]

func fitted_frames(arr,base,points)->Array:
 var end=ring_frames(points,arr[Mesh.ARRAY_TEX_UV],arr[Mesh.ARRAY_INDEX])
 var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL].duplicate()
 var tans:PackedFloat32Array=arr[Mesh.ARRAY_TANGENT].duplicate()
 for i in points.size():
  var n0:Vector3=base[0][i];var n1:Vector3=end[0][i]
  if n0.length_squared()<1e-22 or n1.length_squared()<1e-22:continue
  var b0=basis_frame(n0,base[1][i]);var b1=basis_frame(n1,end[1][i])
  var rot:Basis
  if b0.determinant()>.9 and b1.determinant()>.9:
   rot=b1*b0.transposed()
  else:
   rot=Basis(Quaternion(n0.normalized(),n1.normalized()))
  normals[i]=(rot*normals[i]).normalized()
  if tans.size()>=4*i+4:
   var t=rot*Vector3(tans[4*i],tans[4*i+1],tans[4*i+2])
   t=(t-normals[i]*t.dot(normals[i])).normalized()
   tans[4*i]=t.x;tans[4*i+1]=t.y;tans[4*i+2]=t.z
 return [normals,tans]

func add_surface(mesh:ArrayMesh,arr:Array,m,e,is_portrait:bool,keys:Array):
 var ps:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var sets:Array=[]
 for name in keys:sets.append(ps.duplicate())
 var lookup:=PackedVector2Array()
 var ni=keys.find("nose");var li=keys.find("lips")
 for i in ps.size():
  var p=ps[i]*1000.
  var offsets=e.offsets(p,arr[Mesh.ARRAY_TEX_UV2][i].x*10.,not is_portrait)
  offsets.append_array(m.face_offsets(p))
  offsets.push_back(-offsets[ni]);offsets.push_back(-offsets[li])
  for j in keys.size():sets[j][i]+=offsets[j]*.001
  if is_portrait:lookup.append(Vector2(p.x,p.y-1500.))
 if is_portrait:arr[Mesh.ARRAY_TEX_UV2]=lookup
 var base=ring_frames(ps,arr[Mesh.ARRAY_TEX_UV],arr[Mesh.ARRAY_INDEX])
 var targets:Array[Array]=[]
 for j in keys.size():
  var t=[];t.resize(Mesh.ARRAY_MAX)
  var gradient=fitted_frames(arr,base,sets[j])
  t[Mesh.ARRAY_VERTEX]=sets[j];t[Mesh.ARRAY_NORMAL]=gradient[0];t[Mesh.ARRAY_TANGENT]=gradient[1]
  targets.append(t)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,targets)
 print("surface: ",ps.size()," vertices, ",keys.size()," endpoints")

func bake():
 if FileAccess.get_sha256("res://data/one.glb")!=SRC_SHA:
  printerr("Source body changed; review endpoints before baking.");quit(1);return
 var m=preload("res://morphs.gd").new();var e=preload("res://expression.gd").new()
 m.setup({})
 var keys=e.NAMES+m.face_keys+NEG
 var scene=load("res://data/one.glb").instantiate()
 var check=0
 for part in ["body","mouth"]:
  var node:MeshInstance3D=scene.find_child(part,true,false)
  var mesh=ArrayMesh.new();mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  for key in keys:mesh.add_blend_shape(key)
  for i in ([1] if part=="body" else range(node.mesh.get_surface_count())):
   add_surface(mesh,node.mesh.surface_get_arrays(i),m,e,part=="body",keys)
  mesh.set_meta("source_glb_sha256",SRC_SHA)
  var path="res://data/studio/face63_"+part+".res"
  check|=ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
  print(path," ",FileAccess.get_sha256(path))
 scene.free();quit(check)
