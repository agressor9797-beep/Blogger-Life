extends Node
# Perspective city behind the ortho dollhouse: independent spatial scene, sampled only
# inside the historic glass surface. Static views reuse the last render; no physics.
const CENTRE:=Vector3(-1.75,1.62,-2.335)
const BASE_SIZE:=Vector2i(800,640)
var flat:Node3D
var source:Camera3D
var pane:ShaderMaterial
var outside:SubViewport
var city_cam:Camera3D
var finish:ShaderMaterial
var sky_mat:ProceduralSkyMaterial
var sky_env:Environment
var last_z:=Vector3(10.,10.,10.)
var dusk_id:=-1
var last_quality:=-1
var last_near:=false

func setup(host:Node3D, cam:Camera3D, glass:ShaderMaterial)->void:
 flat=host;source=cam;pane=glass
 process_priority=10

func _build()->void:
 outside=SubViewport.new()
 outside.name="Окно_в_переулок"
 outside.size=BASE_SIZE
 outside.own_world_3d=true
 outside.gui_disable_input=true
 outside.render_target_update_mode=SubViewport.UPDATE_DISABLED
 outside.positional_shadow_atlas_size=0
 outside.msaa_3d=Viewport.MSAA_DISABLED
 outside.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
 add_child(outside)
 var blocks=preload("res://data/canal/ormes.glb").instantiate()
 outside.add_child(blocks)
 finish=ShaderMaterial.new();finish.shader=preload("res://city_paint.gdshader")
 for item in blocks.find_children("*","MeshInstance3D",true,false):
  item.material_override=finish
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if blocks is MeshInstance3D:
  blocks.material_override=finish
  blocks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 city_cam=Camera3D.new()
 outside.add_child(city_cam)
 city_cam.keep_aspect=Camera3D.KEEP_HEIGHT
 city_cam.fov=64.;city_cam.near=.16;city_cam.far=110.
 sky_env=Environment.new()
 sky_env.background_mode=Environment.BG_SKY
 sky_env.sky=Sky.new()
 sky_env.sky.radiance_size=Sky.RADIANCE_SIZE_32
 sky_env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
 sky_mat=ProceduralSkyMaterial.new()
 sky_mat.sun_angle_max=0.
 sky_mat.sky_curve=.22
 sky_env.sky.sky_material=sky_mat
 sky_env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
 sky_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 city_cam.environment=sky_env
 city_cam.make_current()
 pane.set_shader_parameter("city_view",outside.get_texture())

func _process(_dt:float)->void:
 if not is_instance_valid(flat) or not flat.is_visible_in_tree() or not source.current:return
 # Outside view is independent of actor motion and zoom; render only changes in
 # view direction or lighting, including button/tween/orbit changes.
 if outside==null:_build()
 var quality:int=int(flat.stage.state.quality)
 var dusk:int=int(flat.evening)
 var camera_z:Vector3=source.global_transform.basis.z.normalized()
 var close_up:bool=source.size<=3.20
 if camera_z.is_equal_approx(last_z) and dusk==dusk_id and quality==last_quality and close_up==last_near:return
 if quality!=last_quality or close_up!=last_near:
  outside.size=Vector2i(320,256) if quality==0 else (BASE_SIZE if close_up else Vector2i(500,400))
  outside.msaa_3d=Viewport.MSAA_2X if quality>=2 and close_up else Viewport.MSAA_DISABLED
  last_near=close_up
  last_quality=quality
 if dusk!=dusk_id:
  dusk_id=dusk;finish.set_shader_parameter("dusk",float(dusk))
  sky_mat.sky_top_color=Color("869fc0" if dusk==0 else "505575")
  sky_mat.sky_horizon_color=Color("cfdbd7" if dusk==0 else "c1a4a8")
  sky_mat.ground_horizon_color=sky_mat.sky_horizon_color
  sky_mat.ground_bottom_color=Color("b7b6a9" if dusk==0 else "77758a")
 last_z=camera_z
 city_cam.position=CENTRE+camera_z*1.78
 city_cam.look_at(CENTRE,Vector3.UP)
 var basis:=city_cam.global_transform.basis
 # Fit the perspective viewport to the entire aperture at extreme orbit angles.
 # Clamping UVs alone would stretch the corner of the sky at the outer yaw limit.
 var aspect:=outside.size.x/float(outside.size.y)
 var ty:=.25
 for dx in [-.94,.94]:
  for dy in [-.81,.81]:
   var span:Vector3=CENTRE+Vector3(dx,dy,0.)-city_cam.global_position
   var depth:=maxf(.08,-span.dot(basis.z))
   ty=maxf(ty,maxf(absf(span.dot(basis.x))/aspect,absf(span.dot(basis.y)))/depth)
 ty*=1.035
 city_cam.fov=rad_to_deg(2.*atan(ty))
 pane.set_shader_parameter("portal_tan",Vector2(ty*outside.size.x/float(outside.size.y),ty))
 pane.set_shader_parameter("portal_eye",city_cam.global_position)
 pane.set_shader_parameter("portal_right",basis.x)
 pane.set_shader_parameter("portal_up",basis.y)
 pane.set_shader_parameter("portal_forward",-basis.z)
 outside.render_target_update_mode=SubViewport.UPDATE_ONCE
