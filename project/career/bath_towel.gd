extends RefCounted
## A small, opaque wrap. All dimensions use One's authored metre/rest-space.
## Builds once on first use and follows the original rig and morph channels.
const FABRIC := preload("res://career/bath_towel.gdshader")
const SEGMENTS := 44
# height, half-width, front depth, back depth. The hem leaves clearance
# for gait; the snug rolled edge sits above the chest, below the shoulders.
const PROFILE := [
	Vector4(.653,.226,.155,.145), Vector4(.660,.235,.164,.152),
	Vector4(.685,.230,.158,.147), Vector4(.752,.225,.151,.144),
	Vector4(.824,.218,.145,.145), Vector4(.899,.209,.144,.151),
	Vector4(.957,.182,.137,.134), Vector4(1.020,.155,.130,.095),
	Vector4(1.075,.136,.128,.077), Vector4(1.124,.130,.129,.072),
	Vector4(1.178,.142,.135,.091), Vector4(1.231,.151,.127,.106),
	Vector4(1.279,.153,.106,.121), Vector4(1.311,.158,.097,.123),
	Vector4(1.322,.159,.095,.123), Vector4(1.325,.150,.087,.112)
]
var node: MeshInstance3D

func _bind(body: MeshInstance3D, rig: Skeleton3D, bone: String) -> int:
	var id := rig.find_bone(bone)
	for i in body.skin.get_bind_count():
		if str(body.skin.get_bind_name(i)) == bone or body.skin.get_bind_bone(i)==id:
			return i
	return 0

func create(stage) -> void:
	if is_instance_valid(node):
		return
	var body: MeshInstance3D=stage.parts.body
	var bind := {}
	for name in ["Hips","Spine","Chest","Thigh.L","Thigh.R"]:
		bind[name]=_bind(body,stage.rig,name)
	var pos := PackedVector3Array()
	var normal := PackedVector3Array()
	var tangent := PackedFloat32Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	for ring in PROFILE.size():
		var p: Vector4=PROFILE[ring]
		var y := p.x
		var v := clampf((y-.653)/(.672),0.,1.)
		for i in range(SEGMENTS+1):
			var u := float(i)/SEGMENTS
			var a := u*TAU
			# One raised overlap, slightly tilted, and quiet lengthwise folds.
			var seam := (u-(.105-.033*v))/.022
			var ridge := .006*exp(-seam*seam)
			var folds := (.003+.002*(1.-v))*cos(a*9.+v*.82)
			var dx := p.y+ridge+folds
			var dz := (p.z if cos(a)>0. else p.w)+ridge+folds
			var x := sin(a)*dx
			var z := cos(a)*dz
			pos.append(Vector3(x,y+.003*(1.-v)*sin(a*3.),z))
			var n:=Vector3(sin(a)/dx,0.,cos(a)/dz).normalized()
			var t:=Vector3(n.z,0.,-n.x)
			normal.append(n)
			tangent.append_array(PackedFloat32Array([t.x,t.y,t.z,1.]))
			uv.append(Vector2(u,v))
			# Keep the wrap joined in the center while the outer hem follows
			# each thigh. Core rings share the body torso blend and bones.
			var upper := smoothstep(1.13,1.20,y)
			var waist := smoothstep(1.036,1.12,y)*(1.-upper)
			var thigh := .62*(1.-smoothstep(.65,.94,y))*smoothstep(.025,.143,absf(x))
			var leg_index: int=bind["Thigh.L"] if x>0. else bind["Thigh.R"]
			bones.append_array(PackedInt32Array([bind.Hips,bind.Spine,bind.Chest,leg_index]))
			weights.append_array(PackedFloat32Array([maxf(0.,1.-upper-waist-thigh),waist,upper,thigh]))
	for row in range(PROFILE.size()-1):
		for i in SEGMENTS:
			var a := row*(SEGMENTS+1)+i
			var b := a+SEGMENTS+1
			indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=normal
	arrays[Mesh.ARRAY_TANGENT]=tangent
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for key in stage.morphs.body_keys:
		mesh.add_blend_shape(key)
	stage.morphs.add_targets(mesh,arrays,stage.morphs.body_keys,false)
	var fabric := ShaderMaterial.new()
	fabric.shader=FABRIC
	node=MeshInstance3D.new()
	node.name="BathTowel"
	body.get_parent().add_child(node)
	node.transform=body.transform
	node.skin=body.skin
	node.skeleton=body.skeleton
	node.mesh=mesh
	node.extra_cull_margin=.46
	node.material_override=fabric
	node.visible=false
	for i in stage.morphs.body_keys.size():
		node.set_blend_shape_value(i,body.get_blend_shape_value(i))
		stage.morphs.bindings.append([node,i,stage.morphs.body_keys[i]])

func apply(stage, covered: bool) -> void:
	if not covered:
		if is_instance_valid(node):
			node.visible=false
		return
	create(stage)
	node.visible=true
	# These are per-render flags, never changes to the saved outfit.
	for key in stage.parts:
		if key not in ["body","hair","mouth","Fingernails"]:
			stage.parts[key].visible=false
	stage.necklace.visible=false
	stage.bracelet.visible=false
	var skin: ShaderMaterial=stage.mats.body[0]
	for k in ["chunky","long_jeans","denim","satin_bottom","base_upper","base_lower","under_coat"]:
		skin.set_shader_parameter(k,false)
	for mat in [skin,stage.morphs.feet.material]:
		mat.set_shader_parameter("hosiery_mode",0)
