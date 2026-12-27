extends SceneTree
# Reopen final .res files exactly as gameplay loads them; validate skin, topology,
# all morph buffers, PBR parameter textures and save arrays for numerical QA.
const ROOT="res://data/ivory96/"
func _initialize():
 var o=load("res://data/one95.scn").instantiate()
 var body=o.find_child("body",true,false)
 var rig=o.find_child("Skeleton3D",true,false)
 var scratch=OS.get_environment("IVORY96_ART")
 for item in ["IvoryTop","IvoryShort"]:
  var mesh=load(ROOT+item+".res") as ArrayMesh
  assert(mesh and mesh.get_surface_count()==1)
  var mat=mesh.surface_get_material(0) as ShaderMaterial
  assert(mat and mat.shader and mat.shader.code.contains("grain_normal"))
  for nm in ["grain_normal","grain_rough"]:
   var tex=mat.get_shader_parameter(nm) as Texture2D
   assert(tex and tex.get_width()==512 and tex.get_height()==512)
   print(item," ",nm," path=",tex.resource_path," ",tex.get_width(),"×",tex.get_height())
  var arr=mesh.surface_get_arrays(0)
  var packed:Dictionary=mesh.get("_surfaces")[0]
  var stride=packed.vertex_data.size()
  var target_count=mesh.get_blend_shape_count()
  assert(target_count>=13 and packed.blend_shapes.size()==stride*target_count)
  # Godot Dummy renderer headless does not disclose blend buffers through
  # surface_get_blend_shape_arrays; packed native data is authoritative.
  var n=arr[Mesh.ARRAY_VERTEX].size()
  var count=arr[Mesh.ARRAY_INDEX].size()
  assert(n>0 and count>0 and target_count>=13)
  assert(arr[Mesh.ARRAY_TANGENT].size()==n*4 and arr[Mesh.ARRAY_NORMAL].size()==n)
  assert(arr[Mesh.ARRAY_BONES].size()==n*4 and arr[Mesh.ARRAY_WEIGHTS].size()==4*n)
  var zone={}
  for i in n:
   var p:Vector3=arr[0][i];var no:Vector3=arr[Mesh.ARRAY_NORMAL][i]
   assert(p.is_finite() and no.is_finite() and absf(no.length()-1.)<.003)
   var z=int(round(arr[Mesh.ARRAY_TEX_UV2][i].x))
   zone[z]=zone.get(z,0)+1
   var tv=0.
   for j in 4:
    var sk=arr[Mesh.ARRAY_BONES][i*4+j]
    assert(sk<body.skin.get_bind_count() and rig.find_bone(body.skin.get_bind_name(sk))>=0)
    tv+=arr[Mesh.ARRAY_WEIGHTS][i*4+j]
   assert(abs(tv-1.)<.0002)
  var deltas={}
  for j in target_count:
   var key=mesh.get_blend_shape_name(j)
   var ta=packed.blend_shapes.slice(j*stride,j*stride+n*12).to_vector3_array()
   var maxd:=0.
   assert(ta.size()==n)
   for i in n:
    var pp:Vector3=ta[i];assert(pp.is_finite())
    maxd=maxf(maxd,pp.distance_to(arr[0][i]))
   deltas[key]=round(maxd*100000.)/100.
  var mi=MeshInstance3D.new();mi.mesh=mesh
  body.get_parent().add_child(mi);mi.transform=body.transform;mi.skin=body.skin;mi.skeleton=body.skeleton
  assert(mi.get_blend_shape_count()==target_count and mi.skin==body.skin and mi.skeleton==body.skeleton)
  print(item," verts=",n," tris=",count/3," zones=",zone," morph_max_mm=",deltas)
  if not scratch.is_empty():
   var f=FileAccess.open(scratch.path_join(item+"-verified.bin"),FileAccess.WRITE)
   f.store_32(n);f.store_32(count)
   f.store_buffer(arr[0].to_byte_array())
   f.store_buffer(arr[Mesh.ARRAY_INDEX].to_byte_array())
   f.store_buffer(arr[Mesh.ARRAY_BONES].to_byte_array())
   f.store_buffer(arr[Mesh.ARRAY_WEIGHTS].to_byte_array())
   for j in target_count:
    f.store_buffer(packed.blend_shapes.slice(j*stride,j*stride+n*12))
   f.close()
 o.free()
 print("IVORY96_ARRAY_VERIFY_PASS")
 quit()
