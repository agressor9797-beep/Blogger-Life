extends RefCounted
# Each independent tailored panel has original indices, named skinning, real
# bound rims and pattern UVs. No duplicated body mesh or cutout body shell.
const IDS=["Iris","Luna","Satin"]
static func install(stage):
 var body=stage.parts.body
 var skin:Skin=body.skin
 var names=preload("res://data/linen/bones.json").data
 var remap=PackedInt32Array()
 var lookup={}
 for b in skin.get_bind_count():
  lookup[str(skin.get_bind_name(b))]=b
 for n in names:
  assert(lookup.has(n))
  remap.append(lookup[n])
 for id in ["Iris","Luna","Satin","IrisTucked","SatinTucked"]:
  var mesh=preload("res://legacy_fit63.gd").mesh_for(id)
  if mesh==null:
   var d=load("res://data/linen/"+id+".json").data
   var raw=Marshalls.base64_to_raw(d.stream)
   var n=raw.decode_u32(0)
   var nf=raw.decode_u32(4)
   var end=8+n*72
   var fs=raw.slice(8,end).to_float32_array()
   var v=PackedVector3Array();var no=PackedVector3Array()
   var uv=PackedVector2Array();var colors=PackedColorArray()
   var joints=PackedInt32Array();var weights=PackedFloat32Array()
   var ta=PackedFloat32Array()
   v.resize(n);no.resize(n);uv.resize(n);colors.resize(n);joints.resize(4*n);weights.resize(4*n);ta.resize(4*n)
   for i in n:
    var q=i*18
    v[i]=Vector3(fs[q],fs[q+1],fs[q+2]);no[i]=Vector3(fs[q+3],fs[q+4],fs[q+5])
    uv[i]=Vector2(fs[q+6],fs[q+7]);colors[i]=Color(fs[q+8],fs[q+9],0,1)
    var normal:Vector3=no[i]
    var tangent=(Vector3.RIGHT-normal*normal.x).normalized() if absf(normal.x)<.96 else (Vector3.BACK-normal*normal.z).normalized()
    ta[i*4]=tangent.x;ta[i*4+1]=tangent.y;ta[i*4+2]=tangent.z;ta[i*4+3]=1
    for w in 4:
     joints[i*4+w]=remap[int(fs[q+10+w])]
     weights[i*4+w]=fs[q+14+w]
   var a=[];a.resize(Mesh.ARRAY_MAX)
   a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_NORMAL]=no;a[Mesh.ARRAY_TEX_UV]=uv
   a[Mesh.ARRAY_TANGENT]=ta;a[Mesh.ARRAY_COLOR]=colors;a[Mesh.ARRAY_WEIGHTS]=weights;a[Mesh.ARRAY_BONES]=joints;a[Mesh.ARRAY_INDEX]=raw.slice(end,end+nf*4).to_int32_array()
   mesh=ArrayMesh.new();mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
   for key in stage.morphs.body_keys:mesh.add_blend_shape(key)
   stage.morphs.add_targets(mesh,a,stage.morphs.body_keys,false)
  if id.ends_with("Tucked"):
   var iris=stage.parts[id.trim_suffix("Tucked")]
   mesh.surface_set_material(0,iris.material_override)
   iris.set_meta("tucked_mesh",mesh);iris.set_meta("free_mesh",iris.mesh)
   continue
  var part=MeshInstance3D.new();part.name=id;body.get_parent().add_child(part)
  part.transform=body.transform;part.skin=skin;part.skeleton=body.skeleton;part.mesh=mesh;part.extra_cull_margin=.5
  for k in stage.morphs.body_keys.size():stage.morphs.bindings.append([part,k,stage.morphs.body_keys[k]])
  var mat=ShaderMaterial.new();mat.shader=preload("res://satin.gdshader")
  mat.set_shader_parameter("select_panels",id=="Satin")
  mat.set_shader_parameter("base_map",preload("res://data/cotton_jersey_Diffuse.png"))
  mat.set_shader_parameter("pbr_normal",preload("res://data/cotton_jersey_nor_gl.png"))
  mat.set_shader_parameter("arm_map",preload("res://data/cotton_jersey_arm.png"))
  mat.set_shader_parameter("fiber",preload("res://data/fiber.png"))
  part.material_override=mat;mesh.surface_set_material(0,mat)
  stage.parts[id]=part

static func layers(stage):
 var s=stage.state
 var is_dress=s.batch_top=="tennisdress"
 var sport=s.batch_top=="sportbra"
 var lower=s.satin_bottom
 var upper=s.satin_top and not sport
 # A sport bra replaces a bra; an unselected Luna is a loungewear top (not a
 # second bra under an opaque top). The selected lower cut stays on under all
 # bottoms, including the tennis dress, without replacing a thong with briefs.
 var tucked=is_dress or s.denims in [1,2,3,5]
 for garment in [stage.parts.Iris,stage.parts.Satin]:
  var fitted:Mesh=garment.get_meta("tucked_mesh" if tucked else "free_mesh")
  if garment.mesh!=fitted:
   garment.mesh=fitted
   for i in garment.get_blend_shape_count():garment.set_blend_shape_value(i,stage.parts.body.get_blend_shape_value(i))
 stage.parts.Iris.visible=not lower
 # Riviera crosses the tucked brief at the front seam during weight transfer.
 stage.parts.Iris.material_override.set_shader_parameter("tuck94",.0024 if s.denims==1 and not is_dress else 0.)
 stage.parts.Luna.visible=not s.satin_top and not sport and not is_dress and s.vest==0
 var item=stage.parts.Satin
 item.visible=upper or lower
 var mat=item.material_override
 mat.set_shader_parameter("bra",upper)
 mat.set_shader_parameter("high_cut",lower)
 for id in IDS:
  var m=stage.parts[id].material_override
  m.set_shader_parameter("dye",Color(stage.colors[s.linen]))
  m.set_shader_parameter("layer_upper",s.vest!=0 or is_dress)
  m.set_shader_parameter("layer_lower",s.denims in [1,2,3,5])
 stage.mats.body[0].set_shader_parameter("satin_bottom",lower)
