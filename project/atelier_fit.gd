extends RefCounted
## Integrated approved Street Signal model. Do not alter the figure or synthesize
## replacement clothing. Imported vertices, authored morphs and PBR are retained.
const SOURCE := "res://data/atelier57/street-v65.glb"
const PARTS := ["V6Top", "V6Cargo", "UnderBottom", "V6Accessories"]
const EXPECTED_SURFACES := [5, 8, 2, 4]
const LEGACY_CLOTHES := [
 "Haze","Muse","Contour","Cloud","Jeans","Court","Satin","Luna","Iris",
 "shirt","shorts","sneakers","Noir","Riviera","Rider","Jade","tennisdress","sportbra","sunvisor"
]
const SHOE_COLORS := ["604489","81728f","57397e","664e90","9b8cb2","7659a3"]
var pieces: Array[MeshInstance3D] = []
var prior_stride_overrides: Array[Material] = []
var street_stride_overrides: Array[ShaderMaterial] = []
var stride_tinted := false
var last_error := ""
var _stage_id := 0

func ensure_loaded(stage) -> bool:
 if not is_instance_valid(stage) or not is_instance_valid(stage.rig):
  return _fail("One is not ready")
 if not pieces.is_empty():
  return stage.get_instance_id() == _stage_id
 var body: MeshInstance3D = stage.parts.get("body")
 if not is_instance_valid(body) or not is_instance_valid(body.skin):
  return _fail("original actor skin not ready")
 var rig: Skeleton3D = stage.rig
 if rig.get_bone_count() != 54 or body.skin.get_bind_count() != 54:
  return _fail("original actor requires its 54-bone skin")
 var body_lookup := _bind_lookup(body.skin, rig)
 if body_lookup.size() != 54:
  return _fail("original skin has incomplete bone names")
 if not ResourceLoader.exists(SOURCE, "PackedScene"):
  return _fail("approved Street Signal asset missing")
 var outfit := load(SOURCE) as PackedScene
 if outfit == null:
  return _fail("approved Street Signal asset could not be opened")
 var tree := outfit.instantiate()
 if tree == null:
  return _fail("approved Street Signal asset has no scene")
 var loaded := tree.find_children("*", "MeshInstance3D", true, false)
 if tree is MeshInstance3D:
  loaded.push_front(tree)
 if loaded.size() != PARTS.size():
  tree.free()
  return _fail("unexpected clothing part count")
 var prepared := {}
 var figure_keys: Array = stage.morphs.body_keys
 for found in loaded:
  var part := found as MeshInstance3D
  var id := String(part.name)
  if id not in PARTS or prepared.has(id) or part.skin == null or not (part.mesh is ArrayMesh):
   tree.free()
   return _fail("unexpected or incomplete " + id)
  var imported_rig := part.get_node_or_null(part.skeleton) as Skeleton3D
  if imported_rig == null:
   imported_rig = tree.find_child("Skeleton3D", true, false) as Skeleton3D
  if imported_rig == null or imported_rig.get_bone_count() != 54 or part.skin.get_bind_count() != 54:
   tree.free()
   return _fail("missing imported original bind palette for " + id)
  var lookup := _bind_lookup(part.skin, imported_rig)
  if lookup.size() != 54:
   tree.free()
   return _fail("incomplete imported bind names for " + id)
  var mapping: PackedInt32Array = []
  mapping.resize(54)
  mapping.fill(-1)
  for bone in lookup:
   if not body_lookup.has(bone):
    tree.free()
    return _fail("no original actor bone " + String(bone))
   var target: int = body_lookup[bone]
   var origin: int = lookup[bone]
   if not _same_bind(part.skin.get_bind_pose(origin), body.skin.get_bind_pose(target)):
    tree.free()
    return _fail("different original bind transform for " + String(bone))
   mapping[origin] = target
  # This pinned asset uses One-space, identity-root garment nodes.
  var frame := Transform3D.IDENTITY
  var ancestor: Node = part
  while ancestor != null:
   if ancestor is Node3D:
    frame = (ancestor as Node3D).transform * frame
   if ancestor == tree:
    break
   ancestor = ancestor.get_parent()
  if not frame.is_equal_approx(Transform3D.IDENTITY):
   tree.free()
   return _fail("unexpected rest placement for " + id)
  var incoming: ArrayMesh = part.mesh
  if incoming.get_surface_count() != EXPECTED_SURFACES[PARTS.find(id)]:
   tree.free()
   return _fail("unexpected exported surfaces for " + id)
  var mapped := _fit_mesh(incoming, mapping, figure_keys)
  if mapped == null:
   tree.free()
   return _fail("could not transfer skin/morphs for " + id)
  prepared[id] = mapped
 tree.free()
 # No partial mount: validate all parts before taking any visual action.
 for id in PARTS:
  var node := MeshInstance3D.new()
  node.name = "StreetV65_" + id
  node.visible = false
  node.mesh = prepared[id]
  node.skin = body.skin
  node.skeleton = body.skeleton
  node.transform = body.transform
  node.extra_cull_margin = body.extra_cull_margin
  node.set_meta("street_signal_source", id)
  body.get_parent().add_child(node)
  for i in figure_keys.size():
   stage.morphs.bindings.append([node, i, figure_keys[i]])
  pieces.append(node)
 last_error = ""
 _stage_id = stage.get_instance_id()
 return true

func dress(stage, active: bool) -> void:
 for node in pieces:
  node.visible = active
 var shoe: MeshInstance3D = stage.parts.Stride
 if not active:
  if stride_tinted:
   for i in prior_stride_overrides.size():
    shoe.set_surface_override_material(i, prior_stride_overrides[i])
   prior_stride_overrides.clear()
   stride_tinted = false
  return
 for id in LEGACY_CLOTHES:
  if stage.parts.has(id):
   stage.parts[id].visible = false
 shoe.visible = true
 if not stride_tinted:
  for i in shoe.mesh.get_surface_count():
   prior_stride_overrides.append(shoe.get_surface_override_material(i))
  if street_stride_overrides.is_empty():
   for i in shoe.mesh.get_surface_count():
    var material := shoe.mesh.surface_get_material(i).duplicate() as ShaderMaterial
    material.set_shader_parameter("dye", Color(SHOE_COLORS[i % SHOE_COLORS.size()]))
    street_stride_overrides.append(material)
  for i in street_stride_overrides.size():
   shoe.set_surface_override_material(i, street_stride_overrides[i])
  stride_tinted = true
 # Inherit the normal Stride foot coverage only. Never hide the torso or legs.
 var skin: ShaderMaterial = stage.mats.body[0]
 for key in ["satin_bottom", "base_upper", "base_lower", "denim", "long_jeans", "under_coat"]:
  skin.set_shader_parameter(key, false)
 skin.set_shader_parameter("chunky", true)
 skin.set_shader_parameter("hosiery_mode", 0)

func _fail(reason: String) -> bool:
 last_error = reason
 push_warning("Street Signal: " + reason)
 return false

func _bind_lookup(skin: Skin, rig: Skeleton3D) -> Dictionary:
 var lookup := {}
 for k in skin.get_bind_count():
  var name := String(skin.get_bind_name(k))
  var bone := skin.get_bind_bone(k)
  if name.is_empty() and bone >= 0 and bone < rig.get_bone_count():
   name = String(rig.get_bone_name(bone))
  if name.is_empty() or lookup.has(name) or rig.find_bone(name) < 0:
   return {}
  lookup[name] = k
 return lookup

func _same_bind(a: Transform3D, b: Transform3D) -> bool:
 const TOLERANCE := 0.00015
 return a.origin.distance_to(b.origin) < TOLERANCE and \
  a.basis.x.distance_to(b.basis.x) < TOLERANCE and \
  a.basis.y.distance_to(b.basis.y) < TOLERANCE and \
  a.basis.z.distance_to(b.basis.z) < TOLERANCE

func _fit_mesh(incoming: ArrayMesh, mapping: PackedInt32Array, figure_keys: Array) -> ArrayMesh:
 if incoming.get_blend_shape_count() != figure_keys.size():
  return null
 var targets_by_name := {}
 for i in incoming.get_blend_shape_count():
  var key := String(incoming.get_blend_shape_name(i))
  if key not in figure_keys or targets_by_name.has(key):
   return null
  targets_by_name[key] = i
 var result := ArrayMesh.new()
 result.blend_shape_mode = incoming.blend_shape_mode
 for key in figure_keys:
  result.add_blend_shape(key)
 for surface in incoming.get_surface_count():
  if incoming.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
   return null
  var data := incoming.surface_get_arrays(surface)
  if data.size() != Mesh.ARRAY_MAX or not data[Mesh.ARRAY_VERTEX] is PackedVector3Array:
   return null
  if not data[Mesh.ARRAY_BONES] is PackedInt32Array or not data[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array:
   return null
  var joints: PackedInt32Array = data[Mesh.ARRAY_BONES].duplicate()
  var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
  if joints.size() != data[Mesh.ARRAY_VERTEX].size() * 4 or weights.size() != joints.size():
   return null
  for i in joints.size():
   if joints[i] < 0 or joints[i] >= mapping.size() or mapping[joints[i]] < 0:
    return null
   joints[i] = mapping[joints[i]]
  data[Mesh.ARRAY_BONES] = joints
  var shapes := incoming.surface_get_blend_shape_arrays(surface)
  if shapes.size() != figure_keys.size():
   return null
  var ordered: Array[Array] = []
  for key in figure_keys:
   ordered.append(shapes[targets_by_name[key]])
  var material := incoming.surface_get_material(surface) as BaseMaterial3D
  if material == null or material.albedo_texture == null or material.normal_texture == null or material.roughness_texture == null:
   return null
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, ordered)
  if result.get_surface_count() != surface + 1:
   return null
  result.surface_set_material(surface, material)
 return result
