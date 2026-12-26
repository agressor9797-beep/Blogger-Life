extends SubViewportContainer
## Photograph the live One mesh configuration without equipping or saving it.
## Geometry, skin bind tables and imported images are shared. Pose and mutable
## material parameters are frozen in a private World3D. Render only on demand.
var viewport:SubViewport
var doll:Node3D
var cam:Camera3D
var angle:=0.0
var zoomed:=false
var focus_y:=1.0
var height:=1.75
var subjects:=0

func configure(game,offer:Dictionary)->bool:
	if not is_instance_valid(game) or not game.get("stage") or not offer.has("id"):return false
	var stage=game.stage
	var rig:Skeleton3D=stage.rig
	if not is_instance_valid(rig) or not stage.panel.lookbook:return false
	name="FittingStage63"
	custom_minimum_size=Vector2(160,288)
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	stretch=true
	viewport=SubViewport.new()
	viewport.size=Vector2i(250,260)
	viewport.own_world_3d=true
	viewport.disable_3d=false
	viewport.msaa_3d=Viewport.MSAA_2X
	viewport.handle_input_locally=false
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var scene:=Node3D.new();viewport.add_child(scene)
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#302d40")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#f5edf7")
	environment.ambient_light_energy=.82
	var world:=WorldEnvironment.new();world.environment=environment;scene.add_child(world)
	var key:=DirectionalLight3D.new();scene.add_child(key)
	key.rotation_degrees=Vector3(-37,33,0);key.light_color=Color("#fff0e2");key.light_energy=1.18
	var rim:=DirectionalLight3D.new();scene.add_child(rim)
	rim.rotation_degrees=Vector3(-18,-144,0);rim.light_color=Color("#d4e4ff");rim.light_energy=.45
	doll=Node3D.new();scene.add_child(doll)
	cam=Camera3D.new();scene.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.current=true
	# All selections run synchronously, with NO state persisted, no money changed and
	# no signal to another game frame. Restore the original references before return.
	var original:Dictionary=stage.state
	var editor_original:Dictionary=stage.panel.state
	var candidate:=original.duplicate(true)
	var was_covered:bool=stage.towel_visible
	var pivot_transform:Transform3D=stage.pivot.transform
	candidate.merge({"kittydreams":false,"pinkcozy":false,"rehearsal62":false,"vest":2,"denims":2,"foot":2,"satin_top":false,"satin_bottom":false,"rider":false,"belt":false,"chain":false,"watch":false,"hosiery":0,"batch_top":"","batch_bottom":"","batch_outer":"","batch_extra":""},true)
	if str(offer.id)=="linen_top":candidate.vest=0
	if str(offer.id)=="linen_bottom":candidate.denims=0
	# Accessories worn on the hands/neck keep their real attachment and scale.
	stage.panel.state=candidate
	if not stage.panel.lookbook.apply_item(candidate,offer):
		stage.panel.state=editor_original
		return false
	stage.state=candidate
	stage.towel_visible=false
	stage.apply()
	_snapshot(stage,rig)
	stage.state=original
	stage.panel.state=editor_original
	stage.towel_visible=was_covered
	stage.apply()
	stage.pivot.transform=pivot_transform
	var slot:=str(offer.get("slot",""))
	focus_y=.24 if slot=="foot" else (.76 if slot in ["denims","hosiery","satin_bottom","belt","batch_bottom"] else 1.33)
	_frame()
	resized.connect(_frame)
	return subjects>0

func _snapshot(stage,rig:Skeleton3D)->void:
	var to_doll:Transform3D=stage.pivot.global_transform.affine_inverse()
	doll.scale=stage.pivot.scale
	height=1.75*doll.scale.y
	var copy:=Skeleton3D.new();doll.add_child(copy)
	copy.transform=to_doll*rig.global_transform
	for i in rig.get_bone_count():
		copy.add_bone(rig.get_bone_name(i))
		copy.set_bone_parent(i,rig.get_bone_parent(i))
		copy.set_bone_rest(i,rig.get_bone_rest(i))
		copy.set_bone_pose_position(i,rig.get_bone_pose_position(i))
		copy.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i))
		copy.set_bone_pose_scale(i,rig.get_bone_pose_scale(i))
	var materials:Dictionary={}
	for src in stage.pivot.find_children("*","MeshInstance3D",true,false):
		if not src.mesh or src==stage.disc:continue
		var node:Node=src
		var shown:=true
		while node!=stage.pivot and node:
			if node is Node3D and not node.visible:shown=false;break
			node=node.get_parent()
		if not shown:continue
		var dst:=MeshInstance3D.new()
		# Preserve mesh-local skinned transforms and bone attachments. Non-skinned
		# accessories retain their world-relative snapshot in the same model space.
		doll.add_child(dst)
		dst.name=src.name
		dst.transform=to_doll*src.global_transform
		dst.mesh=src.mesh
		if src.skin:
			dst.skeleton=dst.get_path_to(copy)
			dst.skin=src.skin
		else:dst.skeleton=NodePath("")
		for i in src.get_blend_shape_count():
			dst.set_blend_shape_value(i,src.get_blend_shape_value(i))
		for surface in src.mesh.get_surface_count():
			var material:Material=src.get_active_material(surface)
			if not material:continue
			if not materials.has(material):materials[material]=material.duplicate(false)
			dst.set_surface_override_material(surface,materials[material])
		if src.material_overlay:dst.material_overlay=src.material_overlay.duplicate(false)
		subjects+=1

func turn(steps:int)->void:
	angle=fposmod(angle+steps*PI*.25,TAU)
	_frame()

func reverse()->void:
	angle=fposmod(angle+PI,TAU)
	_frame()

func zoom()->void:
	zoomed=not zoomed
	_frame()

func _frame()->void:
	if not is_instance_valid(cam):return
	var target:=Vector3(0,focus_y*height/1.75 if zoomed else height*.50,0)
	var pos:=target+Vector3(sin(angle)*3,.045,cos(angle)*3)
	cam.look_at_from_position(pos,target,Vector3.UP)
	cam.size=.99 if zoomed else height*1.14
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func retire63()->void:
	if not is_instance_valid(viewport):return
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var resources:Array=[]
	if is_instance_valid(doll):
		for child in doll.get_children():
			if child is MeshInstance3D and child.mesh!=null:
				for i in child.mesh.get_surface_count():
					var mat:Material=child.get_surface_override_material(i)
					if mat:resources.append(mat)
				child.mesh=null
	# GLES resolves queued instance dependencies on its next rendering update.
	# Hold detached material RIDs for two idle frames; never park the mannequin in a cache.
	var scene_tree:=get_tree()
	if scene_tree and not resources.is_empty():
		scene_tree.process_frame.connect(func():
			scene_tree.process_frame.connect(resources.clear,CONNECT_ONE_SHOT),CONNECT_ONE_SHOT)
