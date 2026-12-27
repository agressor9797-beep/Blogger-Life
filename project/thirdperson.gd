extends Node3D
# Main apartment. The physics body alone controls One's world trajectory;
# the #48 capture bank controls the skeleton, then limited contact IK.
var stage
var career_game
var career_actions
var _career_near: String="__new"
var _clock_minute: int=-1
var _clock_target:=Vector3.ZERO # dawn, gold, night
var _clock_now:=Vector3.ZERO
var _clock_tick:=0.
func career_pose(id:String):
 _present_idle()
 if career_actions!=null:
  career_actions.pose(id)
  # Continuing a saved sleep may render before the first physics tick.
  # Prime only that direct held pose, not the normal entry/exit timeline.
  if id=="bed" and career_actions.bed_motion.phase.is_empty():
   career_actions.step(self,0.0)
  room.set_desk_active(id=="desk")
  hud.clear_input()
func career_set_clock(minute:int):
 if career_actions==null or minute==_clock_minute:return
 var cold:=_clock_minute<0
 _clock_minute=minute
 _clock_target=career_actions.clock_weights(minute)
 if cold:
  _clock_now=_clock_target
  apply_daylight(1.)
func _step_career_clock(dt:float):
 if _clock_minute<0 or _clock_now==_clock_target:return
 _clock_tick+=dt
 if _clock_tick<.065:return
 _clock_now=_clock_now.lerp(_clock_target,1.-exp(-3.2*_clock_tick));_clock_tick=0.
 if _clock_now.distance_squared_to(_clock_target)<.000003:_clock_now=_clock_target
 apply_daylight(1.)
var room
var body=CharacterBody3D.new()
var cam=Camera3D.new()
var hud=preload("res://thirdperson_hud.gd").new()
var walk=preload("res://thirdperson_walk.gd").new()
var old_walk
var old_mocap
var motion
var graphics_menu
var diagnostics:Node
var diagnostic_modes
var legacy_gait=false
var saved={}
var hidden=[]
var yaw=0.
var pitch=.16
var distance_now=2.25
var orbit_distance=2.25
var resolved_pitch=.16
var resolved_yaw=0.
var camera_shoulder=0.
const INPUT_EPS=.0001
const MOTOR=preload("res://steering53.gd")
# 0 = unchanged #53 day, 1 = #54 sunset study, 2 = unchanged #53 evening.
var period54:int=1
var sunset_weight54:float=1.
var evening=false
var studio_lights=[]
var day_tint=0.
var desk_ray=PhysicsRayQueryParameters3D.new()
const PITCH_MIN=-.16
const PITCH_MAX=.58
var inside_avatar=false
var desired=Vector3.ZERO
var facing=0.
var drive=Vector3.ZERO
var near_desk=false
var working=false
var note_count=0 # successful interactions this visit
var desk_point=Vector3.ZERO
var leaving=false
var suspended=false
var query=PhysicsShapeQueryParameters3D.new()
const SPEED=1.08
const TARGET_HEIGHT=1.11

func _ready():
 RenderingServer.frame_pre_draw.connect(_flush_hair86)
 name="ApartmentThirdPerson"
 career_game=stage.get("career_game")
 if is_instance_valid(career_game):
  career_actions=preload("res://career/room_actions.gd").new()
  career_actions.bind(self)
 old_walk=stage.living.walk
 old_mocap=stage.mocap
 legacy_gait="--gait=46" in OS.get_cmdline_user_args()
 if not legacy_gait:
  motion=preload("res://motion_response53.gd").new()
  motion.bind_bank(stage)
  if motion.missing_bank:
   push_error("Blogger Life 48: authentic capture bank is missing.")
   legacy_gait=true
  else:
   walk=motion
   stage.mocap=preload("res://mocap_pose48.gd").new()
 saved={"pivot":stage.pivot.transform,"visible":stage.pivot.visible,"spin":stage.spin,"angle":stage.angle,"target":stage.target,"aim":stage.aim,"camera":stage.camera.transform,"size":stage.camera.size,"processing":stage.is_processing()}
 stage.set_process(false);stage.panel.root.hide()
 for child in stage.get_children():
  if child is DirectionalLight3D:studio_lights.append([child,child.light_energy,child.light_color,child.basis])
  if child is MeshInstance3D and child.visible:
   hidden.append(child);child.hide()
 if is_instance_valid(stage.disc) and stage.disc.visible:hidden.append(stage.disc);stage.disc.hide()
 # Studio's orthographic background is an actual mesh; do not leave it in the room.
 for child in stage.camera.get_children():
  if child is VisualInstance3D and child.visible:hidden.append(child);child.hide()
 room=preload("res://thirdperson_room.gd").new()
 room.career_cycle=career_actions!=null
 room.name="Room";add_child(room)
 desk_point=room.desk_point
 body.name="Player";body.collision_layer=2;body.collision_mask=1
 body.floor_snap_length=.06;body.safe_margin=.002;body.floor_stop_on_slope=true
 var shell=CapsuleShape3D.new();shell.radius=.235;shell.height=1.70
 var shape=CollisionShape3D.new();shape.shape=shell;shape.position.y=.85;body.add_child(shape)
 add_child(body);body.position=room.spawn_point
 facing=room.spawn_yaw;yaw=wrapf(facing+PI,-PI,PI);resolved_yaw=yaw
 if career_actions!=null:
  career_actions.restore(self);resolved_yaw=yaw
 walk.last_heading=facing;stage.living.walk=walk
 stage.pivot.position=Vector3(body.position.x,stage.SOLE_GEOMETRY.rest_pivot_y(stage.visible_footwear())*stage.pivot.scale.y,body.position.z)
 stage.spin=facing;stage.angle=facing;stage.pivot.rotation.y=facing
 stage.target=1.91
 room.set_desk_active(false)
 cam.name="FollowCamera";cam.projection=Camera3D.PROJECTION_PERSPECTIVE;cam.fov=57.;cam.near=.045;cam.far=45.
 cam.environment=stage.camera.environment.duplicate()
 cam.environment.background_color=Color("4a5b66")
 cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 add_child(cam);cam.make_current()
 var ball=SphereShape3D.new();ball.radius=.145
 query.shape=ball;query.collision_mask=1;query.exclude=[body.get_rid()];query.collide_with_areas=false
 var layer=CanvasLayer.new();layer.layer=10;add_child(layer);layer.add_child(hud)
 if career_actions==null:
  hud.leave.connect(exit_test);hud.interact.connect(use_desk)
 else:hud.interact.connect(career_game.use_nearby)
 hud.attention.connect(stage.attend_at)
 hud.orbit.connect(orbit_by);hud.zoom.connect(func(d):orbit_distance=clampf(orbit_distance+d,1.35,3.3))
 if career_actions==null:hud.toggle_daylight.connect(toggle_daylight)
 graphics_menu=stage.get("graphics")
 if is_instance_valid(graphics_menu):
  hud.graphics_button.show()
  hud.open_graphics.connect(open_graphics_panel)
 hud.set_period54(period54)
 if room.has_method("set_daylight"):room.set_daylight(evening)
 apply_daylight(1.)
 desk_ray.collision_mask=1;desk_ray.exclude=[body.get_rid()];desk_ray.collide_with_areas=false
 # Contacts are registered on the first physics tick; avoid placing the
 # camera inside unregistered room geometry on the first rendered frame.
 update_camera(0.,false)
 get_window().focus_exited.connect(on_background)
 get_window().focus_entered.connect(on_foreground)
 hud.set_desk(false,false)
 hud.open_diagnostics.connect(open_diagnostics_panel)
 set_diagnostics_enabled(is_instance_valid(graphics_menu) and bool(graphics_menu.values.get("diagnostics_enabled",false)))

func set_diagnostics_enabled(enabled:bool):
 # When disabled neither the runner, its controls, timers, nor render callbacks exist.
 if not is_instance_valid(hud):return
 hud.diagnostics_button.visible=enabled
 if not enabled and is_instance_valid(diagnostics):
  var retiring=diagnostics
  retiring.stop_for_exit()
  diagnostics=null
  remove_child(retiring)
  retiring.queue_free()
  if not leaving and (not is_instance_valid(graphics_menu) or not graphics_menu.is_menu_open()):
   hud.modal_input=false;hud.clear_input();hud.show()


func orbit_by(p:Vector2):
 yaw=wrapf(yaw-p.x*.0053,-PI,PI)
 pitch=clampf(pitch+p.y*.0036,PITCH_MIN,PITCH_MAX)
func on_background():
 _idle_dt=0.
 if is_instance_valid(diagnostics):diagnostics.interrupt("focus_lost")
 suspended=true;drive=Vector3.ZERO;desired=Vector3.ZERO;body.velocity=Vector3.ZERO;hud.clear_input()
func on_foreground():
 suspended=false;hud.clear_input()
func _notification(what):
 if not is_node_ready() or leaving:return
 if what==NOTIFICATION_APPLICATION_PAUSED:on_background()
 elif what==NOTIFICATION_APPLICATION_RESUMED:on_foreground()
 elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
  if is_instance_valid(career_game) and is_instance_valid(career_game.audio_session) and career_game.audio_session.is_game_paused():return
  if hud.controls_open():hud.close_controls()
  elif is_instance_valid(diagnostics) and (diagnostics.is_open() or diagnostics.active()):diagnostics.close()
  elif is_instance_valid(graphics_menu) and graphics_menu.is_menu_open():graphics_menu.close()
  elif career_actions!=null:career_game.go_back()
  else:exit_test()
func key_axis(neg1,pos1,neg2,pos2)->float:
 return float(Input.is_physical_key_pressed(pos1) or Input.is_key_pressed(pos2))-float(Input.is_physical_key_pressed(neg1) or Input.is_key_pressed(neg2))
func use_desk():
 if leaving or suspended or not near_desk:return
 working=not working;note_count+=1
 room.set_desk_active(working);hud.set_desk(near_desk,working)
func toggle_daylight():
 if leaving or suspended:return
 set_period54((period54+1)%3,false)

func set_period54(value:int,immediate:bool=false):
 period54=clampi(value,0,2)
 evening=period54==2
 hud.set_period54(period54)
 room.set_daylight(evening)
 if immediate:apply_daylight(1.)

func apply_daylight(alpha:float):
 var dawn:=0.
 if career_actions!=null and _clock_minute>=0:
  dawn=_clock_now.x;sunset_weight54=_clock_now.y;day_tint=_clock_now.z
  evening=day_tint>=.5
  room.set_career_ambient(dawn,day_tint)
 else:
  day_tint=lerpf(day_tint,float(evening),alpha)
  sunset_weight54=lerpf(sunset_weight54,1. if period54==1 else 0.,alpha)
  if absf(sunset_weight54-(1. if period54==1 else 0.))<.0005:sunset_weight54=1. if period54==1 else 0.
  if absf(day_tint-float(evening))<.0005:day_tint=float(evening)
 room.set_sunset_weight54(sunset_weight54)
 # Window bounce fades with daylight independently of the sunset sky.
 var lighting=1 if not is_instance_valid(graphics_menu) else graphics_menu.lighting_profile()
 var window64:float=(1.-day_tint)*(1.-sunset_weight54)*[0.,.78,1.][lighting]
 room.window_light64(window64)
 var rim64:float=sunset_weight54+.46*window64
 RenderingServer.global_shader_parameter_set("atelier_sun68",rim64)
 stage.styles.material.set_shader_parameter("room_rim54",rim64)
 for skin_mat in stage.mats.body:skin_mat.set_shader_parameter("room_rim54",rim64)
 stage.morphs.feet.material.set_shader_parameter("room_rim54",rim64)
 cam.environment.background_color=Color("647b87").lerp(Color("252c41"),day_tint).lerp(Color("bd9fab"),sunset_weight54).lerp(Color("acaca5"),dawn*.56)
 cam.environment.ambient_light_color=Color("cadff5").lerp(Color("98afd9"),day_tint).lerp(Color("ccd0e0"),sunset_weight54).lerp(Color("dee6eb"),dawn*.63)
 cam.environment.ambient_light_energy=lerpf(lerpf(.37,.285,day_tint),.29,sunset_weight54)*[1.45,1.06,1.][lighting]
 cam.environment.adjustment_enabled=true
 cam.environment.adjustment_contrast=1.038
 cam.environment.adjustment_saturation=.97+.104*sunset_weight54
 cam.environment.adjustment_brightness=1.035
 var hdr:bool=is_instance_valid(graphics_menu) and graphics_menu.forward
 if hdr:
  cam.environment.adjustment_contrast=1.065
  cam.environment.adjustment_saturation=1.04+.04*sunset_weight54
  # The tungsten practicals remain visible against the cooler evening fill.
  cam.environment.ambient_light_color=cam.environment.ambient_light_color.lerp(Color("c9c4dd"),.47*day_tint)
 var morning=[Color("ffe0bc"),Color("cbe4fb"),Color("fff0de"),Color("dfddef")]
 var dusk=[Color("ffcb99"),Color("95b9f1"),Color("85b1ef"),Color("b8a8dc")]
 var sunset=[Color("ffab65"),Color("b1bcf8"),Color("ffbd99"),Color("f1b6ac")]
 var day_gain=[1.28,.88,.84,.39]
 var night_gain=[1.03,.68,.76,.28]
 var sun_gain=[1.65,.91,.74,.34]
 for i in studio_lights.size():
  if i>=4:break
  var l:DirectionalLight3D=studio_lights[i][0]
  l.light_color=morning[i].lerp(dusk[i],day_tint).lerp(sunset[i],sunset_weight54)
  if i==0:l.light_color=l.light_color.lerp(Color("ffdab6"),dawn*.83)
  if i==0:
   var saved_basis:Basis=studio_lights[i][3]
   l.basis=saved_basis.slerp(Basis.looking_at(Vector3(.73,-.60,1.),Vector3.UP),1.-day_tint).slerp(Basis.looking_at(Vector3(.73,-.60,1.),Vector3.UP),sunset_weight54).slerp(Basis.looking_at(Vector3(-.25,-.68,1.),Vector3.UP),dawn*.54)
  # Reuse the secondary light for reflected light from the front wall.
  # At night restore its original cool backlight as the lamp takes over.
  if i==2:
   var rear64:Basis=studio_lights[i][3]
   l.basis=Basis.looking_at(Vector3(.85,-.44,-1.),Vector3.UP).slerp(rear64,day_tint)
  var coefficient=1. if not is_instance_valid(graphics_menu) else graphics_menu.light_factor(i,lighting)
  var original=float(studio_lights[i][1]) if not is_instance_valid(graphics_menu) or not graphics_menu.has_method("studio_light_base") else graphics_menu.studio_light_base(i)
  if hdr:
   coefficient*=[1.54,1.14,1.23,1.15][i]
   if i==0:coefficient*=1.+.21*day_tint-.14*sunset_weight54
  l.light_energy=original*lerpf(lerpf(day_gain[i],night_gain[i],day_tint),sun_gain[i],sunset_weight54)*coefficient
  l.visible=coefficient>0.
func open_diagnostics_panel():
 if leaving or suspended or not hud.diagnostics_button.visible:return
 if career_actions!=null and (career_game.is_modal() or career_actions.posing() or career_game.life.is_busy()):
  hud.career_notice("Диагностика доступна во время свободной прогулки.")
  return
 if is_instance_valid(graphics_menu) and graphics_menu.is_menu_open():return
 if not is_instance_valid(diagnostics):
  diagnostics=preload("res://diagnostics50.gd").new();diagnostics.roam=self;add_child(diagnostics)
 if diagnostics.is_open():diagnostics.exit_live_to_menu()
 else:diagnostics.open()
func open_graphics_panel():
 if is_instance_valid(diagnostics) and diagnostics.is_open():diagnostics.close()
 if leaving or not is_instance_valid(graphics_menu):return
 hud.clear_input();hud.modal_input=true
 graphics_menu.open()
func movement_yaw()->float:
 return yaw
var ankles68:=[-1,-1]
func contacts68():
 if ankles68[0]<0:
  ankles68=[stage.rig.find_bone("Foot.L"),stage.rig.find_bone("Foot.R")]
 if ankles68.min()<0:return
 var a:Vector3=stage.rig.to_global(stage.rig.get_bone_global_pose(ankles68[0]).origin)
 var b:Vector3=stage.rig.to_global(stage.rig.get_bone_global_pose(ankles68[1]).origin)
 # Fade a lifted foot out of the local occlusion field.
 var shoe:int=stage.visible_footwear()
 var soles=stage.SOLE_GEOMETRY
 var gap_a:float=a.y-soles.surface_at(a.x,a.z)-soles.depth(shoe,0)*stage.pivot.scale.y
 var gap_b:float=b.y-soles.surface_at(b.x,b.z)-soles.depth(shoe,1)*stage.pivot.scale.y
 RenderingServer.global_shader_parameter_set("atelier_lift68",Vector2(smoothstep(.018,.115,gap_a),smoothstep(.018,.115,gap_b)))
 RenderingServer.global_shader_parameter_set("atelier_steps68",Vector4(a.x,a.z,b.x,b.z))
# Multiple fixed ticks can precede one draw. Keep the motor at 60 Hz,
# but only present a settled standing pose once per rendered frame.
var _idle_dt:=0.0
func _present_idle():
 if _idle_dt<=0.:return
 var elapsed:=_idle_dt
 _idle_dt=0.
 if leaving or suspended:return
 stage.animate(elapsed,true)
 stage.ivory.update_pose(stage,career_actions)
 contacts68()

# Normally process runs after all fixed ticks. Pre-draw also covers a
# final tick immediately pausing the tree (and auxiliary viewports).
func _flush_hair86():
 if not leaving and is_instance_valid(stage):
  stage.hair_motion.publish_guides86()

func _process(_delta):
 _present_idle()
 _flush_hair86()

func _physics_process(dt):
 if leaving or suspended:return
 var testing=is_instance_valid(diagnostics) and diagnostics.active()
 if testing and diagnostic_modes!=null and not diagnostic_modes.character_updates_enabled():return
 var menu_open=(career_actions!=null and (career_game.is_modal() or career_actions.posing())) or hud.controls_open() or (is_instance_valid(graphics_menu) and graphics_menu.is_menu_open()) or (is_instance_valid(diagnostics) and diagnostics.modal())
 if menu_open and not hud.modal_input:hud.clear_input()
 hud.modal_input=menu_open
 var s=Vector2.ZERO if menu_open else hud.stick
 var keys=Vector2.ZERO if menu_open else Vector2(key_axis(KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT),key_axis(KEY_W,KEY_S,KEY_UP,KEY_DOWN))
 s=(s+keys).limit_length(1.)
 if testing:s=diagnostics.movement_input()
 var batch_idle:bool=not testing and not legacy_gait and career_actions!=null and not menu_open and not career_actions.posing() and s==Vector2.ZERO and drive==Vector3.ZERO and not motion.active and body.is_on_floor()
 if not batch_idle:_present_idle()
 # One sampled intent, independent of the visible pose, previous shoulder,
 # active capture and wall resolution. Diagnostic routes remain world-relative.
 desired=Vector3(s.x,0.,s.y).rotated(Vector3.UP,0. if testing else movement_yaw())
 var old=body.position
 var strength=desired.length()
 var wanted=atan2(desired.x,desired.z) if strength>INPUT_EPS else facing
 var delta_heading=angle_difference(facing,wanted)
 if not legacy_gait:motion.read_intent(strength,delta_heading)
 facing=MOTOR.step_heading(facing,wanted,dt)
 drive=MOTOR.step_velocity(drive,desired,dt)
 # Keep the optional extracted-root diagnostic usable; captured travel is NOT
 # the authority for ordinary play and never makes the stick wait for a clip.
 if not legacy_gait and motion.root_motion_debug:
  drive=motion.diagnostic_root_velocity(facing,drive)
 body.velocity.x=drive.x;body.velocity.z=drive.z
 body.velocity.y=-.7 if body.is_on_floor() else maxf(-4.,body.velocity.y-dt*9.8)
 body.move_and_slide()
 if testing:diagnostics.route_stepped()
 var actual=(body.position-old)/maxf(dt,.001)
 actual.y=0.
 if actual.length_squared()<.000001:actual=Vector3.ZERO
 # Collision displacement, not a velocity still pushing through a wall, is
 # the initial condition for the next command as well as the pose sample.
 if body.is_on_wall():drive=actual.limit_length(drive.length())
 stage.pivot.position.x=body.position.x;stage.pivot.position.z=body.position.z
 stage.pivot.position.y=stage.SOLE_GEOMETRY.rest_pivot_y(stage.visible_footwear())*stage.pivot.scale.y
 stage.angle=facing;stage.spin=facing
 if legacy_gait:walk.sync_pose(body.position,facing,actual,dt)
 else:motion.sync_physical(body.position,facing,actual,dt)
 if batch_idle and actual==Vector3.ZERO and not motion.active:
  # Bound integration steps even when Android is far behind.
  if _idle_dt+dt>.050001:_present_idle()
  _idle_dt+=dt
 else:
  _present_idle()
  stage.animate(dt,true)
  contacts68()
 if testing and career_actions!=null:
  stage.ivory.update_pose(stage)
  # Disposable benchmark route: no work, needs, autosaves, proximity UI or clock.
  if room.is_inside_tree():room.set_actor_position(body.position)
  return
 if career_actions!=null:
  career_actions.step(self,dt)
  if not batch_idle:stage.ivory.update_pose(stage,career_actions)
  if is_instance_valid(career_game.audio_session):career_game.audio_session.on_step(actual,dt,menu_open or career_actions.posing() or leaving)
  if room.is_inside_tree():room.set_actor_position(stage.pivot.position if career_actions.posing() else body.position)
  var near_key:String=career_actions.site(self)
  if near_key!=_career_near:
   _career_near=near_key
   career_game.update_nearby(near_key)
  _step_career_clock(dt)
  if not testing:update_camera(dt,true)
  return
 stage.ivory.update_pose(stage)
 if room.is_inside_tree():room.set_actor_position(body.position)
 var d=Vector2(body.position.x-desk_point.x,body.position.z-desk_point.z)
 # One may operate the desk only from its front, within reach. Hysteresis
 # keeps the context chip stable at the edge of the range.
 near_desk=d.length()<(.82 if near_desk else .69) and body.position.z>=desk_point.z-.36
 if near_desk:
  # Ray to the approach face, not the look target inside the monitor.
  # Otherwise the work surface's own collider conceals its action.
  desk_ray.from=body.position+Vector3.UP*1.03
  var face=Vector3(desk_point.x,room.desk_look.y,desk_point.z)
  desk_ray.to=room.desk_look.lerp(face,.30)
  near_desk=get_world_3d().direct_space_state.intersect_ray(desk_ray).is_empty()
 hud.set_desk(near_desk,working)
 if absf(day_tint-float(evening))>.0005 or absf(sunset_weight54-(1. if period54==1 else 0.))>.0005:apply_daylight(1.-exp(-dt*5.2))
 if not testing:update_camera(dt,true)
# Disposable motion state and a collision-safe fixed viewpoint for each run.
# User look/controls/settings are unmodified; never write a user save here.
func begin_diagnostic_session()->Dictionary:
 var pose={}
 for key in ["position","rotation","visible"]:pose[key]=stage.pivot.get(key)
 return {"actor":body.transform,"facing":facing,"yaw":yaw,"pitch":pitch,"boom":orbit_distance,
  "distance_now":distance_now,"resolved_pitch":resolved_pitch,"resolved_yaw":resolved_yaw,"shoulder":camera_shoulder,
  "camera":cam.transform,"inside":inside_avatar,"pose":pose,"time":stage.time,"spin":stage.spin,"angle":stage.angle,
  "mocap":stage.mocap,"motion":motion,"walk":walk,"evening":evening,"day_tint":day_tint,"period54":period54,"sunset_weight54":sunset_weight54,"working":working,
  "near_desk":near_desk,"note_count":note_count,"stage_focus":stage.head_focus,"chest_focus":stage.chest_focus}

func reset_diagnostic_pose()->void:
 body.position=room.spawn_point;body.velocity=Vector3.ZERO
 drive=Vector3.ZERO;desired=Vector3.ZERO
 facing=room.spawn_yaw;yaw=wrapf(facing+PI,-PI,PI);resolved_yaw=yaw
 pitch=.16;resolved_pitch=pitch;orbit_distance=2.25;distance_now=2.25;camera_shoulder=0.
 stage.time=0.;stage.head_focus=Vector2.ZERO;stage.chest_focus=0.
 stage.angle=facing;stage.spin=facing
 stage.pivot.position=Vector3(body.position.x,stage.SOLE_GEOMETRY.rest_pivot_y(stage.visible_footwear())*stage.pivot.scale.y,body.position.z)
 stage.pivot.rotation.y=facing;stage.pivot.visible=saved.visible
 if legacy_gait:
  walk=preload("res://thirdperson_walk.gd").new()
  stage.mocap=preload("res://captured_gait.gd").new()
 else:
  motion=preload("res://motion_response53.gd").new();motion.bind_bank(stage)
  walk=motion;stage.mocap=preload("res://mocap_pose48.gd").new()
 stage.living.walk=walk;walk.last_heading=facing;stage.living.gait_pose=false
 working=false;near_desk=false;hud.set_period54(period54)
 room.set_daylight(evening);room.set_desk_active(false);room.set_actor_position(body.position)
 apply_daylight(1.)
 # This nominal spawn view was verified at apartment entry. Do not pan or
 # move the view as the actor walks, so every scale renders the same angles.
 update_camera(0.,false)

func restore_diagnostic_session(snapshot:Dictionary)->void:
 if snapshot.is_empty():return
 body.transform=snapshot.actor;body.velocity=Vector3.ZERO
 drive=Vector3.ZERO;desired=Vector3.ZERO
 facing=snapshot.facing;yaw=snapshot.yaw;pitch=snapshot.pitch;orbit_distance=snapshot.boom
 distance_now=snapshot.distance_now;resolved_pitch=snapshot.resolved_pitch;resolved_yaw=snapshot.resolved_yaw;camera_shoulder=snapshot.shoulder
 cam.transform=snapshot.camera;inside_avatar=snapshot.inside
 for key in snapshot.pose:stage.pivot.set(key,snapshot.pose[key])
 stage.time=snapshot.time;stage.spin=snapshot.spin;stage.angle=snapshot.angle
 stage.head_focus=snapshot.stage_focus;stage.chest_focus=snapshot.chest_focus
 stage.mocap=snapshot.mocap;motion=snapshot.motion;walk=snapshot.walk;stage.living.walk=walk
 period54=snapshot.get("period54",0);sunset_weight54=snapshot.get("sunset_weight54",0.);evening=snapshot.evening;day_tint=snapshot.day_tint;working=snapshot.working;near_desk=snapshot.near_desk;note_count=snapshot.note_count
 room.set_daylight(evening);room.set_desk_active(working);room.set_actor_position(body.position)
 apply_daylight(0.);hud.set_period54(period54);hud.set_desk(near_desk,working);hud.clear_input()

func update_camera(dt:float,physics_ready:bool):
 var origin=body.position+Vector3.UP*(TARGET_HEIGHT*stage.pivot.scale.y)
 # Yaw and pitch belong to the look finger alone. A blocker may shorten
 # the boom or translate the camera and focus TOGETHER; it cannot redirect
 # the look axis nor become a new movement basis when the next finger lands.
 resolved_yaw=yaw
 resolved_pitch=pitch
 var dir=arm_direction(yaw,pitch)
 var safe=orbit_distance
 if physics_ready:
  var nominal=cast_boom(origin,yaw,pitch)
  # In doorways keep the face/torso out of the near plane by lifting the
  # focus towards the right shoulder. Cast the short diagonal path FIRST:
  # decors and door headers cannot let the secondary cast start behind them.
  var crowd=1.-smoothstep(.26,.86,nominal)
  var gain=1.-exp(-dt*(18. if crowd>camera_shoulder else 9.))
  camera_shoulder=lerpf(camera_shoulder,crowd,gain)
  if camera_shoulder<.002 and crowd==0.:camera_shoulder=0.
  safe=nominal
  if camera_shoulder>0.:
   var shift=(Vector3(cos(yaw),0.,-sin(yaw))*.31+Vector3.UP*.60)*camera_shoulder
   var length_safe=sweep_distance(origin,shift)
   if length_safe>.001:
    origin+=shift.normalized()*length_safe
    safe=cast_boom(origin,yaw,pitch)
 if safe<distance_now or dt<=0.:distance_now=safe
 else:distance_now=lerpf(distance_now,safe,1.-exp(-dt*9.))
 cam.global_position=origin+dir*distance_now
 # Explicit axis also handles zero clearance without look_at(eye,eye).
 cam.global_basis=Basis.looking_at(-dir,Vector3.UP)
 # An ultra-tight corner may temporarily occlude the whole silhouette;
 # preserve the near clipping plane rather than displaying hair from within.
 var offset=cam.global_position-body.position
 var radial=Vector2(offset.x,offset.z).length()
 inside_avatar=radial<(.30 if inside_avatar else .25) and offset.y<stage.pivot.scale.y*(1.79 if inside_avatar else 1.76)
 stage.pivot.visible=saved.visible and not inside_avatar
func arm_direction(az:float,elevation:float)->Vector3:
 return Vector3(sin(az)*cos(elevation),sin(elevation),cos(az)*cos(elevation))
func cast_boom(origin:Vector3,az:float,elevation:float)->float:
 return sweep_distance(origin,arm_direction(az,elevation)*orbit_distance)
func sweep_distance(origin:Vector3,displacement:Vector3)->float:
 var span=displacement.length()
 if span<.00001:return 0.
 query.transform=Transform3D(Basis.IDENTITY,origin)
 query.motion=displacement;query.margin=.009
 var cast=get_world_3d().direct_space_state.cast_motion(query)
 if cast.size()==2 and cast[0]<1.:return maxf(0.,span*cast[0]-.022)
 return span
func exit_test():
 _flush_hair86()
 RenderingServer.global_shader_parameter_set("atelier_sun68",0.)
 RenderingServer.global_shader_parameter_set("atelier_steps68",Vector4(99,99,99,99))
 if leaving:return
 leaving=true
 if is_instance_valid(diagnostics):diagnostics.stop_for_exit()
 set_physics_process(false);hud.clear_input();hud.hide()
 stage.roam=null;stage.living.walk=old_walk;stage.mocap=old_mocap
 stage.living.gait_pose=false
 stage.mocap.tracked_height=false;stage.mocap.last_plan=-1
 stage.angle=saved.angle;stage.spin=saved.spin;stage.target=saved.target;stage.aim=saved.aim
 stage.pivot.visible=saved.visible;stage.pivot.transform=saved.pivot
 stage.camera.transform=saved.camera;stage.camera.size=saved.size;stage.camera.make_current()
 stage.styles.material.set_shader_parameter("room_rim54",0.)
 for skin_mat in stage.mats.body:skin_mat.set_shader_parameter("room_rim54",0.)
 stage.morphs.feet.material.set_shader_parameter("room_rim54",0.)
 for info in studio_lights:
  info[0].light_energy=info[1];info[0].light_color=info[2];info[0].basis=info[3]
 if is_instance_valid(graphics_menu):graphics_menu.apply_studio()
 for n in hidden:
  if is_instance_valid(n):n.show()
 stage.panel.root.show();stage.set_process(saved.processing)
 queue_free()
