extends RefCounted
# One shared outfit over the regular wardrobe. Keep prior slots intact for removal.
var pieces: Array[MeshInstance3D]=[]
const CURVE := 0.84

func ensure_loaded(stage) -> bool:
 if not pieces.is_empty():return true
 for id in FIT_KEYS:
  var scene=load("res://data/atelier57/"+id+".glb")
  var garment=attach(scene,stage.rig,stage.morphs) if scene else null
  if garment==null:
   for item in pieces:detach(item,stage.morphs)
   pieces.clear()
   push_error("Could not load Ash outfit: "+id)
   return false
  pieces.append(garment)
 return true

func dress(stage,active:bool) -> void:
 if pieces.is_empty():return
 var skin:ShaderMaterial=stage.mats.body[0]
 skin.set_shader_parameter("ash_cargo",active)
 skin.set_shader_parameter("iris_trainers",active)
 var body:MeshInstance3D=stage.parts.body
 body.set_blend_shape_value(body.find_blend_shape_by_name("seatCurve"),CURVE if active else 0.)
 for part in pieces:
  part.visible=active
  var idx:=part.find_blend_shape_by_name("seatCurve")
  if idx>=0:part.set_blend_shape_value(idx,CURVE)
 if not active:return
 for id in stage.parts:
  if id not in ["body","hair","mouth","Fingernails","sunvisor"]:stage.parts[id].visible=false
 for param in ["chunky","long_jeans","denim","satin_bottom","base_upper","base_lower","under_coat"]:
  skin.set_shader_parameter(param,false)
 skin.set_shader_parameter("hosiery_mode",0)
 stage.morphs.feet.bare.visible=false
 stage.morphs.feet.covered.visible=false

## Resolve the inverse bind transforms by bone name, not by Blender's joint order.
const FIT_KEYS := {
 "01_Noir": ["weight","muscle","waist","shoulder","chest","chestCompact","arms","hip"],
 "02_Ash": ["weight","muscle","waist","hip","legs"],
 "03_Vesper": ["weight","muscle","waist","hip","legs"],
 "04_Iris": []
}

static func attach(scene: PackedScene, rig: Skeleton3D, morphs = null) -> MeshInstance3D:
 var source := scene.instantiate()
 var found := source.find_children("*","MeshInstance3D",true,false)
 if found.size()!=1 or not found[0].skin:
  source.free()
  push_error("Expected one skinned garment")
  return null
 var piece: MeshInstance3D = found[0]
 var fitted := Skin.new()
 for i in piece.skin.get_bind_count():
  var key := piece.skin.get_bind_name(i)
  var bone := rig.find_bone(key)
  if bone < 0:
   push_error("One bone missing: "+str(key))
   source.free()
   return null
  fitted.add_named_bind(key,rig.get_bone_global_rest(bone).affine_inverse())
 var keys: Array = FIT_KEYS.get(str(piece.name),[]).duplicate()
 if piece.find_blend_shape_by_name("seatCurve")>=0:
  keys.append("seatCurve")
 piece.get_parent().remove_child(piece)
 source.free()
 piece.skin=fitted
 piece.skeleton=NodePath("..")
 piece.extra_cull_margin=0.4
 rig.add_child(piece)
 if morphs != null and not keys.is_empty():
  var mesh := ArrayMesh.new()
  mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  for key in keys:
   mesh.add_blend_shape(key)
  for surface in piece.mesh.get_surface_count():
   var arrays := piece.mesh.surface_get_arrays(surface)
   var targets: Array[Array] = []
   for key in keys:
    var target := []
    target.resize(Mesh.ARRAY_MAX)
    for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
     target[slot]=arrays[slot]
    target[Mesh.ARRAY_VERTEX]=arrays[Mesh.ARRAY_VERTEX].duplicate()
    targets.append(target)
   for i in arrays[Mesh.ARRAY_VERTEX].size():
    var offsets: Array = morphs.body_offsets(arrays[Mesh.ARRAY_VERTEX][i])
    for j in keys.size():
     if keys[j]=="seatCurve":
      targets[j][Mesh.ARRAY_VERTEX][i]+=curve_offset(arrays[0][i])
     else:
      targets[j][Mesh.ARRAY_VERTEX][i]+=offsets[morphs.body_keys.find(keys[j])]
   mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,targets)
   mesh.surface_set_material(surface,piece.mesh.surface_get_material(surface))
  piece.mesh=mesh
  for j in keys.size():
   if keys[j]!="seatCurve": morphs.bindings.append([piece,j,keys[j]])
 return piece

static func detach(piece: MeshInstance3D, morphs = null) -> void:
 if morphs != null:
  for i in range(morphs.bindings.size()-1,-1,-1):
   if morphs.bindings[i][0]==piece:
    morphs.bindings.remove_at(i)
 piece.queue_free()

# Local One coordinates in metres. Only the posterior hip area is affected.
static func curve_offset(p: Vector3) -> Vector3:
 if p.y<.69 or p.y>1.06 or p.z>-.016: return Vector3.ZERO
 var x:=absf(p.x)
 var f:=smoothstep(.016,.100,-p.z)*smoothstep(.69,.755,p.y)*(1.-smoothstep(.988,1.06,p.y))*(1.-smoothstep(.148,.218,x))
 var bump:=f*exp(-pow((x-.077)/.092,2.)-pow((p.y-.854)/.089,2.))
 return Vector3(.004*signf(p.x)*smoothstep(.055,.15,x),.0035,-.024)*bump
