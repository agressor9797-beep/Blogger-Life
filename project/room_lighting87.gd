extends RefCounted
## Derive compatible shader variants from the SAME original surface source. Materials
## and their parameter resources/values persist across an A/B reversal. No
## duplicate .glb/textures, receiver splits, new passes or per-frame changes.
## Deliberately do not touch the vertex-lit plaster or any avatar shader.
## Use only for Compatibility and this exact zero-angular-size studio rig.
const BRDF:=preload("res://room_light87.gdshaderinc")
var materials:Array[ShaderMaterial]=[]
var original:Array[Shader]=[]
var optimized:Array[Shader]=[]
var active:=false
const UNHANDLED87:=["RIM","BACKLIGHT","CLEARCOAT","ANISOTROPY","NORMAL_MAP","LIGHT_VERTEX","sss_","diffuse_","specular_","shadow_to_opacity","vertex_lighting","unshaded","void light("]

func _supported87(source:String,verified:Dictionary)->bool:
	for token in UNHANDLED87:
		if source.contains(token):return false
	for ln in source.split("\n",false):
		var line:=str(ln).strip_edges()
		if not line.begins_with("#include "):continue
		var path:=line.get_slice('"',1)
		if not path.begins_with("res://") or not path.ends_with(".gdshaderinc"):return false
		if verified.has(path):
			if not verified[path]:return false
			continue
		var inc:=load(path) as ShaderInclude
		verified[path]=false
		if not inc or not _supported87(inc.code,verified):return false
		verified[path]=true
	return true

func configure(room:Node, mats:Array) -> void:
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":return
	for light in room.get_parent().get_parent().find_children("*","Light3D",true,false):
		if light is DirectionalLight3D and light.light_angular_distance>0.0:return
		if light is OmniLight3D and light.light_size>0.0:return
	var verified:Dictionary={}
	for item in mats:
		var mat:=item as ShaderMaterial
		var source:=mat.shader
		var code:=source.code
		# Listed programs have fragment() last and no custom light(). Reject a
		# changed program instead of silently modifying a different material.
		if code.count("void fragment()")!=1 or code.contains("void light(") or not code.strip_edges().ends_with("}"):continue
		if not _supported87(code,verified):continue
		var end:=code.rfind("}")
		code=code.substr(0,end)+"\n brdf_material87=vec3(0.16*SPECULAR*SPECULAR,ROUGHNESS*ROUGHNESS,max(dot(normalize(NORMAL),VIEW),0.0001)); dielectric89=clamp(50.0*brdf_material87.x,0.0,1.0);\n}\n"
		code=code.replace("void fragment()","varying float dielectric89; varying vec3 brdf_material87;\nvoid fragment()")
		var v:=Shader.new()
		v.code=code+"\n"+BRDF.code
		original.append(source);optimized.append(v);materials.append(mat)

func select(enabled:bool)->void:
	active=enabled and not materials.is_empty()
	for i in materials.size():materials[i].shader=optimized[i] if active else original[i]
