extends RefCounted
# The cut uses complete triangles. The Blender generator uses the same
# threshold and copies the resulting boundary, including the UV seam.
const CUT=.121
var bare:MeshInstance3D
var covered:MeshInstance3D
var material=ShaderMaterial.new()

func attach(body,arrays,mat):
 var part=MeshInstance3D.new()
 body.get_parent().add_child(part)
 part.transform=body.transform
 part.skin=body.skin
 part.skeleton=body.skeleton
 part.mesh=ArrayMesh.new()
 part.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 part.material_override=mat
 return part

func install(body,surface,mat):
 var points=surface[Mesh.ARRAY_VERTEX]
 var indices=surface[Mesh.ARRAY_INDEX]
 var upper=PackedInt32Array()
 var lower=PackedInt32Array()
 var remap={}
 var shoe=surface.duplicate()
 for slot in shoe.size():
  if shoe[slot]!=null:shoe[slot]=surface[slot].slice(0,0)
 for n in range(0,indices.size(),3):
  if minf(points[indices[n]].y,minf(points[indices[n+1]].y,points[indices[n+2]].y))>=CUT:
   for j in 3:upper.append(indices[n+j])
   continue
  for j in 3:
   var i=indices[n+j]
   if not remap.has(i):
    remap[i]=remap.size()
    for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
     shoe[slot].append(surface[slot][i])
    shoe[Mesh.ARRAY_TEX_UV2].append(Vector2(abs(points[i].x),points[i].y))
    for slot in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
     for k in 4:shoe[slot].append(surface[slot][4*i+k])
   lower.append(remap[i])
 surface[Mesh.ARRAY_INDEX]=upper
 shoe[Mesh.ARRAY_INDEX]=lower
 covered=attach(body,shoe,mat)
 var bind={}
 for i in body.skin.get_bind_count():bind[str(body.skin.get_bind_name(i))]=i
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 var vertices=PackedVector3Array()
 var normals=PackedVector3Array()
 var uv=PackedVector2Array()
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 var faces=PackedInt32Array()
 for section in preload("res://data/feet.json").data:
  var foot=bind["Foot.L" if section[0]>0 else "Foot.R"]
  var start=vertices.size()
  for v in section[2]:
   var p=Vector3(v[0],v[1],v[2])*.001
   var normal=Vector3(v[3],v[4],v[5])
   if p.y>=CUT:
    var nearest=-1
    var distance=.00000001
    for i in remap:
     var d=points[i].distance_squared_to(p)
     if d<distance:
      nearest=i
      distance=d
    assert(nearest>=0,"Unmatched One ankle")
    p=points[nearest]
    normal=surface[Mesh.ARRAY_NORMAL][nearest]
    for k in 4:
     bones.append(surface[Mesh.ARRAY_BONES][4*nearest+k])
     weights.append(surface[Mesh.ARRAY_WEIGHTS][4*nearest+k])
   else:
    bones.append_array(PackedInt32Array([foot,0,0,0]))
    weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
   vertices.append(p)
   normals.append(normal)
   uv.append(Vector2(section[1],p.y))
  for index in section[3]:faces.append(start+int(index))
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_BONES]=bones
 arrays[Mesh.ARRAY_WEIGHTS]=weights
 arrays[Mesh.ARRAY_INDEX]=faces
 material.shader=preload("res://feet.gdshader")
 bare=attach(body,arrays,material)

func select(barefoot,tint):
 bare.visible=barefoot
 covered.visible=not barefoot
 material.set_shader_parameter("tint",tint)
