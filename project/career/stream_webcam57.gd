extends Node
## A second, small *game* view of One. It renders the live apartment World3D;
## it never reads any OS camera, device microphone, file or capture service.
const RESOLUTION:=Vector2i(384,216)
const FRAME_INTERVAL:=1.0/18.0
const ANGLES: Array[float]=[0.,.31,-.31,.61,-.61,.91,-.91,1.19,-1.19,1.44,-1.44]
var viewport:SubViewport
var camera:Camera3D
var rendered_frames:=0
var active:=false
var _head:=-1
var _left:=0.0
var _stage:Node3D
var _room:Node3D
var _ray:=PhysicsRayQueryParameters3D.new()

func setup(stage:Node3D,room:Node3D)->bool:
	if not is_instance_valid(stage) or not is_instance_valid(room):return false
	var rig:=stage.get("rig") as Skeleton3D
	if not is_instance_valid(rig):return false
	_head=rig.find_bone("Head")
	if _head<0:return false
	name="StreamWebcam57"
	_stage=stage
	_room=room
	viewport=SubViewport.new()
	viewport.name="StreamWebcamViewport"
	viewport.size=RESOLUTION
	viewport.world_3d=room.get_world_3d()
	viewport.gui_disable_input=true
	viewport.handle_input_locally=false
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	camera=Camera3D.new()
	camera.name="StreamWebcamCamera"
	camera.near=.04
	camera.far=28.
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	var follow:=room.get("cam") as Camera3D
	if is_instance_valid(follow):camera.environment=follow.environment
	viewport.add_child(camera)
	camera.make_current()
	_ray.collision_mask=1
	_ray.collide_with_areas=false
	return true

func texture()->Texture2D:
	return viewport.get_texture() if is_instance_valid(viewport) else null

func sample(delta:float,wanted:bool)->void:
	var showing:=wanted and is_instance_valid(_stage) and is_instance_valid(_room)
	if not showing:
		if active and is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		active=false
		_left=0.
		return
	if not is_instance_valid(viewport):return
	active=true
	_left-=delta
	if _left>0.:return
	# Do not catch up rendering after an expensive frame or paused app.
	_left+=FRAME_INTERVAL
	if _left<=0.:_left=FRAME_INTERVAL
	_reframe()
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	rendered_frames+=1

func _reframe()->void:
	var rig:=_stage.get("rig") as Skeleton3D
	var pivot:=_stage.get("pivot") as Node3D
	if not is_instance_valid(rig) or not is_instance_valid(pivot):return
	var head:=rig.to_global(rig.get_bone_global_pose(_head).origin)
	var scale_y:=clampf(pivot.scale.y,.74,1.30)
	var forward:=pivot.global_basis.z
	forward.y=0.
	if forward.length_squared()<.001:forward=Vector3.BACK
	forward=forward.normalized()
	# Head-bone origin is below the eyes. Frame head and shoulders rather
	# than the centre of the capsule; this follows the real seated rig too.
	var eye_level:=head + Vector3.UP*.083*scale_y
	var target:=head + Vector3.UP*.004*scale_y
	var best_end:=eye_level+forward*.45
	var best_value:=-1.
	var desired:=.86*scale_y
	for angle in ANGLES:
		var direction:=forward.rotated(Vector3.UP,angle+.10)
		var point:=eye_level+direction*desired+Vector3.UP*.032*scale_y
		var candidate:=_safe_eye(eye_level,point)
		var dist:=eye_level.distance_to(candidate)
		var score:=dist-.16*absf(angle)
		if score>best_value:
			best_end=candidate
			best_value=score
		if dist>=desired*.96 and absf(angle)<=.31:break
	var separation:=maxf(.20,best_end.distance_to(target))
	camera.fov=clampf(rad_to_deg(2.*atan2(.325*scale_y,separation)),35.,83.)
	camera.global_position=best_end
	camera.look_at(target,Vector3.UP)

func _safe_eye(origin:Vector3,wanted:Vector3)->Vector3:
	_ray.from=origin
	_ray.to=wanted
	var hit:=_room.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():return wanted
	var direction:=(wanted-origin).normalized()
	var limit:=maxf(.09,origin.distance_to(hit.position)-.075)
	return origin+direction*limit
