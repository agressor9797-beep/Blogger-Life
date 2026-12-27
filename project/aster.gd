extends RefCounted
const COLORS=[
 ["9b90c5","706298","2c2844","fff1d9","43385f"],
 ["e1bac1","ac7784","522e45","fff6e2","713f56"],
 ["aecfc8","618e93","153443","ede7c8","28515f"],
 ["3b3a46","292831","191820","d8c6a9","22212a"]]
var pieces=[]
const NAMES=["Лаванда","Роза","Мята","Графит"]
var shade=0
var fabric=ShaderMaterial.new()
func install(app):
 var body=app.parts.body
 fabric.shader=preload("res://aster.gdshader")
 fabric.set_shader_parameter("jersey",preload("res://data/fabric_pbr/loop_knit.png"))
 fabric.set_shader_parameter("rib",preload("res://data/fabric_pbr/cord_rib.png"))
 recolor(0)
 for key in ["AsterTop","AsterShort"]:
  var item=MeshInstance3D.new()
  item.name=key
  item.mesh=load("res://"+key+".res")
  body.get_parent().add_child(item)
  item.transform=body.transform
  item.skin=body.skin
  item.skeleton=body.skeleton
  item.extra_cull_margin=.52
  item.material_override=fabric
  item.visible=false
  pieces.append(item)
  for n in item.mesh.get_blend_shape_count():
   app.morphs.bindings.append([item,n,str(item.mesh.get_blend_shape_name(n))])
func recolor(i):
 shade=i%COLORS.size()
 var params=["main_dye","inset","contrast","line","band"]
 for k in params.size():fabric.set_shader_parameter(params[k],Color(COLORS[shade][k]))
func dress(app):
 app.state.aster_color=clampi(int(app.state.aster_color),0,3)
 recolor(app.state.aster_color)
 var show_aster:bool=not app.towel_visible and not app.ivory.selected(app)
 for part in pieces:part.visible=show_aster
 app.mats.body[0].set_shader_parameter("aster95",show_aster)
