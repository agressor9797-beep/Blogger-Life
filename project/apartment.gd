extends Node3D
const ZONES=["Общий вид","Кровать","Рабочий стол","Кухня","Ванная"]
# Focus, vertical framing, yaw and downward tilt for the cutaway.
const VIEWS=[
 [Vector3(0,.92,-.23),6.08,.17,.48],
 [Vector3(-2.06,.94,-.92),3.41,.52,.38],
 [Vector3(-.21,1.05,-1.54),2.67,.36,.38],
 [Vector3(1.97,1.14,-1.64),3.21,-.19,.38],
 [Vector3(2.32,.87,.88),3.38,-.27,.55]]
var stage
var room
var cam=Camera3D.new()
var hud=Control.new()
var material=ShaderMaterial.new()
var lights=[]
var desk_light=OmniLight3D.new()
var buttons=[]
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
 material.shader=preload("res://starter.gdshader")
 material.set_shader_parameter("grain",preload("res://data/wear.png"))
 for part in room.find_children("*","MeshInstance3D",true,false):
  part.material_override=material
 for light in stage.get_children():
  if light is DirectionalLight3D:lights.append([light,light.light_energy,light.light_color])
 add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.environment=stage.camera.environment.duplicate()
 add_child(desk_light)
 desk_light.position=Vector3(-.56,1.07,-1.86)
 desk_light.light_color=Color("ffbc79")
 desk_light.omni_range=2.35
 panel.add_child(hud)
 hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(resize)
 panel.button(hud,"‹  В редактор",24,19,167,49,false,19).pressed.connect(exit_room)
 clock_button=panel.button(hud,"Включить вечер",1057,19,199,49,false,18)
 clock_button.pressed.connect(toggle_time)
 var plaque=Panel.new()
 plaque.add_theme_stylebox_override("panel",panel.box(Color("172532ed"),21))
 panel.place(hud,plaque,500,17,280,48)
 title=panel.label(hud,"Первая квартира",465,15,350,50,25,panel.paper,true)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 for i in ZONES.size():
  var b=panel.button(hud,ZONES[i],170+i*190,650,180,52,false,19)
  if i==0:b.pressed.connect(focus_zone.bind(0))
  else:b.pressed.connect(go.bind(i))
  buttons.append(b)
 panel.button(hud,"На ковёр",24,82,167,44,false,18).pressed.connect(go.bind(0))
 resize()

func go(index):
 if index==zone and not walk.active and walk.node==index:
  focus_zone(0)
  return
 walk.request(index)
 following=walk.active
 if following:
  if zone!=0:focus_zone(0)
  title.text="Иду "+ROUTE_NAMES[index]
 else:focus_zone(index)

func _process(_dt):
 if not visible:return
 var p=stage.pivot.position
 material.set_shader_parameter("one_position",Vector2(p.x,p.z))
 # Cut away the partition before it can obscure the final kitchen steps.
 if following and zone==0 and walk.destination==3 and p.x>1.03 and p.z<-.3:
  focus_zone(3)
 if following and not walk.active:
  following=false
  title.text="Первая квартира"
  if zone!=walk.node:focus_zone(walk.node)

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
 stage.angle=-.08
 stage.spin=stage.angle
 stage.target=1.91
 stage.pivot.position=Vector3(-.49,saved[2].y+.028,.43)
 for part in stage.get_children():
  if part is MeshInstance3D:part.hide()
 stage.disc.hide()
 for bg in stage.camera.get_children():bg.hide()
 show()
 cam.make_current()
 set_time()
 focus_zone(0,true)

func exit_room():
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
 stage.angle=saved[0]
 stage.spin=saved[1]
 stage.pivot.position=saved[2]
 stage.target=saved[3]
 panel.root.show()
 hud.hide()
 hide()

func focus_zone(index,instant=false):
 zone=index
 room.get_node("Bath").visible=index!=3
 room.get_node("Storage").visible=index!=1
 for i in buttons.size():
  var selected=i==zone
  buttons[i].add_theme_stylebox_override("normal",panel.box(panel.mint if selected else Color("243141"),15))
  buttons[i].add_theme_color_override("font_color",panel.ink if selected else panel.paper)
 var view=VIEWS[index]
 var basis=Basis.from_euler(Vector3(-view[3],view[2],0))
 var goal=Transform3D(basis,view[0]+basis.z*10.)
 if movement:movement.kill()
 if instant:
  cam.transform=goal
  cam.size=view[1]
 else:
  movement=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
  movement.tween_property(cam,"transform",goal,.54)
  movement.tween_property(cam,"size",view[1],.54)

func toggle_time():
 evening=not evening
 set_time()

func set_time():
 clock_button.text="Включить день" if evening else "Включить вечер"
 material.set_shader_parameter("night",float(evening))
 cam.environment.background_color=Color("151927" if evening else "25343c")
 cam.environment.ambient_light_energy=.31 if evening else .48
 cam.environment.ambient_light_color=Color("b5c9ff" if evening else "fff1df")
 desk_light.light_energy=1.28 if evening else .13
 for entry in lights:
  entry[0].light_energy=entry[1]*(.54 if evening else .87)
  entry[0].light_color=Color("9ab4ed") if evening else entry[2]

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

func _unhandled_input(event):
 if not visible:return
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var selected=zone_at(event.position)
  if selected!=0:go(selected)
  elif zone!=0:focus_zone(0)
 elif event.is_action_pressed("ui_cancel"):
  exit_room()
