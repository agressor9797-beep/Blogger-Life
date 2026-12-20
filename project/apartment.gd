extends Node3D
const ZONES=["Общий вид","Кровать","Рабочий стол","Кухня","Ванная"]
# Focus, vertical framing, yaw and downward tilt for the cutaway.
const VIEWS=[
 [Vector3(0,.98,-.06),6.77,.326,.51],
 [Vector3(-2.06,.94,-.92),3.41,.52,.38],
 [Vector3(.0,.87,-1.34),2.98,.36,.38],
 [Vector3(1.97,.94,-1.64),3.21,-.19,.38],
 [Vector3(2.32,.87,.88),3.38,-.27,.55],
 [Vector3(-.493,.862,-.04),2.56,.5,.218]]
var stage
var room
var cam=Camera3D.new()
var hud=Control.new()
var material=ShaderMaterial.new()
var lights=[]
var desk_light=OmniLight3D.new()
const NEAR=5
const PINS=[Vector3(-.5,0,.7),Vector3(-2.51,.97,-.89),Vector3(-.25,1.30,-1.34),Vector3(1.7,1.33,-1.67),Vector3(2.39,1.45,.84)]
var pins=[]
var overview
var action
var desk_sets=[]
var lamp=OmniLight3D.new()
var key_state=[]
var drag_start=Vector2.ZERO
var dragging=false
var rotated=false
var yaw=0.
var zoom=1.
var fingers={}
var distance=0.
var focus=Vector3.ZERO
var tilt=0.
var radius=0.

var clock_button
var evening=false
var zone=0
var movement:Tween
var saved=[]
var panel
var title
var walk
var following=false
const ROUTE_NAMES=["на ковёр","к кровати","к столу","на кухню","в ванную"]

func setup(scene):
 stage=scene
 walk=stage.living.walk
 panel=stage.panel
 room=preload("res://data/starter.glb").instantiate()
 add_child(room)
 # Reversible, static dressing: never changes the selection volumes or walking graph.
 # The original MeshInstance AABBs keep the old picking/route semantics. Do not
 # hide them: the original still answers taps, but draws neither mesh nor shadow.
 for proxy_name in ["Bed","Desk","Window"]:
  room.get_node(proxy_name).layers=0
  room.get_node(proxy_name).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var craft=preload("res://data/atelier_room/alcove38.glb").instantiate()
 room.add_child(craft)
 var armoire=craft.get_node("ArmoireTrim")
 armoire.reparent(room.get_node("Storage"),false)
 # The old wall damage was made of free-floating paint chips casting square shadows.
 room.get_node("Wear").hide()
 material.shader=preload("res://starter.gdshader")
 material.set_shader_parameter("grain",preload("res://data/wear.png"))
 material.set_shader_parameter("oak",preload("res://data/atelier_room/oak_relief.png"))
 for part in room.find_children("*","MeshInstance3D",true,false):
  part.material_override=material
 for light in stage.get_children():
  if light is DirectionalLight3D:lights.append([light,light.light_energy,light.light_color])
 add_child(cam)
 var city=preload("res://city_portal.gd").new()
 add_child(city)
 city.setup(self,cam,material)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.environment=stage.camera.environment.duplicate()
 add_child(desk_light)
 desk_light.position=Vector3(-.56,1.07,-1.86)
 desk_light.light_color=Color("ffbc79")
 desk_light.omni_range=2.35
 panel.add_child(hud)
 hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(resize)
 for night in [false,true]:
  var decor=preload("res://desk_set.gd").new()
  add_child(decor)
  decor.prepare(night)
  desk_sets.append(decor)
 add_child(lamp)
 lamp.omni_range=2.6
 panel.button(hud,"‹   Образ",26,23,148,56,false,21).pressed.connect(exit_room)
 clock_button=panel.button(hud,"Вечер",1086,23,168,56,false,20)
 clock_button.pressed.connect(toggle_time)
 overview=panel.button(hud,"Вся квартира",26,637,205,58,false,20)
 overview.pressed.connect(toggle_view)
 action=panel.button(hud,"К столу",1042,637,212,58,true,21)
 action.pressed.connect(primary)
 title=panel.label(hud,"",455,23,370,54,21,panel.paper,true)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_stylebox_override("normal",panel.box(Color("152536dd"),26))
 for i in 5:
  var label=["Ковёр","Кровать","Стол","Кухня","Ванная"][i]
  var b=panel.button(hud,label,0,0,126,56,i==2,19)
  b.pressed.connect(go.bind(i))
  pins.append(b)
 resize()

func primary():
 go(2 if walk.node==0 else 0)

func toggle_view():
 if zone==0:
  focus_zone(NEAR if walk.node==0 or following else walk.node)
 else:focus_zone(0)

func go(index):
 if index==zone and not walk.active and walk.node==index:
  focus_zone(0)
  return
 walk.request(index)
 following=walk.active
 if following:
  focus_zone(NEAR)
  title.text="Иду "+ROUTE_NAMES[index]
 else:focus_zone(index if index!=0 else NEAR)

func _process(dt):
 if not visible:return
 var p=stage.pivot.position
 material.set_shader_parameter("one_position",Vector2(p.x,p.z))
 lamp.position=p+Vector3(.68,1.7,1.15)
 if following and not walk.active:
  following=false
  focus_zone(walk.node if walk.node!=0 else NEAR)
 if following and zone==NEAR:
  focus=focus.lerp(Vector3(p.x,.92,p.z-.17),1.-exp(-dt*6.))
  room.get_node("Bath").visible=p.x>1.22 and p.z>.45
  if not movement or not movement.is_running():apply_view()
 if zone==0:
  for i in pins.size():
   pins[i].position=cam.unproject_position(PINS[i])-hud.position-pins[i].size*.5
   pins[i].visible=not movement or not movement.is_running()

func resize():
 hud.position=panel.root.position

func enter():
 walk.reset()
 walk.base_y=stage.pivot.position.y
 saved=[stage.angle,stage.spin,stage.pivot.position,stage.target]
 panel.preview(false)
 panel.drag=false
 panel.touches.clear()
 panel.root.hide()
 hud.show()
 key_state=[stage.key_light.directional_shadow_max_distance,stage.key_light.shadow_opacity,stage.key_light.shadow_bias,stage.key_light.shadow_normal_bias]
 stage.angle=.34
 stage.spin=stage.angle
 stage.target=1.91
 stage.pivot.position=Vector3(-.49,saved[2].y+.028,.43)
 for part in stage.get_children():
  if part is MeshInstance3D:part.hide()
 stage.disc.hide()
 for bg in stage.camera.get_children():bg.hide()
 show()
 cam.make_current()
 focus_zone(NEAR,true)

func exit_room():
 dragging=false
 fingers.clear()
 walk.reset()
 following=false
 title.text="Первая квартира"
 if movement:movement.kill()
 stage.camera.make_current()
 for part in stage.get_children():
  if part is MeshInstance3D:part.show()
 stage.disc.show()
 for bg in stage.camera.get_children():bg.show()
 for entry in lights:
  entry[0].light_energy=entry[1]
  entry[0].light_color=entry[2]
 stage.key_light.directional_shadow_max_distance=key_state[0]
 stage.key_light.shadow_opacity=key_state[1]
 stage.key_light.shadow_bias=key_state[2]
 stage.key_light.shadow_normal_bias=key_state[3]
 stage.angle=saved[0]
 stage.spin=saved[1]
 stage.pivot.position=saved[2]
 stage.target=saved[3]
 panel.root.show()
 hud.hide()
 hide()

func focus_zone(index,instant=false):
 zone=index
 room.get_node("Bath").visible=index not in [NEAR,1,2,3]
 room.get_node("Storage").visible=index not in [NEAR,1]
 for b in pins:b.hide()
 title.visible=following
 overview.text="К One" if index==0 else "Вся квартира"
 action.visible=not following and index!=0
 action.text="К столу   ›" if walk.node==0 else "На ковёр   ›"
 var view=VIEWS[index]
 focus=view[0]
 radius=view[1]
 tilt=view[3]
 yaw=view[2]
 zoom=1.
 if following and index==NEAR:
  focus=Vector3(stage.pivot.position.x,.92,stage.pivot.position.z-.17)
  radius=3.48
  yaw=.08
  tilt=.33
 set_time()
 if movement:movement.kill()
 if instant:apply_view()
 else:
  movement=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
  movement.tween_property(cam,"transform",camera_pose(),.45)
  movement.tween_property(cam,"size",radius,.45)

func camera_pose():
 var basis=Basis.from_euler(Vector3(-tilt,yaw,0))
 return Transform3D(basis,focus+basis.z*10.)

func apply_view():
 cam.transform=camera_pose()
 cam.size=radius*zoom

func toggle_time():
 evening=not evening
 set_time()

func set_time():
 clock_button.text="Включить день" if evening else "Включить вечер"
 clock_button.add_theme_font_size_override("font_size",17)
 var mode=1 if evening else (2 if zone==0 else 0)
 for i in 2:desk_sets[i].visible=i==int(evening)
 material.set_shader_parameter("night",float(evening))
 material.set_shader_parameter("mode",mode)
 lamp.light_energy=0. if stage.state.quality==0 else (.81 if evening else .58)
 lamp.light_color=Color("ffdebe" if evening else "ffedd4")
 stage.key_light.directional_shadow_max_distance=18.
 stage.key_light.shadow_opacity=[.16,.06,.36][mode]
 var e=cam.environment
 e.background_color=Color(["223742","202443","233e46"][mode])
 e.ambient_light_color=Color(["c4d6e8","a4b9fc","daebff"][mode])
 e.ambient_light_energy=[.42,.30,.57][mode]
 desk_light.light_energy=[.27,1.32,.42][mode]
 var intensities=[[.49,.18,.58,.14],[.19,.13,.55,.49],[.5,.20,.46,.17]][mode]
 var colors=[["ffecd9","b6cee4","ffcb89","ffdabe"],["fbd9d1","94ceff","67fffb","f685a5"],["fff4e0","b9dbe6","ffdc94","ffdac7"]][mode]
 var j=0
 for entry in lights:
  var light=entry[0]
  light.light_color=Color(colors[j])
  light.light_energy=intensities[j]
  j+=1
 # This switch is only for the controlled photographic comparison. Day and evening keep
 # the old source transforms; changes redistribute their contributions and soften fill.
 var production=OS.get_environment("ATELIER_REFERENCE_LIGHTS")!="1"
 material.set_shader_parameter("relit",float(production))
 if production:
  # Near contacts on furniture/One. Reduce peter-panning without adding extra
  # shadow-casting lights, passes or screen-space effects on mobile.
  stage.key_light.shadow_bias=.044
  stage.key_light.shadow_normal_bias=.74
  stage.key_light.shadow_opacity=[.47,.33,.49][mode]
  e.ambient_light_energy=[.34,.26,.39][mode]
  desk_light.light_energy=[.22,.86,.23][mode]
  lamp.light_energy=0. if stage.state.quality==0 else (.35 if evening else .26)
  var shaped=[[.60,.17,.42,.11],[.29,.12,.28,.23],[.62,.16,.35,.11]][mode]
  var bounced=[["fff0dc","c8d9e6","ffe4bd","f4d7be"],["ffe0c6","a6bbd5","a7c3ce","e9bb9e"],["ffedda","c6d9e7","f4dfbb","f4d9c3"]][mode]
  for k in lights.size():
   lights[k][0].light_energy=shaped[k]
   lights[k][0].light_color=Color(bounced[k])

# Ray tests only on tap. No physics shapes or collisions on the editor rig.
func zone_at(screen_pos):
 var origin=cam.project_ray_origin(screen_pos)
 var direction=cam.project_ray_normal(screen_pos)
 var nearest=INF
 var selected=0
 for i in range(1,ZONES.size()):
  var part=room.get_node(["","Bed","Desk","Kitchen","Bath"][i])
  if not part.visible:continue
  var hit=(part.global_transform*part.get_aabb()).intersects_ray(origin,direction)
  if hit!=null and origin.distance_to(hit)<nearest:
   selected=i
   nearest=origin.distance_to(hit)
 return selected

func zoom_by(factor):
 if movement:movement.kill()
 zoom=clampf(zoom*factor,.48 if zone!=0 else .86,1.12)
 apply_view()

func _input(event):
 if not visible:return
 if event is InputEventScreenTouch:
  if event.pressed:fingers[event.index]=event.position
  else:fingers.erase(event.index)
  distance=0.
  if fingers.size()>1:
   dragging=false
   rotated=true
 elif event is InputEventScreenDrag and fingers.has(event.index):
  fingers[event.index]=event.position
  if fingers.size()==2:
   var points=fingers.values()
   var d=points[0].distance_to(points[1])
   if distance>5. and d>5.:zoom_by(distance/d)
   distance=d

func _unhandled_input(event):
 if not visible:return
 if event.is_action_pressed("ui_cancel"):
  exit_room()
 elif event is InputEventMouseButton:
  if event.pressed and event.button_index in [4,5]:zoom_by(.88 if event.button_index==4 else 1.14)
  if event.button_index!=1:return
  if event.pressed:
   drag_start=event.position
   dragging=fingers.size()<2
   rotated=false
  else:
   if dragging and not rotated:
    var selected=zone_at(event.position)
    if selected!=0:go(selected)
    elif zone!=0:focus_zone(0)
   dragging=false
 elif event is InputEventMouseMotion and dragging and event.button_mask&1:
  if drag_start.distance_to(event.position)>10.:rotated=true
  if rotated:
   if movement:movement.kill()
   var limit=.23 if zone==0 else .39
   yaw=clampf(yaw-event.relative.x*.004,VIEWS[zone][2]-limit,VIEWS[zone][2]+limit)
   apply_view()
