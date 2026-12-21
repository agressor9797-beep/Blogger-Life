extends SceneTree
# Diagnostic semantics/restoration verification using the real apartment button.
const MODES=preload("res://diagnostic_modes50.gd")
func _initialize():call_deferred("go")
func go():
 var s=load("res://studio.tscn").instantiate()
 root.add_child(s)
 for i in 3:await process_frame
 s.state.chest=71;s.state.face=70;s.state.height=67;s.state.denims=3
 s.apply()
 var button:Button
 for b in s.find_children("*","Button",true,false):
  if b.text=="Квартира":button=b;break
 assert(is_instance_valid(button) and button.is_visible_in_tree())
 for pressed in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT;e.position=button.get_global_rect().get_center();e.global_position=e.position;e.pressed=pressed
  root.push_input(e,true)
  await process_frame
 assert(is_instance_valid(s.roam))
 var room=s.roam
 for i in 3:await physics_frame
 room.toggle_daylight();room.apply_daylight(1.)
 await physics_frame
 room.set_physics_process(false)
 var original_children=s.get_children()
 var original_room_children=room.get_children()
 var original_room_lights=[]
 for lamp in room.room.find_children("*","Light3D",true,false):
  original_room_lights.append([lamp,lamp.visible,lamp.light_energy,lamp.light_color,lamp.shadow_enabled])
 var original_stage_lights=[]
 for lamp in s.find_children("*","DirectionalLight3D",false,false):
  original_stage_lights.append([lamp,lamp.visible,lamp.light_energy,lamp.light_color,lamp.shadow_enabled])
 var original_position=s.pivot.position
 var chest_index:int=s.parts.body.find_blend_shape_by_name("chest")
 var saved_weight:float=s.parts.body.get_blend_shape_value(chest_index)
 assert(saved_weight>.3)
 var fake:=MeshInstance3D.new();fake.name="MaterialScopeUnitProbe"
 fake.mesh=BoxMesh.new()
 var transparent:=StandardMaterial3D.new();transparent.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;transparent.albedo_color=Color(1,1,1,.2)
 fake.material_override=transparent
 s.pivot.add_child(fake)
 var m=MODES.new()
 m.setup(s,room)
 assert(m.apply_mode(0))
 var base:Dictionary=m.report()
 assert(base.light_sources>=4 and base.one_in_tree and base.apartment_in_tree)
 var count:=0
 for i in range(1,10):
  assert(m.apply_mode(i))
  var f:Dictionary=m.report()
  var t:float=s.time
  if i in [m.EMPTY,m.APARTMENT]:
   assert(not f.one_in_tree and not f.animation_updates and not room.body.is_inside_tree())
   s.animate(.02)
   assert(s.time==t)
  if i==m.EMPTY:
   assert(not f.room_colliders_in_tree and not f.apartment_in_tree and f.light_sources==0 and f.dynamic_shadow_sources==0)
  if i==m.APARTMENT:
   assert(f.room_colliders_in_tree and f.apartment_in_tree and f.light_sources==base.light_sources)
  if i==m.ONE_ONLY:
   assert(not f.apartment_in_tree and f.room_colliders_in_tree and f.one_in_tree and f.animation_updates and room.room._solids.get_parent()==room)
  if i==m.NO_HAIR:
   s.animate(.016)
   assert(s.hair_motion._diagnostic_rigid and not f.hair_simulation and f.one_in_tree)
   var guides: PackedVector3Array=s.hair_motion.material.get_shader_parameter("guide")
   assert(guides.size()==66)
   for off in guides: assert(off==Vector3.ZERO)
  if i==m.NO_IK:
   s.mocap.last_plan=177
   s.animate(.016)
   assert(s.mocap.last_plan==177 and not f.foot_ik and f.hair_simulation)
  if i==m.NO_MORPHS:
   assert(not f.morph_weight_writes and f.neutralized_morph_instances>0)
   s.animate(.016)
   assert(is_zero_approx(s.parts.body.get_blend_shape_value(chest_index)))
   assert(is_zero_approx(s.expression.mesh_node.get_blend_shape_value(3)))
  if i==m.NO_SHADOWS:
   assert(f.dynamic_shadow_sources==0 and f.light_sources==base.light_sources)
  if i==m.BASE_LIGHT:
   assert(f.light_sources==1 and s.key_light.visible)
  if i==m.NO_TRANSPARENCY:
   assert(f.transparent_label_drawables_removed>=2 and f.opaque_material_substitutions==1)
   assert(fake.material_override!=transparent and transparent.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and fake.material_override.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED)
  assert(m.apply_mode(0))
  assert(m.report().light_sources==base.light_sources)
  assert(is_equal_approx(s.parts.body.get_blend_shape_value(chest_index),saved_weight))
  assert(fake.material_override==transparent)
  print("ISOLATION50 ",i," ",f)
  count+=1
 # Real cancel/exit must restore before freeing the detached room or model.
 assert(m.apply_mode(m.EMPTY))
 m.restore()
 assert(s.get_children()==original_children and room.get_children()==original_room_children)
 assert(room.room.is_inside_tree() and room.body.is_inside_tree() and s.pivot.is_inside_tree())
 assert(room.evening and is_equal_approx(room.day_tint,1.))
 for row in original_room_lights+original_stage_lights:
  assert(row[0].visible==row[1] and row[0].light_energy==row[2] and row[0].light_color==row[3] and row[0].shadow_enabled==row[4])
 fake.free()
 room.set_physics_process(true)
 for i in 4:await physics_frame
 assert(not s.diagnostic_no_character50 and not s.diagnostic_no_ik50 and not s.hair_motion._diagnostic_rigid)
 room.exit_test()
 await process_frame
 assert(s.camera.current and s.panel.root.is_visible_in_tree())
 s.queue_free()
 await process_frame
 print("PASS 10 isolation modes, original lights/materials/parents/weights, cancel + controller exit")
 quit()
