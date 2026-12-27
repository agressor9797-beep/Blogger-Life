extends Node3D
var pivot=Node3D.new()
var disc:MeshInstance3D
var camera=Camera3D.new()
var rig:Skeleton3D
var parts={}
var mats={}
var time=0.
var living=preload("res://living.gd").new()
var hem=preload("res://hem_motion.gd").new()
var knit84=preload("res://knit84.gd").new()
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
const HOSIERY_COLORS=["332e39","694f43","3c4a60"]
var hairs=["ffffff","241e2a","522d29","964b35","de8740","efc88e","eae0e3","ba5a79","524797"]
var tones=["ffffff","ffe3cf","f5c2a0","d79773","ab6c4b","73422d"]
var eyes=["ffffff","b17438","528365","4d739a"]
var necklace=preload("res://jewelry.gd").new()
var bracelet=preload("res://jewelry.gd").new()
var panel
var career_game: Node
var roam # primary apartment controller; editor remains independent
# Diagnostics #50 are temporary runtime masks; no normal or saved default changes.
var diagnostic_no_character50:=false
var diagnostic_no_hair50:=false
var diagnostic_no_ik50:=false
var diagnostic_no_morph_writes50:=false
var graphics=preload("res://graphics49.gd").new()
var morphs=preload("res://morphs.gd").new()
var garment_clearance=preload("res://garment_clearance.gd").new()
var kittydreams=preload("res://kitty_dreams.gd").new()
var pinkcozy=preload("res://pinkcozy.gd").new()
var rehearsal62=preload("res://rehearsal62.gd").new()
var batch=preload("res://batch_assets.gd").new()
var _bath_towel=preload("res://career/bath_towel.gd").new()
var towel_visible:=false
const WardrobeMigration=preload("res://career/wardrobe_migration61.gd")
var neck85:int
var head85:int
var chest85:int
var hips85:int
func _ready():
 # Keep the ProjectSettings name for old user:// saves, not as the visible title.
 get_window().title="Blogger Life Atelier"
 batch.defaults(state)
 state.merge({"kittydreams":false,"pinkcozy":false,"rehearsal62":false,"vest":0,"denims":0,"foot":0,"rider":false,"belt":false,"satin_top":false,"satin_bottom":false,"linen":1,"leather":0,"strap":0,"hosiery":0,"hosiery_color":0})
 morphs.setup(state)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("capture="):shot=arg.trim_prefix("capture=")
 if shot=="" and FileAccess.file_exists("user://one-look.json"):
  var data=JSON.parse_string(FileAccess.get_file_as_string("user://one-look.json"))
  if data is Dictionary:
   WardrobeMigration.clean_wear(data)
   for k in state:
    if data.has(k):state[k]=type_convert(data[k],typeof(state[k]))
 add_child(pivot)
 # One's authored materials/parts keep their own references; the source
 # PackedScene need not stay resident after its meshes are fitted.
 var model=load("res://data/one.glb").instantiate()
 pivot.add_child(model)
 rig=model.find_child("Skeleton3D",true,false)
 rig.rest_updated.connect(_invalidate_pose_frames86)
 neck85=rig.find_bone("Neck")
 head85=rig.find_bone("Head")
 chest85=rig.find_bone("Chest")
 hips85=rig.find_bone("Hips")
 for m in model.find_children("*","MeshInstance3D",true,false):
  var key=str(m.name)
  parts[key]=m
  if key=="Fingernails":
   m.material_override=m.mesh.surface_get_material(0).duplicate()
   continue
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
   if key=="body":mat.set_shader_parameter("dermis",preload("res://data/studio/dermal_detail.png"))
   mat.set_shader_parameter("tex",old.albedo_texture)
   mat.set_shader_parameter("norm",old.normal_texture)
   mat.set_shader_parameter("roughmap",old.roughness_texture)
   mat.set_shader_parameter("kind",["body","hair","shirt","shorts","sneakers"].find(key))
   m.set_surface_override_material(i,mat)
   mats[key].append(mat)
 morphs.install(parts,mats,expression)
 install_kit()
 batch.install(self)
 install_shell("Contour",preload("res://contour.gdshader"))
 preload("res://sewn_linen.gd").install(self)
 styles.install(parts.hair)
 hair_motion.install(rig,mats.hair[0])
 necklace.chain(rig)
 bracelet.cuff(rig)
 rig.add_child(living.device)
 lighting()
 graphics.name="GraphicsSettings"
 add_child(graphics)
 graphics.setup(self,state.quality)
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
  if shot=="" and "--legacy55" not in OS.get_cmdline_user_args():
   career_game=load("res://career/game.gd").new()
   add_child(career_game)
   career_game.setup(self)
  panel.build(self)
  if is_instance_valid(career_game):career_game.boot()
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
  l.shadow_bias=.080
  l.shadow_normal_bias=1.35
func visible_footwear() -> int:
 if kittydreams.is_active(self):return 5
 if towel_visible or state.get("pinkcozy",false):return 0 # Footed tights, not a shoe: use the existing bare sole calibration.
 if state.get("rehearsal62",false):return 2
 return int(state.foot)

func set_towel_mode(covered: bool) -> void:
 if towel_visible==covered:return
 towel_visible=covered
 apply()

func apply():
 # Fitting-room snapshots may duplicate the current material before the next draw.
 hair_motion.publish_guides86()
 hem.publish89(self)
 knit84.publish89()
 kittydreams.prepare(self)
 morphs.apply(state,rig)
 dress()
 batch.dress(self)
 preload("res://sewn_linen.gd").layers(self)
 state.hair=clampi(state.hair,0,4)
 styles.select(state.hair)
 hair_motion.configure(state,bool(state.get("pinkcozy",false)) and not kittydreams.is_active(self) and not towel_visible)
 # The chain is modelled in body space before its chest attachment.
 necklace.scale=Vector3(1.+.001*(state.shoulder-44),1.,1.+.0014*(state.weight-38)+.0023*(state.chest-50))
 necklace.visible=state.chain
 bracelet.visible=state.watch
 pivot.scale.y=1.+(state.height-52)*.0016
 pivot.position.y=SOLE_GEOMETRY.rest_pivot_y(visible_footwear())*pivot.scale.y
 if disc:disc.position.y=-pivot.position.y/pivot.scale.y
 morphs.feet.select(visible_footwear()==0,Color(tones[state.skin]))
 # An independent, opaque-pass textile finish following the same skinned surface.
 # No extra body mesh, no transparency sorting, and wardrobe items remain separate.
 state.hosiery=clampi(state.hosiery,0,2)
 state.hosiery_color=clampi(state.hosiery_color,0,HOSIERY_COLORS.size()-1)
 for hosiery_mat in [mats.body[0],morphs.feet.material]:
  hosiery_mat.set_shader_parameter("hosiery_mode",state.hosiery)
  hosiery_mat.set_shader_parameter("hosiery_dye",Color(HOSIERY_COLORS[state.hosiery_color]))
 parts.Fingernails.material_override.albedo_color=Color("e1b5ab")*Color(tones[state.skin]).lerp(Color.WHITE,.28)
 var tint={"body":tones[state.skin],"hair":hairs[state.hue],"shirt":colors[state.color],"shorts":colors[state.trouser],"sneakers":colors[state.trainer]}
 for key in mats:
  for mat in mats[key]:
   mat.set_shader_parameter("tint",Color(tint[key]))
   mat.set_shader_parameter("iris",Color(eyes[state.eye]))
   mat.set_shader_parameter("tips",Color(hairs[state.tips]))
   mat.set_shader_parameter("locks",Vector4((state.volume-40)*.0012,(65-state.length)*.002,state.roots*.007,state.ombre*.01))
   mat.set_shader_parameter("density",(state.density-48)*.002)
 mats.body[0].set_shader_parameter("bath_towel_cover",towel_visible)
 _bath_towel.apply(self,towel_visible)
 rehearsal62.dress(self)
 pinkcozy.dress(self)
 kittydreams.dress(self)
 hair_motion.bind_shadows91(self)
const SOLE_GEOMETRY=preload("res://sole_profiles.gd")
var mocap=preload("res://captured_gait.gd").new()
var joints={}
func pose(key,axis,theta):
 if not joints.has(key):
  var id=rig.find_bone(key)
  var local=rig.get_bone_global_rest(id).basis.inverse()*axis
  joints[key]=[id,rig.get_bone_rest(id).basis.get_rotation_quaternion(),local.normalized()]
 var joint=joints[key]
 rig.set_bone_pose_rotation(joint[0],joint[1]*Quaternion(joint[2],theta))


func stance(t,breath,move):
 # Keep hands outside wide silhouettes without changing the default stance.
 var clearance=.080*smoothstep(45.,100.,state.hip)+.048*smoothstep(38.,100.,state.weight)
 if state.denims==4:
  clearance=clearance*1.18+.032
 elif state.denims==1:
  clearance+=.018
 clearance+=.025*smoothstep(50.,100.,state.arms)
 living.support(self)
 pose("Spine",Vector3.BACK,-.076*lerpf(living.counterbalance,living.shift,living.walk.weight)+.005*sin(1.13*t))
 pose("Neck",Vector3.BACK,.016*living.shift+.029*expression.acknowledgment)
 for s in [-1,1]:
  var side=".L" if s==1 else ".R"
  pose("Shoulder"+side,Vector3.BACK,s*(.017*living.shoulder_breath-.038)-.014*living.shift+.011*living.walk.shoulder)
  living.arm(self,s,t,clearance,breath,move)

# Rest matrices are independent of the continuously animated pose, body
# morphs and actor world transform. Cache both original and orthonormal
# frames; do not substitute transpose for a true inverse.
var _bind_dirty86:=true
var _frames86:Array[Basis]=[]
var _inverses86:Array[Basis]=[]
var _rests86:Array[Basis]=[]
var _ortho86:Array[Basis]=[]
var _ortho_inv86:Array[Basis]=[]
func _invalidate_pose_frames86():
 _bind_dirty86=true
func _bind_frames86():
 var n:=rig.get_bone_count()
 _frames86.resize(n);_inverses86.resize(n);_rests86.resize(n)
 _ortho86.resize(n);_ortho_inv86.resize(n)
 for j in n:
  var frame:=rig.get_bone_global_rest(j).basis
  _frames86[j]=frame;_inverses86[j]=frame.inverse()
  _ortho86[j]=frame.orthonormalized();_ortho_inv86[j]=_ortho86[j].inverse()
  _rests86[j]=rig.get_bone_rest(j).basis
 _bind_dirty86=false
func apply_joint_rotation(id:int,world_delta:Basis):
 if _bind_dirty86:_bind_frames86()
 var local:=_inverses86[id]*world_delta*_frames86[id]
 rig.set_bone_pose_rotation(id,(_rests86[id]*local).get_rotation_quaternion())

var eye_lead=0.
var head_focus=Vector2.ZERO
var chest_focus=0.

# Project a point between the eyes from the animated head, not the middle
# of the viewport. The studio and apartment use different camera projections.
func attend_at(point:Vector2):
 if living.walk.active or living.walk.weight>.08 or not pivot.is_visible_in_tree():return
 if maxf(living.attention,living.tidy)>.15:return
 var cam:=get_viewport().get_camera_3d()
 if cam==null:return
 var head_frame:=rig.get_bone_global_pose(head85)*rig.get_bone_global_rest(head85).affine_inverse()
 var eyes:=rig.to_global(head_frame*Vector3(0.,1.553,.095))
 if cam.is_position_behind(eyes):return
 var axes:Basis=pivot.global_basis.orthonormalized()
 var view:=cam.global_basis.z
 if cam.projection==Camera3D.PROJECTION_PERSPECTIVE:
  view=(cam.global_position-eyes).normalized()
 # Avoid trying to face a camera behind One.
 if axes.z.dot(view)<.18:return
 var height:=get_viewport().get_visible_rect().size.y
 var delta:Vector2=(point-cam.unproject_position(eyes))/height
 var direction:=Vector2(delta.x*3.6+axes.x.dot(view)*.85,-delta.y*3.1)
 expression.attend(direction)

func update_focus(dt):
 var w=living.walk
 var travel=smoothstep(0.,1.,w.weight)
 var cue=0.
 if w.data_pose and not w.settling:
  # Look one landing ahead. Interpolate through the wrap at +/- pi.
  var i=w.step+2
  var next=min(i+1,w.landings.size()-1)
  var heading=lerp_angle(w.landings[i].y,w.landings[next].y,w.sample_u)
  cue=clampf(angle_difference(spin,heading)/.86,-1.,1.)
 eye_lead=lerpf(eye_lead,cue,1.-exp(-dt*14.))
 expression.update(dt,living.attention,living.smile,living.tidy,travel,eye_lead,not diagnostic_no_morph_writes50)
 var free=1.-maxf(living.tidy,living.phone)
 var focus=Vector2(expression.gaze.x*.032+travel*.146*eye_lead,-expression.gaze.y*.023)
 head_focus=head_focus.lerp(focus*free,1.-exp(-dt*5.7))
 chest_focus=lerpf(chest_focus,head_focus.x,1.-exp(-dt*3.5))

# Add small rotations in the bind frame after the captured clip is blended.
# Each affected bone is rebuilt from its rest pose every frame by stance/animate.
func orient(id:int,angles:Vector3):
 if _bind_dirty86:_bind_frames86()
 var delta:=_ortho_inv86[id]*Basis.from_euler(angles)*_ortho86[id]
 rig.set_bone_pose_rotation(id,(rig.get_bone_pose_rotation(id)*delta.get_rotation_quaternion()).normalized())

func follow_focus(head,chest,breath):
 var free=1.-maxf(living.tidy,living.phone)
 var travel=smoothstep(0.,1.,living.walk.weight)
 var lift=-.012*breath*free*(1.-.65*travel)
 orient(chest,Vector3(lift,.21*chest_focus*free,0.))
 var turn=(head_focus.x-.21*chest_focus)*free
 var tilt=(head_focus.y-lift)*free
 orient(neck85,Vector3(.34*tilt,.37*turn,-.055*turn))
 orient(head,Vector3(.66*tilt,.63*turn,-.09*turn))

func animate(dt,defer_hair_projection:=false):
 if diagnostic_no_character50:return
 time+=dt
 var t=time
 var breath=living.breathe(t,dt)
 var move=sin(t*1.32)
 var footwear=visible_footwear()
 living.walk.rocker_shoe=footwear
 living.walk.ground_clearance=.115+(-.0005 if footwear==0 else .0026)
 living.walk.advance(self,dt)
 var delta=angle-spin
 spin+=delta*(1.-exp(-10.*dt))
 pivot.rotation.y=spin
 living.update(t,dt,not living.walk.active and target>1.35 and (panel==null or not panel.root.visible or panel.page not in [1,2]))
 stance(t,breath,move)
 update_focus(dt)
 pose("Jaw",Vector3.RIGHT,.017*expression.weights.x+.122*expression.mouth_open)
 var head=head85
 var nod=-.018*living.walk.stride*living.walk.weight+.31*living.attention+.14*living.tidy+.021*sin(t*1.26)-.026*expression.acknowledgment+.046*expression.weights.y-.03*expression.weights.z
 var yaw=.56*living.walk.pelvis+living.walk.look*living.walk.weight-.19*living.attention+.24*living.tidy+.012*sin(t*.83)
 apply_joint_rotation(head,Basis.from_euler(Vector3(nod,yaw,.022*sin(t*.71)+.04*expression.weights.w)))
 pose("Chest",Vector3.RIGHT,-.005*breath+living.walk.lean*living.walk.weight)
 var chest=chest85
 rig.set_bone_pose_rotation(chest,rig.get_bone_pose_rotation(chest)*Quaternion(Vector3.UP,.034*sin(.49*t+.3)*(1.-.70*living.walk.weight)-1.44*living.walk.pelvis+.022*living.walk.shoulder+living.walk.chest_turn*living.walk.weight))
 if living.walk.data_pose:
  mocap.apply(self)
 elif is_instance_valid(roam) and not diagnostic_no_ik50:
  mocap.settle_idle_floor(self)
 follow_focus(head,chest,breath)
 garment_clearance.apply(self)
 if not diagnostic_no_morph_writes50 and (living.walk.weight>0. or morphs.moving):
  morphs.step_inertia(dt,rig.get_bone_pose_position(hips85).y,living.walk.weight)
 hem.step(self,dt,defer_hair_projection)
 knit84.step(self,dt,defer_hair_projection)
 living.device.follow(rig,living.phone)
 hair_motion.update(rig,spin,dt,not diagnostic_no_hair50,defer_hair_projection)
 morphs.feet.drive_toes(self)
 var extra=(1.74+morphs.rise)*pivot.scale.y-1.74
 var wide=smoothstep(1.1,1.8,target)
 camera.size=lerpf(camera.size,target+wide*(.16+max(0.,extra)*1.13),1.-exp(-10.*dt))
 camera.position.y=lerpf(camera.position.y,aim+.79-.072*wide+extra*(1.-.55*wide),1.-exp(-10.*dt))
 if is_instance_valid(panel) and panel.root.visible and panel.lookbook.visible:
  var viewport_size=get_viewport().get_visible_rect().size
  var preview_width=panel.pane.get_global_rect().position.x
  camera.position.x=.5*(viewport_size.x-preview_width)*camera.size/viewport_size.y if panel.lookbook.shelf else 0.
 else:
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
 disc=MeshInstance3D.new()
 disc.mesh=PlaneMesh.new()
 disc.mesh.size=Vector2(1.24,1.24)
 disc.material_override=ShaderMaterial.new()
 disc.material_override.shader=preload("res://plinth.gdshader")
 pivot.add_child(disc)


var swatches=[]
func install_kit():
 # The temporary imported kit scene must not pin the discarded raw
 # clothing meshes after the independent morph-ready arrays are installed.
 var kit=load("res://data/kit.glb").instantiate()
 var shoes=preload("res://stride_skin.gd")
 for node in kit.find_children("*","MeshInstance3D",true,false):
  var key=str(node.name)
  if key in ["Luna","Iris"]:continue # independently fitted fabric assets
  node.owner=null
  node.get_parent().remove_child(node)
  rig.add_child(node)
  node.skeleton=NodePath("..")
  parts[key]=node
  var src=node.mesh
  var mesh=preload("res://legacy_fit63.gd").mesh_for(key)
  var baked=(mesh!=null)
  if not baked:
   mesh=ArrayMesh.new()
   mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
   for param in morphs.body_keys:mesh.add_blend_shape(param)
  var bind_remaps=shoes.bind_remaps(node.skin) if not baked and key=="Stride" else []
  for i in src.get_surface_count():
   if not baked:
    var arrays=src.surface_get_arrays(i)
    if key=="Stride":shoes.repair(arrays,bind_remaps)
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
   preload("res://atelier_textiles.gd").bind(mat,key,label)
   var style={"Muse":1,"Haze":2,"Jeans":3,"Cloud":2,"Rider":4}.get(key,0)
   mat.set_shader_parameter("cut",style)
   mat.set_shader_parameter("footwear",key in ["Stride","Court"])
   if key=="Muse":skirt_materials.append(mat)
   if key in ["Haze","Cloud"]:
    knit84.mats[key].append(mat)
    mat.set_shader_parameter("fit84",1 if key=="Haze" else 2)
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
