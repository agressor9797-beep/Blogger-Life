extends RefCounted
# The cut uses complete triangles. The Blender generator uses the same
# threshold and copies the resulting boundary, including the UV seam.
const CUT=.121
var bare:MeshInstance3D
var covered:MeshInstance3D
var material=ShaderMaterial.new()

# Soft dorsiflexion in uncovered toes, never in the contact solver or the shoe
# mesh. Foot and toe-nail share one continuous deformation. The medial joint is
# slightly farther forward than the little toe's metatarsal joint.
var toe_weights:=Vector2.ZERO
static func toe_endpoint(p:Vector3)->Vector3:
 var hinge:float=.093-.22*(absf(p.x)-.07)
 var z:float=p.z-hinge
 if z<=0.:return p
 var a:float=-.095*smoothstep(0.,.031,z)
 var y:float=p.y-.014
 return Vector3(p.x,.014+y*cos(a)-z*sin(a),hinge+y*sin(a)+z*cos(a))

func toe_shapes(arrays:Array)->Array[Array]:
 var src:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var original:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var result:Array[Array]=[]
 for side in [1.,-1.]:
  var p=src.duplicate();var n=original.duplicate()
  for i in src.size():
   var v=src[i]
   if v.x*side<=0. or v.z<.076:continue
   p[i]=toe_endpoint(v)
   if p[i]==v:continue
   const D=.00005
   var jac=Basis((toe_endpoint(v+Vector3.RIGHT*D)-toe_endpoint(v-Vector3.RIGHT*D))/(2.*D),
     (toe_endpoint(v+Vector3.UP*D)-toe_endpoint(v-Vector3.UP*D))/(2.*D),
     (toe_endpoint(v+Vector3.BACK*D)-toe_endpoint(v-Vector3.BACK*D))/(2.*D))
   n[i]=(jac.inverse().transposed()*n[i]).normalized()
  var t=[];t.resize(Mesh.ARRAY_MAX)
  t[Mesh.ARRAY_VERTEX]=p;t[Mesh.ARRAY_NORMAL]=n
  result.append(t)
 return result

func attach(body,arrays,mat,roll:=false):
 var part=MeshInstance3D.new()
 body.get_parent().add_child(part)
 part.transform=body.transform
 part.skin=body.skin
 part.skeleton=body.skeleton
 part.mesh=ArrayMesh.new()
 if roll:
  part.mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  part.mesh.add_blend_shape("ToeFlex.L");part.mesh.add_blend_shape("ToeFlex.R")
  part.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,toe_shapes(arrays))
 else:part.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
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
 bare=attach(body,arrays,material,true)

func select(barefoot,tint):
 bare.visible=barefoot
 covered.visible=not barefoot
 material.set_shader_parameter("tint",tint)


# Called after final posed sole positions are available. Height alone cannot
# authorize a contact pose: trust only the current modern room plan, not a
# saved marker from the last stride, chair, editor or IK-disabled diagnostics.
func drive_toes(stage):
 if not bare.visible and toe_weights==Vector2.ZERO:return
 var target:=Vector2.ZERO
 var room=stage.roam
 if bare.visible and is_instance_valid(room) and not room.legacy_gait and room.walk==room.motion and not stage.diagnostic_no_ik50 and not stage.diagnostic_no_morph_writes50:
  var gait=room.walk;var solver=stage.mocap
  if gait.ik_enabled and gait.data_pose and gait.state_key not in ["idle","pivot"] and solver.initialized and solver.previous_plan==gait.plan_serial:
   for s in 2:
    # All walkable apartment surfaces share floor Y=0, as in foot_contact.gd.
    # Max possible tip displacement is <7 mm, begins only above 15 mm. No toe
    # deformation on weight-bearing feet or at heel-strike/toe-off contact.
    target[s]=smoothstep(.015,.042,solver.planted_point[s].y)*(1.-smoothstep(.13,.58,gait.contacts[s]))*clampf(gait.weight,0.,1.)
 for s in 2:
  if absf(toe_weights[s]-target[s])>.001 or (target[s]==0. and toe_weights[s]!=0.):
   toe_weights[s]=target[s];bare.set_blend_shape_value(s,target[s])
