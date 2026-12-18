extends Node3D
var pivot=Node3D.new()
var camera=Camera3D.new()
var rig:Skeleton3D
var parts={}
var mats={}
var time=0.
var angle=-.12
var spin=-.12
var velocity=0.
var swing=0.
var target=1.79
var aim=.815
var shot=""
var state={"top":0,"bottom":0,"shoe":0,"hair":0,"skin":1,"eye":0,"color":0,"hue":0,"tips":1,"roots":55,"ombre":10,"length":65,"volume":40,"density":48,"waist":38,"hip":45,"shoulder":44,"height":52,"weight":38,"muscle":28,"face":45,"eyeSize":52,"lips":50,"nose":42,"chin":45,"chain":true,"glasses":false,"band":true,"watch":true,"name":"Алиса","quality":1}
var colors=["19151f","f6ecda","9d9a98","966c57","7d4835","732933","e0a1ae","b9a2c6","96bdd4","757e64"]
var hairs=["241e2a","522d29","964b35","de8740","efc88e","eae0e3","ba5a79","524797"]
var tones=["fff6ec","ffe3cf","f5c2a0","d79773","ab6c4b","73422d"]
var eyes=["784025","b17438","528365","4d739a"]
var tops=["silk","top10","top1","top2","top0","top10"]
var bottoms=["shorts","pants1","pants0","pants2"]
var cuts=["hair16","hair1","hair0","hair2","hair3"]
var shoes=["shoe2","shoe0","shoe1"]
var necklace=preload("res://jewelry.gd").new()
var bracelet=preload("res://jewelry.gd").new()
var panel
func _ready():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("capture="):shot=arg.trim_prefix("capture=")
 if shot=="" and FileAccess.file_exists("user://look.json"):
  var data=JSON.parse_string(FileAccess.get_file_as_string("user://look.json"))
  if data is Dictionary:
   for k in state:
    if data.has(k):state[k]=type_convert(data[k],typeof(state[k]))
 add_child(pivot)
 pivot.position.y=.018
 for file in ["female","f-hair16","f-top10","shorts","silk"]:
  var model=load("res://data/"+file+".glb").instantiate()
  pivot.add_child(model)
  if !rig:rig=model.get_node("Skeleton3D")
  for m in model.find_children("*","MeshInstance3D"):
   var key=str(m.name)
   if m.get_parent()!=rig:
    m.reparent(rig,false)
    m.skeleton=".."
   parts[key]=m
   m.visible=false
   m.extra_cull_margin=.45
   var old=m.mesh.surface_get_material(0)
   if key in ["brows","lashes","glass"]:
    old.albedo_color=Color("4b3131") if key=="brows" else Color("221e29")
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    old.cull_mode=BaseMaterial3D.CULL_DISABLED
    old.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    old.albedo_color.a=.57 if key=="lashes" else .91
    old.render_priority=1
    continue
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://look.gdshader")
   mats[key]=mat
   m.material_override=mat
   mat.set_shader_parameter("tex",load("res://data/shoe2-hd.webp") if key=="shoe2" else old.albedo_texture)
   var path="res://data/"+{"skin":"f-skin","silk":"top1","shorts":"pants2"}.get(key,key)+"-pbr.webp"
   if ResourceLoader.exists(path):mat.set_shader_parameter("relief",load(path))
   var kind={"skin":0,"hair16":1,"silk":2,"shorts":3,"eyes":4}.get(key,5 if key in shoes else 6 if key in tops else 7 if key in bottoms else 8)
   mat.set_shader_parameter("kind",kind)
  if file!="female":model.queue_free()
 necklace.chain(rig)
 bracelet.cuff(rig)
 lighting()
 if shot!="catalog":podium()
 add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=target
 camera.position=Vector3(0,aim+.79,6.)
 camera.rotation.x=-.131
 apply()
 if shot!="catalog":
  panel=preload("res://editor.gd").new()
  add_child(panel)
  panel.build(self)
 if shot=="catalog":catalog()
 elif shot.ends_with("/film"):film(shot)
 elif shot!="":capture()
func lighting():
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("26434b")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff3f6")
 env.ambient_light_energy=.52
 camera.environment=env
 for p in [[Vector3(-3,4,5),Color("ffead5"),1.03],[Vector3(4,1,3),Color("cbe4ff"),.48],[Vector3(3,3,-4),Color("a3e6ee"),1.55],[Vector3(-2,1,-3),Color("ffc597"),.88]]:
  var l=DirectionalLight3D.new()
  add_child(l)
  l.position=p[0]
  l.look_at(Vector3.ZERO)
  l.light_color=p[1]
  l.light_energy=p[2]*.375
  l.shadow_enabled=p[2]==1.03
  l.directional_shadow_max_distance=9.
  l.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  l.shadow_bias=.02
  l.shadow_normal_bias=.83
func apply():
 var top=tops[state.top]
 necklace.visible=shot!="catalog" and state.chain and state.top==0
 bracelet.visible=shot!="catalog" and state.watch
 get_viewport().msaa_3d=[0,1,2][state.quality]
 get_viewport().scaling_3d_scale=[.72,.92,1.][state.quality] if shot=="" else 1.
 Engine.max_fps=60 if state.quality==2 else 30
 var bottom=bottoms[state.bottom]
 for k in parts:
  parts[k].visible=k in ["skin","eyes","brows","lashes",top,bottom,cuts[state.hair],shoes[state.shoe]] or (k=="glass" and state.glasses)
  if !parts[k].visible:continue
  for id in ["weight","muscle","eyeSize","lips","face","chin","nose"]:
   morph(k,id,(state[id]-{"weight":38,"muscle":28}.get(id,50))*.005)
  if !mats.has(k):continue
  var mat=mats[k]
  var col=tones[state.skin] if k=="skin" else hairs[state.hue] if k in cuts else eyes[state.eye] if k=="eyes" else colors[state.color]
  mat.set_shader_parameter("dye",Color(col))
  mat.set_shader_parameter("outfit",[0,3,2,4,5,6][state.top])
  mat.set_shader_parameter("bottom",int(state.bottom in [1,2]))
  mat.set_shader_parameter("tips",Color(hairs[state.tips]))
  mat.set_shader_parameter("locks",Vector4(state.length*.01,state.volume*.01,state.density*.01,0))
  mat.set_shader_parameter("bulk",[.0,.014,.006,.034,.017,.014][state.top]+(state.weight-38)*.00035)
  mat.set_shader_parameter("band",state.band)
  mat.set_shader_parameter("detail",state.quality>0)
  for id in ["roots","ombre"]:mat.set_shader_parameter(id,state[id]*.01)
  for id in ["waist","hip","shoulder"]:mat.set_shader_parameter(id,(state[id]-50)*.002)
 pivot.scale.y=.99+(state.height-52)*.00085
func morph(k,id,value):
 var i=parts[k].find_blend_shape_by_name(id)
 if i>=0:parts[k].set_blend_shape_value(i,value)
func bone(k):return rig.find_bone(k)
func rotate_joint(k,x,y,z):rig.set_bone_pose_rotation(bone(k),Quaternion(Vector3.RIGHT,x)*Quaternion(Vector3.UP,y)*Quaternion(Vector3.BACK,z))
func hip_pose():
 var a=bone("upperarm_r")
 var b=bone("lowerarm_r")
 var c=bone("hand_r")
 var u=rig.get_bone_rest(b).origin
 var v=rig.get_bone_rest(c).origin
 var extra=[.0,.055,.016,.081,.035,.055][state.top]
 var dst=Vector3(-.026-extra*.64,-.273+.005*sin(time*2),.105+extra*1.17)
 var n=dst.normalized()
 var along=(dst.length_squared()+u.length_squared()-v.length_squared())/(2*dst.length())
 var elbow=n*along+Vector3(-.95,-.57,-.3).slide(n).normalized()*sqrt(max(0.,u.length_squared()-along*along))
 var q=Quaternion(u.normalized(),elbow.normalized())
 var r=Quaternion(v.normalized(),q.inverse()*(dst-elbow).normalized())
 rig.set_bone_pose_rotation(a,q)
 rig.set_bone_pose_rotation(b,r)
 rig.set_bone_pose_rotation(c,Quaternion(rig.get_bone_rest(bone("middle_01_r")).origin.normalized(),(q*r).inverse()*Vector3(.71,-.56,.47).normalized()))
func animate(dt):
 time+=dt
 var t=time
 var breath=sin(t*2.15)
 var move=sin(t*1.32)
 var delta=angle-spin
 spin+=delta*(1.-exp(-10.*dt))
 velocity+=(-swing*52.-velocity*8.-clamp(delta,-1.,1.)*.95)*dt
 swing=clamp(swing+velocity*dt,-.031,.031)
 mats.hair16.set_shader_parameter("sway",swing+.002*sin(t*1.8))
 mats.eyes.set_shader_parameter("gaze",.013*sin(floor(t*.87)*8.)+.002*move)
 pivot.rotation.y=spin
 var lean=.063+.012*move
 var pelvis=bone("pelvis")
 var pos=rig.get_bone_rest(pelvis).origin
 pos.x=lean
 rig.set_bone_pose_position(pelvis,pos)
 rotate_joint("spine_01",0,0,.032)
 rotate_joint("spine_03",.013*breath,.043*move,.012*breath)
 rotate_joint("head",.016+.032*move,-.09*sin(t*.89),.044*sin(t*1.42))
 for s in [-1,1]:
  var side="_l" if s==1 else "_r"
  rotate_joint("upperarm"+side,.33+.036*move,.01,-s*(.453+.02*breath))
  rotate_joint("lowerarm"+side,.142+.022*breath,.09*s,-.02*s)
  rotate_joint("hand"+side,.23,-s*.245,-s*.06)
  for digit in ["index","middle","ring","pinky"]:
   for j in range(1,4):rotate_joint(digit+"_0"+str(j)+side,0,0,-s*(.13+.034*j+.018*move))
  var z=(-.112 if s==1 else .033)-lean/.77
  rotate_joint("thigh"+side,0,0,z)
  rotate_joint("foot"+side,0,s*.105,-z)
 hip_pose()
 var blink=pow(max(0.,1.-abs(fmod(t+1.,3.23)-2.)/.152),1.25)
 for k in ["skin","brows","lashes"]:
  morph(k,"blink",blink)
  morph(k,"brow",.11+.065*breath)
 morph("skin","smile",.27+.2*sin(t*1.64))
 camera.size=lerpf(camera.size,target,1.-exp(-10.*dt))
 camera.position.y=lerpf(camera.position.y,aim+.79,1.-exp(-10.*dt))
 camera.position.x=.21*camera.size*1280./720.
func _process(dt):
 if shot=="":animate(min(dt,.045))
func capture():
 for view in ["full","face","side","back","jacket","tee","hood","knit","jeans","hair","body","eyes","accessories"]:
  if view in ["jacket","tee","hood","knit","jeans","hair","body","eyes","accessories"]:
   angle=-.23
   spin=angle
   if view in ["jacket","tee","hood","knit","jeans"]:
    panel.choose("top",["","jacket","tee","hood","knit","jeans"].find(view))
   elif view=="hair":
    panel.choose("top",0)
    panel.navigate(2)
   elif view=="body":
    panel.navigate(3)
    panel.choose("weight",80)
   elif view=="eyes":
    panel.navigate(1)
    panel.choose("glasses",true)
   else:
    panel.navigate(4)
    panel.navigate(3,true)
   camera.size=target
   camera.position.y=aim+.79
  elif view=="full":pass
  elif view=="face":
   panel.navigate(1)
   camera.size=.55
   target=.55
   aim=1.448
   camera.position.y=aim+.79
  elif view!="full":
   panel.navigate(4)
   spin=-PI*.5 if view=="side" else PI
   angle=spin
   camera.size=1.79
   target=1.79
   aim=.815
   camera.position.y=aim+.79
  animate(.03)
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(shot+"/"+view+".png")
 get_tree().quit()

func podium():
 var bg=MeshInstance3D.new()
 bg.mesh=QuadMesh.new()
 bg.mesh.size=Vector2(12.,8.)
 bg.position.z=-10.
 bg.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 camera.add_child(bg)
 bg.material_override=ShaderMaterial.new()
 bg.material_override.shader=preload("res://bg.gdshader")
 var foot=MeshInstance3D.new()
 foot.mesh=CylinderMesh.new()
 foot.mesh.height=.047
 foot.mesh.top_radius=.376
 foot.mesh.bottom_radius=.369
 foot.position.y=-.024
 foot.material_override=StandardMaterial3D.new()
 foot.material_override.albedo_color=Color("213039")
 add_child(foot)
 var light=MeshInstance3D.new()
 light.mesh=PlaneMesh.new()
 light.mesh.size=Vector2(1.24,1.24)
 light.material_override=ShaderMaterial.new()
 light.material_override.shader=preload("res://plinth.gdshader")
 add_child(light)

func catalog():
 get_viewport().transparent_bg=true
 camera.position=Vector3(0,1.1,5)
 camera.rotation.x=0.
 pivot.rotation.y=-.19
 for category in ["top","bottom","shoe","hair"]:
  var options={"top":tops,"bottom":bottoms,"shoe":shoes,"hair":cuts}[category]
  for i in options.size():
   state[category]=i
   state.color=[0,0,1,0,1,8][i]
   apply()
   var key=options[i]
   for k in parts:parts[k].visible=k==key
   var box=parts[key].mesh.get_aabb()
   camera.size=max(box.size.x*.925,box.size.y)*1.12
   camera.position.y=box.get_center().y+.018
   pivot.rotation.y=-.43 if category=="shoe" else -.12
   await RenderingServer.frame_post_draw
   var img=get_viewport().get_texture().get_image()
   img=img.get_region(Rect2i((img.get_width()-img.get_height())/2,0,img.get_height(),img.get_height()))
   img.resize(240,240,Image.INTERPOLATE_LANCZOS)
   img.save_webp("res://thumbs/"+category+str(i)+".webp",true,.94)
 get_tree().quit()

func film(path):
 for i in range(144):
  var t=i/18.
  if i==18:panel.navigate(1)
  if i==57:panel.navigate(2)
  if i==75:panel.navigate(4)
  angle=-.12+.32*sin(t*1.6)+TAU*smoothstep(4.05,7.44,t)
  animate(1./18.)
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_jpg(path+"/%04d.jpg"%i,.97)
 get_tree().quit()
