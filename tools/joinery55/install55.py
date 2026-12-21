"""Install into an intact #54+ scene. Always point-insert, never replace shared files."""
from pathlib import Path
root=Path(__file__).resolve().parents[2]; pr=root/'project'
def ch(p,tag,anchors):
 s=p.read_text()
 if tag in s:return
 for before,after in anchors:
  assert s.count(before)==1,(p,before,s.count(before));s=s.replace(before,after)
 p.write_text(s)
ch(pr/'thirdperson_room.gd','_rug_instance55',[
 ('var _last_city_pose :=', '''var _rug_instance55: MeshInstance3D
var _rug_original55: Mesh
var _rug_jacquard55: Mesh
var _last_city_pose :='''),
 ('room.get_node("Rug").position = Vector3(.55,.00013,.32)','''room.get_node("Rug").position = Vector3(.55,.00013,.32)
	_rug_instance55=room.get_node("Rug") as MeshInstance3D
	_rug_original55=_rug_instance55.mesh
	var loom55: Node3D=preload("res://data/sunset55/loom55.glb").instantiate()
	_rug_jacquard55=(loom55.get_node("Weave55") as MeshInstance3D).mesh
	loom55.free()'''),
 ('\t_sunset54=clampf(weight,0.,1.)','''	_sunset54=clampf(weight,0.,1.)
	if _rug_instance55!=null:
		var rug55:=_rug_jacquard55 if _sunset54>=.5 else _rug_original55
		if _rug_instance55.mesh!=rug55: _rug_instance55.mesh=rug55'''),
 ('mat.set_shader_parameter("oak54",preload("res://data/atelier_room/oak54.png"))','''mat.set_shader_parameter("oak54",preload("res://data/atelier_room/oak54.png"))
			if mat==room_material or mat==_furniture51:
				mat.set_shader_parameter("kilim55",preload("res://data/sunset55/kilim55.png"))''')])
for nm in ['room_opaque51.gdshader','apartment46_finish.gdshader']:
 ch(pr/nm,'sampler2D kilim55',[
 ('uniform sampler2D grain :','uniform sampler2D kilim55 : source_color, repeat_disable, filter_linear_mipmap_anisotropic;\nuniform sampler2D grain :'),
 ('}else if(kind==3.){','''}else if(kind==55.){
		// Inlay, knotwork, natural yarn variation: one fully opaque surface.
		// No translucent shells and no depth fighting between the gold and blue threads.
		vec2 k_uv=(p.xz-vec2(-1.091,.202))/vec2(2.42,1.56);
		c=texture(kilim55,k_uv,atelier_texture_bias).rgb;
		rough=.96; SPECULAR=.15;
	}else if(kind==56.){
		c*=.97+.045*noise; rough=.97; SPECULAR=.14;
	}else if(kind==3.){'''),
 ('if(sunset54>.001){\n\t\tvec3 baked_emission=', '''if(sunset54>.001 && kind==7. && p.z>-.890 && p.z<-.765 && p.x>-.511 && p.x<-.024 && p.y>.672 && p.y<.945 && COLOR.r>COLOR.g*1.08){
		// Only the convex outer steam-bent oak backrest; pastel yarn on the inner pad stays separate.
		vec4 veneer=texture(oak54,vec2(p.y*1.25,p.x*1.04)+vec2(.045,.315),atelier_texture_bias);
		float grain55=clamp(.65+.76*veneer.r,.64,1.18);
		c=mix(c,c*vec3(1.22,1.13,.97)*grain55,sunset54);
		rough=mix(rough,.60,sunset54); SPECULAR=mix(SPECULAR,.24,sunset54);
	}
	if(sunset54>.001){
		vec3 baked_emission=''')])
