extends RefCounted
# Court / punkduck (MakeHuman), licensed CC BY 3.0. Geometry is author-meshed,
# fitted offline; the shared skeleton and existing One morphs remain authoritative.
const IDS=["tennisdress","sportbra","sunvisor"]
const SLOTS=["batch_top","batch_bottom","batch_outer","batch_extra"]
const FABRIC=preload("res://batch_fabric.gd")
var materials={}

func defaults(state):
 for slot in SLOTS:
  if not state.has(slot):state[slot]=""
  if not state.has(slot+"_primary"):state[slot+"_primary"]=0
  if not state.has(slot+"_detail"):state[slot+"_detail"]=0

func install(stage):
 var base=stage.parts.body
 var skin=base.skin
 var names=preload("res://data/batch1/bones.json").data
 var lookup={}
 for k in skin.get_bind_count():
  var name=str(skin.get_bind_name(k))
  if name=="":name=str(stage.rig.get_bone_name(skin.get_bind_bone(k)))
  lookup[name]=k
 for id in IDS:
  var part=MeshInstance3D.new()
  part.name=id
  base.get_parent().add_child(part)
  part.transform=base.transform;part.skin=skin;part.skeleton=base.skeleton
  var mesh=preload("res://legacy_fit63.gd").mesh_for(id)
  if mesh==null:
   var doc=load("res://data/batch1/"+id+".json").data
   var stream=Marshalls.base64_to_raw(doc.stream)
   var n=stream.decode_u32(0)
   var ni=stream.decode_u32(4)
   var v=PackedVector3Array()
   var no=PackedVector3Array()
   var uv=PackedVector2Array()
   var bones=PackedInt32Array()
   var wg=PackedFloat32Array()
   var tang=PackedFloat32Array()
   v.resize(n);no.resize(n);uv.resize(n);bones.resize(n*4);wg.resize(n*4);tang.resize(n*4)
   var fl=stream.slice(8,8+n*80).to_float32_array()
   for i in n:
    var j=i*20
    v[i]=Vector3(fl[j],fl[j+1],fl[j+2])
    no[i]=Vector3(fl[j+3],fl[j+4],fl[j+5])
    uv[i]=Vector2(fl[j+6],fl[j+7])
    for k in 4:
     bones[i*4+k]=lookup[names[int(fl[j+8+k])]]
     wg[i*4+k]=fl[j+12+k]
     tang[i*4+k]=fl[j+16+k]
   var indices=stream.slice(8+n*80,8+n*80+ni*4).to_int32_array()
   var arr=[]
   arr.resize(Mesh.ARRAY_MAX)
   arr[Mesh.ARRAY_VERTEX]=v;arr[Mesh.ARRAY_NORMAL]=no;arr[Mesh.ARRAY_TANGENT]=tang
   arr[Mesh.ARRAY_TEX_UV]=uv;arr[Mesh.ARRAY_BONES]=bones
   arr[Mesh.ARRAY_WEIGHTS]=wg;arr[Mesh.ARRAY_INDEX]=indices
   mesh=ArrayMesh.new()
   mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
   if id=="sunvisor":
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
   else:
    for key in stage.morphs.body_keys:mesh.add_blend_shape(key)
    stage.morphs.add_targets(mesh,arr,stage.morphs.body_keys,false)
  if id!="sunvisor":
   for k in stage.morphs.body_keys.size():stage.morphs.bindings.append([part,k,stage.morphs.body_keys[k]])
  part.mesh=mesh
  part.extra_cull_margin=.55
  materials[id]=FABRIC.make(id)
  part.set_surface_override_material(0,materials[id])
  part.visible=false
  stage.parts[id]=part

func dress(stage):
 var s=stage.state
 if not s.batch_top in ["","tennisdress","sportbra"]:s.batch_top=""
 if not s.batch_extra in ["","sunvisor"]:s.batch_extra=""
 for id in IDS:
  if not stage.parts.has(id):continue
  var slot="batch_extra" if id=="sunvisor" else "batch_top"
  var on=s.get(slot,"")==id
  stage.parts[id].visible=on
  if not on:continue
  var def=FABRIC.defaults(id)
  for k in 2:
   var ix=clampi(int(s.get(slot+["_primary","_detail"][k],0)),0,stage.colors.size()-1)
   materials[id].set_shader_parameter(["main_color","trim_color"][k],def[k] if ix==0 else Color(stage.colors[ix]))
 if s.batch_top=="" or not stage.parts.has(s.batch_top):return
 for id in ["Haze","Cloud","Noir","shirt","Rider","Luna"]:stage.parts[id].visible=false
 var satin=stage.parts.Satin
 satin.material_override.set_shader_parameter("bra",false)
 var full=s.batch_top=="tennisdress"
 if full:
  for id in ["Muse","Contour","Jeans","Riviera","shorts","Jade"]:stage.parts[id].visible=false
  # Retain the existing base briefs under the skirt, not a full second bottom.
  satin.material_override.set_shader_parameter("high_cut",false);satin.visible=false
  stage.parts.Iris.visible=true
  stage.mats.body[0].set_shader_parameter("base_lower",true)
  stage.mats.body[0].set_shader_parameter("satin_bottom",false)
  stage.mats.body[0].set_shader_parameter("long_jeans",false)
  stage.mats.body[0].set_shader_parameter("denim",false)
 else:satin.visible=s.satin_bottom and s.denims==0
 stage.mats.body[0].set_shader_parameter("base_upper",false)
 stage.mats.body[0].set_shader_parameter("under_coat",false)
