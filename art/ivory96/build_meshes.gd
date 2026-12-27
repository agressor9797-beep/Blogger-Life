extends SceneTree
# Original One fit95 ArrayMesh skin binding contract, exact authored vertex weights
# and barycentric garment morph transfer from the original neutral skin.
const ROOT="res://data/ivory96/"
const STRIDE=29
const KEYS=["weight","muscle","waist","hip","shoulder","chest","arms","legs","chestCompact","chestLift","chestSpacing","seatCurve","seatLift"]
var author_folder=OS.get_environment("IVORY96_ART")
var body_file=OS.get_environment("IVORY96_BODY")
func block(f:FileAccess):
 return f.get_buffer(f.get_32())
func tex(path:String)->Texture2D:
 # Retain exact baked source map bytes in the project; use a shared imported texture
 # if available, otherwise a native texture with mipmaps (portable offline execution).
 var rr=ResourceLoader.load(path,"Texture2D") if ResourceLoader.exists(path,"Texture2D") else null
 if rr is Texture2D:return rr
 var im=Image.load_from_file(ProjectSettings.globalize_path(path))
 assert(im!=null and not im.is_empty())
 im.generate_mipmaps()
 var t=ImageTexture.create_from_image(im)
 return t
func material(item:String)->Material:
 var mat=ShaderMaterial.new()
 mat.resource_name=item+" • Айвори PBR"
 mat.shader=load(ROOT+"ivory96.gdshader")
 var fabric="Cotton" if item=="IvoryTop" else "Knit"
 mat.set_shader_parameter("grain_normal",tex(ROOT+"WC3_"+fabric+"_NormalGL.png"))
 mat.set_shader_parameter("grain_rough",tex(ROOT+"WC3_"+fabric+"_Roughness.png"))
 return mat
func _initialize():
 if author_folder.is_empty() or body_file.is_empty():push_error("IVORY96_ART/IVORY96_BODY required");quit(2);return
 var morph=load("res://morphs.gd").new()
 var f=FileAccess.open(body_file,FileAccess.READ)
 if not f:push_error("Missing exact body.bin");quit(2);return
 var skin_points=block(f).to_vector3_array()
 block(f);block(f);block(f)
 var names=f.get_buffer(f.get_length()-f.get_position()).get_string_from_utf8().split("\n",false)
 # Validate existing runtime body bind names, not Skeleton3D node order.
 var model=load("res://data/one95.scn").instantiate()
 var body=model.find_child("body",true,false)
 assert(body.skin.get_bind_count()==names.size())
 for b in names.size():assert(body.skin.get_bind_name(b)==names[b])
 var fields:Array=[]
 for p in skin_points:fields.append(morph.body_offsets(p))
 for item in ["IvoryTop","IvoryShort"]:
  var data=FileAccess.get_file_as_bytes(author_folder.path_join(item+".bin"))
  assert(data.size()>8)
  var n=data.decode_u32(0)
  var ni=data.decode_u32(4)
  assert(n>0 and ni>0 and ni%3==0 and data.size()==8+n*STRIDE*4+ni*4)
  var a=data.slice(8,8+4*STRIDE*n).to_float32_array()
  var v=PackedVector3Array()
  var norm=PackedVector3Array()
  var tang=PackedFloat32Array()
  var uv=PackedVector2Array()
  var flags=PackedVector2Array()
  var bones=PackedInt32Array()
  var weights=PackedFloat32Array()
  var nums=KEYS.size()
  var positions:Array[PackedVector3Array]=[]
  for k in nums:
   var arr:=PackedVector3Array();arr.resize(n);positions.append(arr)
  for i in n:
   var b=i*STRIDE
   var p=Vector3(a[b],a[b+1],a[b+2]);v.append(p)
   norm.append(Vector3(a[b+3],a[b+4],a[b+5]).normalized())
   for j in 4:tang.append(a[b+6+j])
   uv.append(Vector2(a[b+10],a[b+11]))
   flags.append(Vector2(a[b+12],a[b+13]))
   var total:=0.0
   for j in 4:
    var idx=int(a[b+14+j]);assert(idx>=0 and idx<names.size())
    bones.append(idx)
    var w=a[b+18+j];assert(w>=0.)
    weights.append(w);total+=w
   assert(absf(total-1.)<.00005)
   var direct=morph.body_offsets(p)
   # Keep closest-weighted field for tight knit and preserve shape of loose garment:
   # distant cotton vertices blend smoothly towards the same continuous bind-space field.
   var free=smoothstep(.011,.072,a[b+28])*.55 if item=="IvoryTop" else 0.
   for j in nums:
    var move:=Vector3.ZERO
    for t in 3:move+=fields[int(a[b+22+t])][j]*a[b+25+t]
    positions[j][i]=p+move.lerp(direct[j],free)
  var arrs=[]
  arrs.resize(Mesh.ARRAY_MAX)
  arrs[Mesh.ARRAY_VERTEX]=v
  arrs[Mesh.ARRAY_NORMAL]=norm
  arrs[Mesh.ARRAY_TANGENT]=tang
  arrs[Mesh.ARRAY_TEX_UV]=uv
  arrs[Mesh.ARRAY_TEX_UV2]=flags
  arrs[Mesh.ARRAY_BONES]=bones
  arrs[Mesh.ARRAY_WEIGHTS]=weights
  arrs[Mesh.ARRAY_INDEX]=data.slice(8+4*STRIDE*n).to_int32_array()
  var all_keys:Array=KEYS.duplicate()
  # Additional garment-only deltas fitted to real action palette/body-size samples.
  # These are not added to One, and their runtime values are independently gated.
  var manifests=["Top-fit-correctives.json","Top-actions.json"] if item=="IvoryTop" else ["Short-actions.json"]
  for manifest_name in manifests:
   var manifest=author_folder.path_join(manifest_name)
   if not FileAccess.file_exists(manifest):continue
   var rows=JSON.parse_string(FileAccess.get_file_as_string(manifest))
   if rows is Dictionary:rows=rows.get("rows",[])
   assert(rows is Array)
   for row in rows:
    var key_name=str(row.name)
    if all_keys.has(key_name):continue
    var filename=str(row.get("file",row.get("filename","")))
    assert(not filename.is_empty())
    var source=filename if filename.is_absolute_path() else author_folder.path_join(filename)
    var deltas=FileAccess.get_file_as_bytes(source).to_vector3_array()
    assert(deltas.size()==n,source+" shape vertex count mismatch")
    var vals=v.duplicate()
    for i in n:
     assert(deltas[i].is_finite() and deltas[i].length()<=.10)
     vals[i]+=deltas[i]
    all_keys.append(key_name)
    positions.append(vals)
  var mesh=ArrayMesh.new()
  mesh.resource_name=item
  mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  var targets:Array[Array]=[]
  for j in all_keys.size():
   mesh.add_blend_shape(all_keys[j])
   var tar=[];tar.resize(Mesh.ARRAY_MAX)
   tar[Mesh.ARRAY_VERTEX]=positions[j]
   tar[Mesh.ARRAY_NORMAL]=norm
   tar[Mesh.ARRAY_TANGENT]=tang
   targets.append(tar)
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrs,targets)
  mesh.surface_set_material(0,material(item))
  if OS.get_environment("IVORY96_VERIFY_ONLY")!="1":
   var err=ResourceSaver.save(mesh,ROOT+item+".res",ResourceSaver.FLAG_COMPRESS)
   assert(err==OK)
  var out=FileAccess.open(author_folder.path_join(item+"-targets.bin"),FileAccess.WRITE)
  out.store_32(n);out.store_32(nums)
  for j in nums:out.store_buffer(positions[j].to_byte_array())
  var full_out=FileAccess.open(author_folder.path_join(item+"-all-targets.bin"),FileAccess.WRITE)
  full_out.store_32(n);full_out.store_32(all_keys.size())
  for pos in positions:full_out.store_buffer(pos.to_byte_array())
  full_out.close()
  out.close()
  var packed=mesh.get("_surfaces")[0]
  if packed.has("blend_shapes"):
   var raw:PackedByteArray=packed["blend_shapes"]
   print("PACKED_MORPH_BYTES ",item," ",raw.size()," shape_count=",all_keys.size());assert(raw.size()==packed.vertex_data.size()*all_keys.size())
  var names_out=FileAccess.open(author_folder.path_join(item+"-shape-names.json"),FileAccess.WRITE);names_out.store_string(JSON.stringify(all_keys));names_out.close()
  print("IVORY96 ",item," v=",n," t=",ni/3," shapes=",mesh.get_blend_shape_count()," s=",mesh.get_surface_count()," size=",mesh.get_aabb().size)
 model.free()
 quit()
