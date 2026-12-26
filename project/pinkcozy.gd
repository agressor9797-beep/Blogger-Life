extends RefCounted
# Isolated prototype: at most one foot mesh is submitted for drawing. Nylon shares
# the existing One skin, original pinned ankles, ToeFlex.L/R, index order and IK profile.
# Load on demand, cache both resources. Removing it restores original toes/nails exactly.
var _bare_foot:Mesh
var _nylon_foot:Mesh
func _use_footed_last(st,active:bool):
 var node:MeshInstance3D=st.morphs.feet.bare
 if not node:return
 if _bare_foot==null:_bare_foot=node.mesh
 if active and _nylon_foot==null:_nylon_foot=load("res://data/pinkcozy/nylon-feet.res")
 var next:Mesh=_nylon_foot if active and _nylon_foot!=null else _bare_foot
 if node.mesh!=next:
  var left:float=node.get_blend_shape_value(0)
  var right:float=node.get_blend_shape_value(1)
  node.mesh=next
  node.set_blend_shape_value(0,left);node.set_blend_shape_value(1,right)
## Pink Cozy is an overlay: purchase never overwrites the equipped layers or hosiery dye.
## The static mesh resource already uses One's bind table and original 13 body shapes.
const FITTED = "res://data/pinkcozy/fitted.res"
const HOODIE = "PinkCozyHoodie"
const DARK_KNIT = Color("#1d1b20")
const COVERED = ["Luna","Iris","Satin","Noir","shirt","shorts","sneakers","Haze","Muse","Contour","Stride","Cloud","Jeans","Court","Riviera","Rider","Jade","tennisdress","sportbra"]
var requested := false
var installed := false
var bindings_active := false

func prefetch():
 if not installed and not requested and ResourceLoader.exists(FITTED):
  requested = ResourceLoader.load_threaded_request(FITTED,"ArrayMesh",false)==OK

func dress(stage):
 var active:bool=stage.state.get("pinkcozy",false) and not stage.towel_visible and not stage.kittydreams.is_active(stage)
 _use_footed_last(stage,active)
 var hoodie=stage.parts.get(HOODIE)
 if active and not hoodie:
  var mesh:ArrayMesh
  if requested:
   mesh=ResourceLoader.load_threaded_get(FITTED) as ArrayMesh
   requested=false
  if not mesh:mesh=load(FITTED) as ArrayMesh
  if not mesh:
   push_error("Не удалось загрузить модель худи Pink Cozy")
   return
  var base=stage.parts.body as MeshInstance3D
  hoodie=MeshInstance3D.new()
  hoodie.name=HOODIE
  base.get_parent().add_child(hoodie)
  hoodie.transform=base.transform
  hoodie.skeleton=base.skeleton
  hoodie.skin=base.skin
  hoodie.mesh=mesh
  stage.knit84.bind_pink(hoodie)
  hoodie.extra_cull_margin=.55
  stage.parts[HOODIE]=hoodie
  installed=true
 if not hoodie:return
 hoodie.visible=active
 if bindings_active!=active:
  bindings_active=active
  if active:
   for i in stage.morphs.body_keys.size():stage.morphs.bindings.append([hoodie,i,stage.morphs.body_keys[i]])
   stage.morphs.apply(stage.state,stage.rig)
  else:stage.morphs.bindings=stage.morphs.bindings.filter(func(entry):return entry[0]!=hoodie)
 if not active:return
 for id in COVERED:
  if stage.parts.has(id):stage.parts[id].visible=false
 # No necklace buried inside the hood, no cuff poking through a sleeve.
 stage.necklace.visible=false
 stage.bracelet.visible=false
 var body_mat=stage.mats.body[0]
 for key in ["base_upper","base_lower","denim","long_jeans","satin_bottom","chunky","under_coat"]:
  body_mat.set_shader_parameter(key,false)
 # Fine black nylon transmits the actual skin tone. Keep the opaque render pass and original sole rig.
 for mat in [body_mat,stage.morphs.feet.material]:
  mat.set_shader_parameter("hosiery_mode",3)
  mat.set_shader_parameter("hosiery_dye",DARK_KNIT)
