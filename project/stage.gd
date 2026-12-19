extends Node3D
var pivot=Node3D.new()
var camera=Camera3D.new()
var rig:Skeleton3D
var parts={}
var mats={}
var time=0.
var hem=preload("res://hem_motion.gd").new()
var skirt_materials=[]
var angle=-.12
var spin=-.12
var styles=preload("res://hairstyles.gd").new()
var hair_motion=preload("res://hair_motion.gd").new()
var target=1.91
var aim=.865
var shot=""
var expression=preload("res://expression.gd").new()
var state={"top":0,"bottom":0,"shoe":0,"trouser":0,"trainer":0,"hair":0,"skin":0,"eye":0,"color":0,"hue":0,"tips":1,"roots":0,"ombre":0,"length":65,"volume":40,"density":48,"waist":38,"hip":45,"shoulder":44,"height":52,"weight":38,"muscle":28,"face":45,"eyeSize":52,"lips":50,"nose":42,"chin":45,"chain":false,"glasses":false,"band":false,"watch":false,"name":"Алиса","quality":1}
var colors=["ffffff","19151f","f6ecda","9d9a98","966c57","7d4835","732933","e0a1ae","b9a2c6","96bdd4","757e64"]
var hairs=["ffffff","241e2a","522d29","964b35","de8740","efc88e","eae0e3","ba5a79","524797"]
var tones=["ffffff","ffe3cf","f5c2a0","d79773","ab6c4b","73422d"]
var eyes=["ffffff","b17438","528365","4d739a"]
var necklace=preload("res://jewelry.gd").new()
var bracelet=preload("res://jewelry.gd").new()
var panel
var morphs=preload("res://morphs.gd").new()
func _ready():
 state.merge({"vest":0,"denims":0,"foot":0,"rider":false,"belt":false,"satin_top":false,"satin_bottom":false,"linen":1,"leather":0,"strap":0})
 morphs.setup(state)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("capture="):shot=arg.trim_prefix("capture=")
 if shot=="" and FileAccess.file_exists("user://one-look.json"):
  var data=JSON.parse_string(FileAccess.get_file_as_string("user://one-look.json"))
  if data is Dictionary:
   for k in state:
    if data.has(k):state[k]=type_convert(data[k],typeof(state[k]))
 add_child(pivot)
 pivot.position.y=.018
 var model=preload("res://data/one.glb").instantiate()
 pivot.add_child(model)
 rig=model.find_child("Skeleton3D",true,false)
 for m in model.find_children("*","MeshInstance3D",true,false):
  var key=str(m.name)
  parts[key]=m
  if key=="mouth":continue
  mats[key]=[]
  m.extra_cull_margin=.5
  for i in m.mesh.get_surface_count():
   var old=m.mesh.surface_get_material(i)
   var mat=ShaderMaterial.new()
   if key=="hair":
    m.set_surface_override_material(i,mat)
    mats[key].append(mat)
    continue
   mat.shader=preload("res://one.gdshader")
   mat.set_shader_parameter("tex",old.albedo_texture)
   mat.set_shader_parameter("norm",old.normal_texture)
   mat.set_shader_parameter("roughmap",old.roughness_texture)
   mat.set_shader_parameter("kind",["body","hair","shirt","shorts","sneakers"].find(key))
   m.set_surface_override_material(i,mat)
   mats[key].append(mat)
 morphs.install(parts,mats,expression)
 install_kit()
 install_shell("Contour",preload("res://contour.gdshader"))
 install_shell("Satin",preload("res://satin.gdshader"))
 styles.install(parts.hair)
 hair_motion.install(rig,mats.hair[0])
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
 if shot!="":capture()
var key_light:DirectionalLight3D
func lighting():
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("26434b")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e4ecff")
 env.ambient_light_energy=.52
 camera.environment=env
 for p in [[Vector3(-3,2.6,5),Color("ffeada"),1.03],[Vector3(4,1,3),Color("cbe4ff"),.48],[Vector3(3,3,-4),Color("adeee6"),1.27],[Vector3(-2,1,-3),Color("ffc597"),.88]]:
  var l=DirectionalLight3D.new()
  add_child(l)
  l.position=p[0]
  l.look_at(Vector3.ZERO)
  l.light_color=p[1]
  l.light_energy=p[2]*.375
  l.shadow_enabled=p[2]==1.03
  if l.shadow_enabled:key_light=l
  l.directional_shadow_max_distance=9.
  l.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  l.shadow_blur=2.1
  l.shadow_bias=.015
  l.shadow_normal_bias=.48
func apply():
 morphs.apply(state,rig)
 dress()
 state.hair=clampi(state.hair,0,4)
 styles.select(state.hair)
 hair_motion.configure(state)
 get_viewport().msaa_3d=[0,1,2][state.quality]
 get_viewport().scaling_3d_scale=[.75,.95,1.][state.quality]
 key_light.shadow_enabled=state.quality>0
 Engine.max_fps=60 if state.quality==2 else 30
 # The chain is modelled in body space before its chest attachment.
 necklace.scale=Vector3(1.+.001*(state.shoulder-44),1.,1.+.0014*(state.weight-38)+.0023*(state.chest-50))
 necklace.visible=state.chain
 bracelet.visible=state.watch
 pivot.scale.y=1.+(state.height-52)*.0016
 var tint={"body":tones[state.skin],"hair":hairs[state.hue],"shirt":colors[state.color],"shorts":colors[state.trouser],"sneakers":colors[state.trainer]}
 for key in mats:
  for mat in mats[key]:
   mat.set_shader_parameter("tint",Color(tint[key]))
   mat.set_shader_parameter("iris",Color(eyes[state.eye]))
   mat.set_shader_parameter("tips",Color(hairs[state.tips]))
   mat.set_shader_parameter("locks",Vector4((state.volume-40)*.0012,(65-state.length)*.002,state.roots*.007,state.ombre*.01))
   mat.set_shader_parameter("density",(state.density-48)*.002)
var joints={}
func pose(key,axis,theta):
 if not joints.has(key):
  var id=rig.find_bone(key)
  var local=rig.get_bone_global_rest(id).basis.inverse()*axis
  joints[key]=[id,rig.get_bone_rest(id).basis.get_rotation_quaternion(),local.normalized()]
 var joint=joints[key]
 rig.set_bone_pose_rotation(joint[0],joint[1]*Quaternion(joint[2],theta))

# Rotate both legs about their ankles while the pelvis shifts sideways.
func stance(t,breath,move):
 # Keep hands outside wide silhouettes without changing the default stance.
 var clearance=.080*smoothstep(45.,100.,state.hip)+.048*smoothstep(38.,100.,state.weight)
 if state.denims==4:
  clearance=clearance*1.18+.032
 elif state.denims==1:
  clearance+=.018
 clearance+=.025*smoothstep(50.,100.,state.arms)
 var shift=sin(.68*t+.24*sin(.37*t))
 var lean=.021*shift+.005*sin(1.13*t)
 var turn=.045*sin(.49*t+.3)
 var hips=rig.find_bone("Hips")
 # The rest knee is 17 mm in front of the ankle. Account for it
 # when shortening the chain, otherwise the sole floats during flexion.
 var flex=.041+.021*sin(t*1.06)
 var shin=Basis(Vector3.RIGHT,flex)
 var chain=Vector3(0,-.430,.017)+shin*Vector3(0,-.390,-.017)
 var align_leg=Basis(Vector3.RIGHT,atan2(chain.z,-chain.y))
 var thigh_basis=Basis(Vector3.BACK,lean)*align_leg
 var offset=Vector3.DOWN*.82-thigh_basis*chain*morphs.leg_scale
 rig.set_bone_pose_position(hips,rig.get_bone_rest(hips).origin+offset)
 pose("Spine",Vector3.BACK,-.58*lean)
 pose("Neck",Vector3.BACK,.35*lean)
 for signum in [-1,1]:
  var side=".L" if signum==1 else ".R"
  var thigh=rig.find_bone("Thigh"+side)
  apply_joint_rotation(thigh,thigh_basis)
  pose("Shin"+side,Vector3.RIGHT,flex)
  pose("Knee"+side,Vector3.RIGHT,.5*flex)
  apply_joint_rotation(rig.find_bone("Foot"+side),(thigh_basis*shin).inverse())
  pose("Shoulder"+side,Vector3.BACK,signum*.012*breath-.012*shift)
  pose("UpperArm"+side,Vector3.BACK,-signum*(1.268-clearance+.014*breath)-.42*lean+turn*.28)
  var bend=-signum*(.31+.045*move+signum*(.05+.034*shift))
  var hinge=Vector3(0,1,.23)
  pose("LowerArm"+side,hinge,bend)
  pose("Elbow"+side,hinge,bend*.5)
  pose("Hand"+side,Vector3.BACK,-signum*(.075+.03*move))
  var curl=.155+.038*sin(1.53*t+signum)
  for finger in ["Thumb","Index","Middle","Ring","Little"]:
   var amount=curl*(.5 if finger=="Thumb" else 1.)
   for segment in 3:
    pose(finger+str(segment+1)+side,Vector3.BACK,-signum*amount*[.8,1.,.58][segment])
   curl+=.029

func apply_joint_rotation(id,world_delta):
 var frame=rig.get_bone_global_rest(id).basis
 var local=frame.inverse()*world_delta*frame
 rig.set_bone_pose_rotation(id,(rig.get_bone_rest(id).basis*local).get_rotation_quaternion())

func animate(dt):
 time+=dt
 var t=time
 var breath=sin(t*2.15)
 var move=sin(t*1.32)
 var delta=angle-spin
 spin+=delta*(1.-exp(-10.*dt))
 pivot.rotation.y=spin
 stance(t,breath,move)
 expression.update(dt)
 pose("Jaw",Vector3.RIGHT,.017*expression.weights.x+.122*expression.mouth_open)
 var head=rig.find_bone("Head")
 var nod=.021*sin(t*1.26)+.046*expression.weights.y-.03*expression.weights.z
 var yaw=.046*sin(t*.83)+expression.gaze.x*.006
 apply_joint_rotation(head,Basis.from_euler(Vector3(nod,yaw,.022*sin(t*.71)+.04*expression.weights.w)))
 pose("Chest",Vector3.RIGHT,.008*breath)
 var chest=rig.find_bone("Chest")
 rig.set_bone_pose_rotation(chest,rig.get_bone_pose_rotation(chest)*Quaternion(Vector3.UP,.034*sin(.49*t+.3)))
 var motion=hem.step(dt,spin,sin(.68*t+.24*sin(.37*t)),parts.Muse.visible)
 if parts.Muse.visible:
  for mat in skirt_materials:mat.set_shader_parameter("hem_motion",motion)
 hair_motion.update(rig,spin,dt)
 var extra=(1.74+morphs.rise)*pivot.scale.y-1.74
 var wide=smoothstep(1.1,1.8,target)
 camera.size=lerpf(camera.size,target+wide*(.16+max(0.,extra)*1.13),1.-exp(-10.*dt))
 camera.position.y=lerpf(camera.position.y,aim+.79-.072*wide+extra*(1.-.55*wide),1.-exp(-10.*dt))
 camera.position.x=.21*camera.size*1280./720.
func _process(dt):
 if shot=="":animate(min(dt,.045))
func capture():
 for view in ["full","face","back"]:
  panel.navigate(1 if view=="face" else 4)
  angle=PI if view=="back" else -.12
  spin=angle
  animate(1.)
  await RenderingServer.frame_post_draw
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


var swatches=[]
func install_kit():
 var kit=preload("res://data/kit.glb").instantiate()
 for node in kit.find_children("*","MeshInstance3D",true,false):
  var key=str(node.name)
  node.owner=null
  node.get_parent().remove_child(node)
  rig.add_child(node)
  node.skeleton=NodePath("..")
  parts[key]=node
  var src=node.mesh
  var mesh=ArrayMesh.new()
  mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  for param in morphs.body_keys:mesh.add_blend_shape(param)
  for i in src.get_surface_count():
   var arrays=src.surface_get_arrays(i)
   if key in ["Muse","Haze","Jeans","Cloud","Rider"]:
    var rest=PackedVector2Array()
    for point in arrays[Mesh.ARRAY_VERTEX]:rest.append(Vector2(point.x,point.y))
    arrays[Mesh.ARRAY_TEX_UV2]=rest
   morphs.add_targets(mesh,arrays,morphs.body_keys,false,null,false,key=="Cloud")
   var old=src.surface_get_material(i)
   var label=old.resource_name
   if label.begins_with("02"):old.albedo_color=Color("81a5c9")
   var metal=label in ["Brushed nickel","Champagne"]
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://cloth.gdshader")
   var style={"Muse":1,"Haze":2,"Jeans":3,"Cloud":2,"Rider":4}.get(key,0)
   mat.set_shader_parameter("cut",style)
   if key=="Muse":skirt_materials.append(mat)
   mat.set_shader_parameter("textile",7 if key=="Cloud" else 5 if label=="Blue canvas" else 6 if label=="Modal rib" else 4 if label=="Stretch denim" else 1 if label.begins_with("02") else (2 if label.begins_with("03") else (3 if key=="Noir" else 0)))
   var fabric="cotton_jersey"
   if label.begins_with("02") or label=="Stretch denim":fabric="denim_fabric"
   if label.begins_with("03") or label.begins_with("04") or label in ["Suede","Porcelain leather"]:fabric="brown_leather"
   mat.set_shader_parameter("surface_kind",["cotton_jersey","denim_fabric","brown_leather"].find(fabric))
   for pair in [["base_map","Diffuse"],["pbr_normal","nor_gl"],["arm_map","arm"]]:
    mat.set_shader_parameter(pair[0],load("res://data/"+fabric+"_"+pair[1]+".png"))
   mat.set_shader_parameter("fiber",preload("res://data/fiber.png"))
   mat.set_shader_parameter("dye",old.albedo_color)
   mat.set_shader_parameter("metal",.82 if metal else .0)
   mat.set_shader_parameter("finish",.28 if metal else (.46 if key in ["Rider","Jade"] else .72))
   mesh.surface_set_material(i,mat)
   if i==0 or (key=="Stride" and label=="Porcelain leather"):swatches.append([mat,old.albedo_color,{"Haze":"color","Muse":"trouser","Stride":"trainer","Noir":"color","Rider":"leather","Jade":"strap","Iris":"linen","Luna":"linen","Cloud":"color","Jeans":"trouser","Court":"trainer","Riviera":"trouser"}[key]])
  node.mesh=mesh
  for i in morphs.body_keys.size():morphs.bindings.append([node,i,morphs.body_keys[i]])
 kit.free()

func dress():
 # Saves and undo snapshots can bypass editor.choose().
 for slot in ["vest","denims","foot"]:
  if state[slot] < 0 or state[slot] > (5 if slot=="denims" else 4):state[slot]=0
 if state.vest in [3,4]:state.rider=false
 parts.Haze.visible=state.vest==4
 parts.Muse.visible=state.denims==4
 parts.Contour.visible=state.denims==5
 parts.Contour.material_override.set_shader_parameter("dye",Color("493953") if state.trouser==0 else Color(colors[state.trouser]))
 parts.Stride.visible=state.foot==4
 mats.body[0].set_shader_parameter("chunky",state.foot==4)
 parts.Cloud.visible=state.vest==3
 parts.Jeans.visible=state.denims==3
 parts.Court.visible=state.foot==3
 var bra=state.vest==0 and state.satin_top
 var high_cut=state.denims==0 and state.satin_bottom
 mats.body[0].set_shader_parameter("satin_bottom",high_cut)
 parts.Satin.visible=bra or high_cut
 var satin=parts.Satin.material_override
 satin.set_shader_parameter("bra",bra)
 satin.set_shader_parameter("high_cut",high_cut)
 satin.set_shader_parameter("dye",Color(colors[state.linen]))
 parts.Luna.visible=state.vest==0 and not bra
 parts.Iris.visible=state.denims in [0,4] and not high_cut
 mats.body[0].set_shader_parameter("long_jeans",state.denims==3)
 parts.shirt.visible=state.vest==2
 parts.shorts.visible=state.denims==2
 parts.sneakers.visible=state.foot in [1,2,3]
 parts.Noir.visible=state.vest==1
 parts.Riviera.visible=state.denims==1
 parts.Rider.visible=state.rider
 parts.Jade.visible=state.belt
 mats.body[0].set_shader_parameter("denim",state.denims==1)
 for mat in [mats.body[0],mats.shirt[0]]:mat.set_shader_parameter("under_coat",state.rider)
 mats.body[0].set_shader_parameter("base_upper",parts.Luna.visible)
 mats.body[0].set_shader_parameter("base_lower",parts.Iris.visible)
 for mat in mats.sneakers:mat.set_shader_parameter("ivory",state.foot in [1,3])
 for mat in mats.sneakers:mat.set_shader_parameter("court",state.foot==3 and state.trainer==0)
 for entry in swatches:
  var index=state[entry[2]]
  entry[0].set_shader_parameter("dye",entry[1] if index==0 else Color(colors[index]))

func install_shell(key,shader):
 var body=parts.body
 var item=MeshInstance3D.new()
 item.name=key
 body.get_parent().add_child(item)
 item.transform=body.transform
 item.skin=body.skin
 item.skeleton=body.skeleton
 item.mesh=body.mesh
 var mat=ShaderMaterial.new()
 mat.shader=shader
 mat.set_shader_parameter("knit",preload("res://data/fiber.png"))
 item.material_override=mat
 parts[key]=item
 for i in morphs.body_keys.size():
  morphs.bindings.append([item,i,morphs.body_keys[i]])
