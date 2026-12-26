extends RefCounted
## A rigged, three-piece outfit is owned and equipped as a single purchase.
## Only installed on first use: closed wardrobe and never-purchased garments cost no draw calls.
const SOURCE="res://data/rehearsal62/outfit.glb"
const FITTED="res://data/rehearsal62/fitted.res"
const PARTS=["RehearsalTop","RehearsalLeggings","RehearsalShoes"]
const COVERED=["Luna","Iris","Satin","Noir","shirt","shorts","sneakers","Haze","Muse","Contour","Stride","Cloud","Jeans","Court","Riviera","Rider","Jade","tennisdress","sportbra"]
var attempted:=false
var bindings_active:=false
var requested:=false

func prefetch():
 # A player opening their owned wardrobe usually spends time choosing a row.
 # Start disk/decompression there instead of on the eventual tap.
 if not attempted and not requested:
  requested=ResourceLoader.load_threaded_request(FITTED,"MeshLibrary",false)==OK

func dress(stage):
 var active:bool=stage.state.get("rehearsal62",false) and not stage.state.get("pinkcozy",false) and not stage.towel_visible and not stage.kittydreams.is_active(stage)
 if active and not attempted:
  attempted=true
  if not install(stage):
   push_error("Не удалось загрузить комплект «После репетиции»")
   return
 if stage.parts.has(PARTS[0]) and active!=bindings_active:
  bindings_active=active
  for id in [PARTS[0],PARTS[1]]:
   var part=stage.parts[id]
   if active:
    for i in stage.morphs.body_keys.size():stage.morphs.bindings.append([part,i,stage.morphs.body_keys[i]])
   else:
    stage.morphs.bindings=stage.morphs.bindings.filter(func(entry):return entry[0]!=part)
  stage.morphs.apply(stage.state,stage.rig)
 for id in PARTS:
  if stage.parts.has(id):stage.parts[id].visible=active
 if not active or not stage.parts.has(PARTS[0]):return
 for id in COVERED:
  if stage.parts.has(id):stage.parts[id].visible=false
 # Hidden previous outfit is retained in the saved state, never in the current skin shader.
 var body_mat=stage.mats.body[0]
 for key in ["base_upper","base_lower","denim","long_jeans","satin_bottom","chunky","under_coat"]:
  body_mat.set_shader_parameter(key,false)
 body_mat.set_shader_parameter("hosiery_mode",0)
 stage.morphs.feet.material.set_shader_parameter("hosiery_mode",0)

func bind_name(skin:Skin,skeleton:Skeleton3D,i:int)->StringName:
 var value=skin.get_bind_name(i)
 if value!=&"":return value
 var bone:=skin.get_bind_bone(i)
 if bone<0 or bone>=skeleton.get_bone_count():return &""
 return skeleton.get_bone_name(bone)

func bake(stage)->Dictionary:
 var pkg=load(SOURCE) as PackedScene
 if not pkg:return {}
 var source=pkg.instantiate()
 var rigs=source.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():source.free();return {}
 var original_skeleton=rigs[0] as Skeleton3D
 var rig=stage.rig as Skeleton3D
 var base=stage.parts.body as MeshInstance3D
 var target={}
 for i in base.skin.get_bind_count():
  target[bind_name(base.skin,rig,i)]=i
 var ready={}
 for id in PARTS:
  var authored=source.find_child(id,true,false) as MeshInstance3D
  if not authored or not authored.skin or not authored.mesh or not original_skeleton:
   source.free();return {}
  var map=PackedInt32Array()
  for i in authored.skin.get_bind_count():
   map.append(target.get(bind_name(authored.skin,original_skeleton,i),-1))
  var mesh=ArrayMesh.new()
  mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  if id!=PARTS[2]:
   for shape in stage.morphs.body_keys:mesh.add_blend_shape(shape)
  for surface in authored.mesh.get_surface_count():
   var arr=authored.mesh.surface_get_arrays(surface)
   var bones:PackedInt32Array=arr[Mesh.ARRAY_BONES]
   var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
   for i in bones.size():
    var mapped=-1 if bones[i]<0 or bones[i]>=map.size() else map[bones[i]]
    if mapped<0 and weights[i]>.0001:
     push_error("Неназначенная кость "+str(bones[i])+" в "+id)
     source.free();return {}
    bones[i]=maxi(mapped,0)
   arr[Mesh.ARRAY_BONES]=bones
   if id!=PARTS[2]:
    if arr[Mesh.ARRAY_TANGENT]==null:arr[Mesh.ARRAY_TANGENT]=PackedFloat32Array()
    stage.morphs.add_targets(mesh,arr,stage.morphs.body_keys,false)
   else:mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
   var material=authored.mesh.surface_get_material(surface)
   mesh.surface_set_material(surface,material.duplicate() if material else null)
  ready[id]=mesh
 source.free()
 return ready

func install(stage)->bool:
 # The exact rig remap and the 13 shape keys per fabric are authored offline.
 # No 20k-vertex GDScript fitting pass in the mobile dressing room.
 var fitted:MeshLibrary
 if requested:fitted=ResourceLoader.load_threaded_get(FITTED) as MeshLibrary
 if not fitted:fitted=load(FITTED) as MeshLibrary
 if not fitted:return false
 var ready={}
 for i in fitted.get_item_list():ready[fitted.get_item_name(i)]=fitted.get_item_mesh(i)
 for id in PARTS:
  if not ready.get(id):return false
 var base=stage.parts.body as MeshInstance3D
 for id in PARTS:
  var part=MeshInstance3D.new()
  part.name=id
  base.get_parent().add_child(part)
  part.transform=base.transform
  part.skeleton=base.skeleton
  part.skin=base.skin
  part.mesh=ready[id]
  part.extra_cull_margin=.55
  part.visible=false
  stage.parts[id]=part
 return true
