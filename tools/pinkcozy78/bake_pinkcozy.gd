extends SceneTree
## Offline build step (Godot 4.5.1). Never run GDScript vertex baking on the phone.
## Invoke: godot --headless --path project -s /absolute/path/tools/bake_pinkcozy.gd -- --legacy56
const SOURCE = "res://data/pinkcozy/hoodie.glb"
const FITTED = "res://data/pinkcozy/fitted.res"
var _source
var _stage
func _initialize():call_deferred("_run")
func finish(code:int):
 if _source:_source.free()
 if _stage:_stage.free()
 quit(code)
func _run():
 _stage=load("res://studio.tscn").instantiate()
 root.add_child(_stage)
 var packed=load(SOURCE) as PackedScene
 if not packed:finish(1);return
 _source=packed.instantiate()
 var rigs=_source.find_children("*","Skeleton3D",true,false)
 var src=_source.find_child("PinkCozyHoodie",true,false) as MeshInstance3D
 if rigs.size()!=1 or not src or not src.mesh or not src.skin:
  printerr("Missing authored skeleton, mesh or skin")
  finish(1);return
 var base=_stage.parts.body as MeshInstance3D
 var mapper=_stage.rehearsal62
 var indices:Dictionary={}
 for i in base.skin.get_bind_count():
  indices[mapper.bind_name(base.skin,_stage.rig,i)]=i
 var bindmap=PackedInt32Array()
 for i in src.skin.get_bind_count():
  bindmap.append(int(indices.get(mapper.bind_name(src.skin,rigs[0],i),-1)))
 var resource:=ArrayMesh.new()
 resource.resource_name="Pink Cozy · худи"
 resource.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 for key in _stage.morphs.body_keys:resource.add_blend_shape(key)
 var triangles:=0
 var max_err:=0.0
 var worst_bind:=""
 var first:=true
 var basis_change:=Transform3D.IDENTITY
 for s in src.mesh.get_surface_count():
  var a=src.mesh.surface_get_arrays(s)
  var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
  var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
  if bones.is_empty() or bones.size()!=weights.size():
   printerr("Missing vertex group data");finish(1);return
  for i in bones.size():
   var j:int=bones[i]
   var dst:int=bindmap[j] if j>=0 and j<bindmap.size() else -1
   if weights[i]>.0001:
    if dst<0:
     printerr("Unbound weighted joint ",j)
     finish(1);return
    # Compare mesh-local bind spaces per actually-used joint; reconcile an exporter-wide transform.
    var change:Transform3D=base.skin.get_bind_pose(dst).affine_inverse()*src.skin.get_bind_pose(j)
    if first:
     basis_change=change;first=false
    var e=maxf((change.origin-basis_change.origin).length(),maxf((change.basis.x-basis_change.basis.x).length(),maxf((change.basis.y-basis_change.basis.y).length(),(change.basis.z-basis_change.basis.z).length())))
    if e>max_err:max_err=e;worst_bind=str(mapper.bind_name(src.skin,rigs[0],j))
   bones[i]=maxi(dst,0)
  a[Mesh.ARRAY_BONES]=bones
  # The DCC master is supplied in One's bind space. Refuse an inconsistent skeleton
  # rather than silently detaching the cuffs from the hands during a turn.
  if max_err>.004:
   printerr("Inconsistent inverse bind poses: bone=",worst_bind," error=",max_err," base change=",basis_change)
   finish(1);return
  if not basis_change.is_equal_approx(Transform3D.IDENTITY):
   var positions:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var tangents:PackedFloat32Array=a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
   var nm:=basis_change.basis.inverse().transposed()
   for i in positions.size():
    positions[i]=basis_change*positions[i]
    normals[i]=(nm*normals[i]).normalized()
    if tangents.size()>=4*i+4:
     var t:Vector3=basis_change.basis*Vector3(tangents[4*i],tangents[4*i+1],tangents[4*i+2])
     t=(t-normals[i]*t.dot(normals[i])).normalized()
     tangents[4*i]=t.x;tangents[4*i+1]=t.y;tangents[4*i+2]=t.z
   a[Mesh.ARRAY_VERTEX]=positions;a[Mesh.ARRAY_NORMAL]=normals;a[Mesh.ARRAY_TANGENT]=tangents
  if a[Mesh.ARRAY_TANGENT]==null:a[Mesh.ARRAY_TANGENT]=PackedFloat32Array()
  _stage.morphs.add_targets(resource,a,_stage.morphs.body_keys,false,null,false,true)
  resource.surface_set_material(s,src.mesh.surface_get_material(s))
  triangles+=int(a[Mesh.ARRAY_INDEX].size()/3)
 var err=ResourceSaver.save(resource,FITTED,ResourceSaver.FLAG_COMPRESS)
 print("PINK_COZY_BAKE error=",error_string(err)," surfaces=",resource.get_surface_count()," triangles=",triangles," shapes=",resource.get_blend_shape_count()," max_bind_error=",max_err," aabb=",resource.get_aabb())
 finish(0 if err==OK else 1)
