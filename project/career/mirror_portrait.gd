extends "res://career/fitting_preview63.gd"
## Freeze One's real, current wardrobe and pose in a private world. Only the portrait's
## private material, motion guides and camera change. No continuous second render.
const Styles=preload("res://hairstyles.gd")
const Motion=preload("res://hair_motion.gd")
var styles=Styles.new()
var motion=Motion.new()
var hair:MeshInstance3D
var skeleton:Skeleton3D
var candidate:Dictionary
var palette:Array
var hood:=false

func setup_mirror(stage)->bool:
 name="MirrorPortrait"
 stretch=true
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 custom_minimum_size=Vector2(180,175)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 size_flags_vertical=Control.SIZE_EXPAND_FILL
 viewport=SubViewport.new()
 viewport.size=Vector2i(336,352)
 viewport.own_world_3d=true
 viewport.handle_input_locally=false
 viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(viewport)
 var scene:=Node3D.new();viewport.add_child(scene)
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR;env.background_color=Color("#443c4a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#f9edef");env.ambient_light_energy=.82
 var world:=WorldEnvironment.new();world.environment=env;scene.add_child(world)
 var key:=DirectionalLight3D.new();scene.add_child(key)
 key.rotation_degrees=Vector3(-32,27,0);key.light_color=Color("#fff0e4");key.light_energy=1.04
 var rim:=DirectionalLight3D.new();scene.add_child(rim)
 rim.rotation_degrees=Vector3(-20,-146,0);rim.light_color=Color("#dee4ff");rim.light_energy=.45
 doll=Node3D.new();scene.add_child(doll)
 cam=Camera3D.new();scene.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.current=true
 _snapshot(stage,stage.rig)
 hair=doll.get_node_or_null("hair") as MeshInstance3D
 var rigs:=doll.find_children("*","Skeleton3D",false,false)
 skeleton=rigs.front() as Skeleton3D if not rigs.is_empty() else null
 if not hair or not skeleton:return false
 styles.install(hair)
 styles.cached_meshes=stage.styles.cached_meshes
 motion.install(skeleton,styles.material)
 candidate=stage.state.duplicate(true)
 palette=stage.hairs
 hood=bool(stage.state.get("pinkcozy",false)) and not stage.kittydreams.is_active(stage) and not stage.towel_visible
 angle=.15
 resized.connect(_frame)
 return choose(int(candidate.hair),int(candidate.hue))

func choose(style:int,hue:int)->bool:
 if not is_instance_valid(hair) or not is_instance_valid(cam):return false
 if style<0 or style>=Styles.NAMES.size() or hue<0 or hue>=palette.size():return false
 var changed:bool=styles.current!=style
 styles.select(style)
 if styles.current!=style:return false
 candidate.hair=style;candidate.hue=hue
 if changed:
  motion.configure(candidate,hood)
  motion.update(skeleton,0.,0.)
  for step in 4:motion.update(skeleton,0.,1./45.)
 styles.material.set_shader_parameter("tint",Color(palette[hue]))
 _frame()
 return true

func _frame()->void:
 if not is_instance_valid(cam):return
 var k:=height/1.75
 var target:=Vector3(0,1.40*k,0)
 cam.look_at_from_position(target+Vector3(sin(angle)*2.8,.025,cos(angle)*2.8),target,Vector3.UP)
 cam.size=.86*k
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
