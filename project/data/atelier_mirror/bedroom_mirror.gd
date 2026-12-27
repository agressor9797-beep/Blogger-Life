extends Node3D
## Static room probe + conditional planar reflection of One's REAL meshes in the shared world.
## No second room, skeleton, light, animation graph or full-size reflection is evaluated.
const MODEL=preload("res://data/atelier_mirror/arched_mirror.glb")
const SILVER=preload("res://data/atelier_mirror/silver.gdshader")
const ROOM=preload("res://data/atelier_mirror/room_probe.png")
const PLANE=Vector3(-2.12,1.16,2.313)
const LAYER:=20
var roam
var glass:ShaderMaterial
var cap:SubViewport
var eye:Camera3D
var tagged:Array[WeakRef]=[]
var elapsed:=10.
var gate:=0.
var last_cam=Transform3D.IDENTITY
var last_actor=Vector3(999,999,999)
var last_face:=0.
var live:=false
var capture_count:=0
var check_count:=0
var previously_open:=false
func setup(controller):
 roam=controller
 var model=MODEL.instantiate()
 model.position=Vector3(-2.12,1.16,2.33);model.rotation.y=PI
 add_child(model)
 var face:MeshInstance3D=model.find_child("Silver",true,false)
 glass=ShaderMaterial.new();glass.shader=SILVER;glass.set_shader_parameter("room_atlas",ROOM)
 face.material_override=glass
func _tag(n:Node):
 if n is MeshInstance3D and n!=roam.stage.disc and roam.stage.pivot.is_ancestor_of(n) and not n.get_layer_mask_value(LAYER):
  n.set_layer_mask_value(LAYER,true);tagged.append(weakref(n))
func _ensure():
 if is_instance_valid(cap):return
 cap=SubViewport.new();cap.name="OneOnly";cap.size=Vector2i(128,324)
 cap.transparent_bg=true;cap.world_3d=get_world_3d();cap.handle_input_locally=false
 cap.render_target_update_mode=SubViewport.UPDATE_DISABLED
 cap.msaa_3d=Viewport.MSAA_DISABLED
 add_child(cap)
 eye=Camera3D.new();eye.name="ReflectionEye";eye.cull_mask=1<<(LAYER-1);cap.add_child(eye)
 eye.current=true
 var env:Environment=roam.cam.environment.duplicate()
 env.background_mode=Environment.BG_COLOR;env.background_color=Color(0,0,0,0);env.glow_enabled=false
 eye.environment=env
 for n in roam.stage.pivot.find_children("*","MeshInstance3D",true,false):_tag(n)
 get_tree().node_added.connect(_tag)
 glass.set_shader_parameter("subject",cap.get_texture())
func _off():
 if not live:return
 live=false;glass.set_shader_parameter("live",0.);elapsed=10.
func _physics_process(dt):
 if not is_instance_valid(roam) or not is_instance_valid(roam.cam) or not is_instance_valid(roam.body):return
 gate+=dt;elapsed+=dt
 if gate<.08:return
 gate=0.;check_count+=1
 var body:Vector3=roam.body.global_position
 var camera:Camera3D=roam.cam
 var p:Vector3=camera.global_position
 var open:bool=roam.career_game!=null and roam.career_game.is_modal()
 if open:
  previously_open=true;return
 if previously_open:
  previously_open=false;elapsed=10.
 var behind:=p.z>=PLANE.z-.065
 if roam.suspended or not roam.stage.pivot.is_visible_in_tree() or absf(body.x-PLANE.x)>1.05 or body.x> -1.55 or body.z<.22 or body.z>2.27 or behind or not camera.is_position_in_frustum(PLANE):
  _off();return
 var changed:bool=not live or last_actor.distance_squared_to(body)>.00022 or last_cam.origin.distance_squared_to(p)>.00016 or absf(angle_difference(last_face,roam.facing))>.024 or last_cam.basis.z.dot(camera.global_basis.z)<.9996
 if elapsed<(0.126 if changed else .45):return
 _ensure();elapsed=0.
 var veye:=Vector3(p.x,p.y,2.*PLANE.z-p.z)
 eye.global_transform=Transform3D(Basis.IDENTITY,veye)
 # In Godot KEEP_HEIGHT, near-plane rectangle height equals size and offset is in metres.
 var near:=maxf(.04,veye.z-PLANE.z-.008);var near_ratio:=near/(veye.z-PLANE.z)
 eye.set_frustum(1.9*near_ratio,Vector2(PLANE.x-veye.x,PLANE.y-veye.y)*near_ratio,near,near+6.)
 var amb:float=roam.room._phase_night
 eye.environment.ambient_light_color=camera.environment.ambient_light_color
 eye.environment.ambient_light_energy=camera.environment.ambient_light_energy
 glass.set_shader_parameter("ambience",lerpf(1.,.72,clampf(amb,0.,1.)))
 glass.set_shader_parameter("subject_projection",eye.get_camera_projection()*Projection(eye.global_transform.affine_inverse()))
 glass.set_shader_parameter("live",1.);live=true
 cap.render_target_update_mode=SubViewport.UPDATE_ONCE;capture_count+=1
 last_actor=body;last_cam=camera.global_transform;last_face=roam.facing
func _exit_tree():
 for ref in tagged:
  var n=ref.get_ref()
  if is_instance_valid(n):n.set_layer_mask_value(LAYER,false)
 tagged.clear()
