extends Node3D
## Atelier #46, third-person apartment. Coordinates in metres, +Y up, +Z to entrance.
## Floors share metrological zero for the existing Mocap / shoe-specific Foot IK.
## World geometry uses collision layer 1 for both the actor and orbit probe.
var spawn_point := Vector3(.38,0,1.02)
var spawn_yaw := PI
var desk_point := Vector3(.32,0,-.98)
var desk_look := Vector3(.19,1.17,-1.87)
var bedroom_door := Vector3(-1.42,0,.55)
var bedside_point := Vector3(-2.07,0,.46)
var kitchen_point := Vector3(1.87,0,-.58)
var bathroom_door := Vector3(2.05,0,2.22)
var bathroom_point := Vector3(3.13,0,2.22)
var entry_point := Vector3(.25,0,3.17)
var door_point := Vector3(-1.42,0,.55)
const CEILING := 2.91
const WEST := -4.78
const EAST := 4.78
const NORTH := -2.20
const SOUTH := 4.02
const PALETTE := {
	"plaster":["b4b4a4",2],"bedroom":["bac1ae",2],"bath":["b7c8bb",2],"ceiling":["d9d3c3",2],
	"walnut":["98715b",1],"shell":["ded7be",2],"base":["7f8b80",2],"bead":["cfc6ac",2],
	"sage":["768c81",2],"tile":["aac2b8",7],"tile_dark":["758f86",7],"grout":["b1b8a9",2],
	"brass":["b8a377",5],"ebony":["514642",1],"lens":["f5e1b5",6],
}
var _lighting87:=preload("res://room_lighting87.gd").new()
var _receivers87:=preload("res://room_receivers87.gd").new()
var _configured87:=false
var room_material := ShaderMaterial.new()
# #51: split opaque architecture from the only material that can discard a rear
# pane. Let the depth/tiler reject hidden fragments before evaluating the BRDF.
# Keep the original material on panes and a CLI baseline path for comparisons.
var _fast51 := not ("--reference-room-50" in OS.get_cmdline_user_args())
var _furniture51 := ShaderMaterial.new()
var _joinery51 := ShaderMaterial.new()
var _plaster51 := ShaderMaterial.new()
# This variant shares the existing floor batches, normal map and contact field.
var _floor88:=ShaderMaterial.new()
var _floor_ok88:=not ("--reference-floor87" in OS.get_cmdline_user_args())
var _variants51: Array[ShaderMaterial] = []
# Keep geometry *recipes*, not duplicate meshes or GPU buffers. A/B rebuilds only
# the static renderer; collisions, camera, character, lights and route are untouched.
var _boxes51: Array[Array] = []
var _draw_nodes51: Array[MeshInstance3D] = []
var _eligible_fixture51: Array[MeshInstance3D] = []
var _replaying51 := false
var _city_material := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _ring := MeshInstance3D.new()
var _solids := StaticBody3D.new()
var _batches: Dictionary = {}
# #86 Only the eight *opaque structural partition* sections are occluders.
# No approximations for furniture, doors/windows, actor, shadows or mirror.
# Quad centers lie inside their measured solids; shrink all edges slightly.
var _room_occlusion_owned86 := false
var _room_occlusion86: OccluderInstance3D
var _unit_box: Array = []
var _practicals: Array[OmniLight3D] = []
var career_cycle:=false
var _phase_night:=0.
var _dawn56:=0.
var _evening := false
var _lighting := 1
var _exterior: Node3D
var _sunset54 := 0.
var _kitchen_instance55: MeshInstance3D
var _kitchen_original55: Mesh
var _kitchen_sunset55: Mesh
var _portal_visible54 := true
var _new_sky54: Node3D
var _worktop55:=preload("res://workbench55.gd").new()
var _rug_instance55: MeshInstance3D
var _rug_original55: Mesh
var _rug_jacquard55: Mesh
var _last_city_pose := Transform3D()
var _last_city_size := Vector2.ZERO
var _last_city_fov := -1.
const APERTURES := [
	[Vector3(-4.3,.80,-2.31),Vector3(-2.40,.80,-2.31),Vector3(-4.3,2.44,-2.31),Vector3(-2.40,2.44,-2.31)],
	[Vector3(-1.13,.80,-2.31),Vector3(.45,.80,-2.31),Vector3(-1.13,2.44,-2.31),Vector3(.45,2.44,-2.31)],
]
var _recording := false

func _can_occlude86() -> bool:
	# Godot 4.5.1's standard ARMv7 export has no Embree backend.
	return career_cycle and not (OS.has_feature("mobile") and OS.has_feature("32")) and not ("--no-room-occlusion86" in OS.get_cmdline_user_args())

func _enter_tree() -> void:
	# Never touch a shared viewport's preexisting preference, or run in the
	# editor/gallery. When diagnostic modes detach the room this restores it.
	if _can_occlude86():
		var vp:=get_viewport()
		if vp!=null and not vp.use_occlusion_culling:
			vp.use_occlusion_culling=true
			_room_occlusion_owned86=true

func _exit_tree() -> void:
	if _room_occlusion_owned86:
		var vp:=get_viewport()
		if vp!=null:vp.use_occlusion_culling=false
		_room_occlusion_owned86=false

func _add_partition_occluders86()->void:
	var oc:=ArrayOccluder3D.new()
	var vertices:=PackedVector3Array()
	var indices:=PackedInt32Array()
	# Plane axis, constant plane distance, horizontal span, vertical span.
	# The bedroom/bathroom partition endpoints replicate _partition() below.
	# Rectangle is an inward subset of the solid wall, never the collision
	# volume (the rear wall's collider includes glass, and is NOT used).
	for rect in [
		[0,bedroom_door.x,NORTH,bedroom_door.z-.71-.068,0.,CEILING],
		[0,bedroom_door.x,bedroom_door.z+.71+.068,2.43,0.,CEILING],
		[0,bedroom_door.x,bedroom_door.z-.71,bedroom_door.z+.71,2.38,CEILING],
		[2,2.43,WEST,bedroom_door.x,0.,CEILING],
		[0,bathroom_door.x,.80,bathroom_door.z-.73-.068,0.,CEILING],
		[0,bathroom_door.x,bathroom_door.z+.73+.068,SOUTH,0.,CEILING],
		[0,bathroom_door.x,bathroom_door.z-.73,bathroom_door.z+.73,2.38,CEILING],
		[2,.80,bathroom_door.x,EAST,0.,CEILING],
	]:
		var first:=vertices.size()
		var horizontal:=2 if int(rect[0])==0 else 0
		for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
			var p:=Vector3.ZERO
			p[int(rect[0])]=float(rect[1]);p[horizontal]=float(rect[2+corner.x])+(.025 if corner.x==0 else -.025)
			p.y=float(rect[4+corner.y])+(.025 if corner.y==0 else -.025)
			vertices.append(p)
		indices.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
	oc.set_arrays(vertices,indices)
	_room_occlusion86=OccluderInstance3D.new()
	_room_occlusion86.name="SolidInteriorWalls86"
	_room_occlusion86.occluder=oc
	add_child(_room_occlusion86)

func _ready() -> void:
	_solids.name = "WorldSolids_Layer1"
	_solids.collision_layer = 1
	_solids.collision_mask = 0
	add_child(_solids)
	room_material.shader = preload("res://apartment46_finish.gdshader")
	room_material.set_shader_parameter("grain",preload("res://data/wear.png"))
	room_material.set_shader_parameter("oak",preload("res://data/atelier_room/oak_relief.png"))
	_furniture51.shader = preload("res://room_opaque51.gdshader")
	_joinery51.shader = preload("res://room_joinery51.gdshader")
	_plaster51.shader = preload("res://room_plaster51.gdshader")
	_variants51 = [_furniture51,_joinery51,_plaster51]
	var floor_shader:=Shader.new()
	floor_shader.code="#define FLOOR88\n"+_joinery51.shader.code
	_floor88.shader=floor_shader
	_variants51.append(_floor88)
	for mat in _variants51:
		if mat!=_floor88:mat.set_shader_parameter("grain",preload("res://data/wear.png"))
		if mat!=_plaster51:
			mat.set_shader_parameter("oak",preload("res://data/atelier_room/oak_relief.png"))
	for mat in [room_material,_furniture51,_joinery51,_plaster51,_floor88]:
		mat.set_shader_parameter("static_floor_field_u",preload("res://data/ultra/static_floor.png"))
		mat.set_shader_parameter("sun_depth54",preload("res://data/sunset54/sun_depth.png"))
		if mat!=_plaster51:
			mat.set_shader_parameter("oak54",preload("res://data/atelier_room/oak54.png"))
			if mat==room_material or mat==_furniture51:
				mat.set_shader_parameter("kilim55",preload("res://data/sunset55/kilim55.png"))
			mat.set_shader_parameter("weave54",preload("res://data/atelier_room/weave54.png"))
	set_actor_position(spawn_point)
	_unit_box=BoxMesh.new().get_mesh_arrays()
	_furnished_room()
	_build_floor()
	_build_shell()
	if _can_occlude86():_add_partition_occluders86()
	# Paired prints in shallow oak frames, incorporated in existing opaque batches.
	for side67 in 2:
		var wall67:float=-4.78 if side67==0 else -1.36
		for i67 in 2:
			var z67:float=-1.36+.63*i67
			_box(Vector3(wall67+.009,1.60,z67),Vector3(.021,.76,.60),"walnut")
			_paint_box("shell",Vector3(wall67+.021,1.60,z67),Vector3(.004,.71,.55),Color.WHITE,81+i67)
	# Compact spice shelf above the free end of the splashback.
	_box(Vector3(2.245,1.688,-2.085),Vector3(.51,.033,.23),"walnut")
	for k67 in 3:
		var x67:=2.097+.148*k67
		var h67:float=[.21,.163,.136][k67]
		var enamel67:=Color(["305855","e4c992","a85537"][k67])
		_paint_box("shell",Vector3(x67,1.705+h67*.5,-2.07),Vector3(.119,h67,.134),enamel67,7)
		_box(Vector3(x67,1.714+h67,-2.07),Vector3(.126,.018,.14),"walnut")
		_box(Vector3(x67,1.729+h67,-2.07),Vector3(.037,.013,.031),"brass")
		_paint_box("shell",Vector3(x67,1.71+h67*.55,-2.001),Vector3(.074,.042,.005),Color("f7e6be"),0)
		_paint_box("shell",Vector3(x67,1.71+h67*.55,-1.997),Vector3(.040,.006,.003),enamel67,0)
	# Narrow opal diffuser fixed underneath the two existing upper units.
	# Unified into the existing furniture material/opaque batch, not a light.
	_paint_box("shell",Vector3(1.33,1.588,-1.815),Vector3(1.15,.011,.029),Color("fff0cf"),10)
	_finish_architecture()
	_desk_fixture()
	_worktop55.bind(preload("res://sunset_decor54.gd").install(self))
	_new_sky54=preload("res://sunset_city54.gd").new()
	_new_sky54.name="City54OutsideWindows"
	add_child(_new_sky54)
	if career_cycle:
		_lighting87.configure(self,[room_material,_furniture51,_joinery51,_worktop55.new_mat,_floor88])
		_configured87=true
		_rebuild_receivers87()
		set_optimized_lighting87(not ("--reference-lighting86" in OS.get_cmdline_user_args()))
	set_sunset_weight54(0.)
	set_daylight(false)
	if career_cycle:
		var mirror=preload("res://data/atelier_mirror/bedroom_mirror.gd").new()
		mirror.name="BedroomMirror"
		add_child(mirror)
		mirror.setup(get_parent())

func _furnished_room() -> void:
	var room: Node3D = load("res://data/starter.glb").instantiate()
	room.name = "AtelierOriginalFurniture"
	add_child(room)
	for n in ["Bed","Desk","Wear","Window","Walls","Floor","Bath","Entry"]:
		# These cuts are preview-only source nodes, not active player assets.
		# Release their unneeded SubResources rather than retaining hidden meshes.
		room.get_node(n).free()
	var finished: Node3D = preload("res://data/atelier_room/alcove38.glb").instantiate()
	room.add_child(finished)
	finished.get_node("AlcoveBed").position.x = -.87
	finished.get_node("ArmoireTrim").position = Vector3(-1.25,0,.12)
	room.get_node("Storage").position = Vector3(-1.25,0,.12)
	# Refit an original curtain/frame mesh to each differently sized aperture.
	# City is ACTUAL perspective geometry; original backdrop faces aren't drawn.
	var window: MeshInstance3D = finished.get_node("WindowDressing")
	var study: MeshInstance3D = window.duplicate()
	finished.add_child(study)
	study.name = "StudioWindow"
	study.scale.x = .83
	study.position.x = -.34+1.75*.83
	window.name = "BedroomWindow"
	window.position.x = -1.60
	# Preserve the handwoven rug without putting a step under the actor.
	room.get_node("Rug").scale.y = .030
	room.get_node("Rug").position = Vector3(.55,.00013,.32)
	_rug_instance55=room.get_node("Rug") as MeshInstance3D
	_rug_original55=_rug_instance55.mesh
	var loom55: Node3D=preload("res://data/sunset55/loom55.glb").instantiate()
	_rug_jacquard55=(loom55.get_node("Weave55") as MeshInstance3D).mesh
	loom55.free()
	var fixtures: Node3D = preload("res://data/atelier_room/apartment46.glb").instantiate()
	fixtures.name = "RefittedOriginalFixtures"
	room.add_child(fixtures)
	# Swap the opaque kitchen surface, not the scene or its collisions.
	# Its one batch keeps the original material and lighting assignment.
	_kitchen_instance55=room.get_node("Kitchen") as MeshInstance3D
	_kitchen_original55=_kitchen_instance55.mesh
	var refined_kitchen55: Node3D=preload("res://data/sunset55/kitchen55.glb").instantiate()
	_kitchen_sunset55=(refined_kitchen55.get_node("KitchenJoinery55") as MeshInstance3D).mesh
	refined_kitchen55.free()
	for part in room.find_children("*","MeshInstance3D",true,false):
		var bounds: AABB = part.global_transform * part.get_aabb()
		# The #46 shader cuts kind-4 fragments for z < -2.29. The local room
		# origin is fixed; conservatively keep the original for every crossing AABB.
		if bounds.position.z> -2.28:
			_eligible_fixture51.append(part)
			part.material_override = _furniture51 if _fast51 else room_material
		else:
			part.material_override = room_material
	var decor: Node3D = preload("res://apartment46_desk.gd").new()
	decor.name = "StudioMicrophonePhoneAndPrints"
	add_child(decor)
	decor.prepare(false)
	# Career always uses the newer skyline. Load the old courtyard only in classic mode.
	if not career_cycle:
		var city: Node3D = load("res://data/canal/ormes.glb").instantiate()
		_exterior=city
		city.name = "CourtyardOutsideWindows"
		add_child(city)
		_city_material.shader = preload("res://city_paint.gdshader")
		for piece in city.find_children("*","MeshInstance3D",true,false):
			piece.material_override = _city_material
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if city is MeshInstance3D:
			city.material_override = _city_material
			city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Measured bounds are intentionally segmented: the camera can clear the
	# open space above the desk and the leg of the reading chair on its orbit.
	_solid("Desk",Vector3(-.2,.38,-1.793),Vector3(1.59,.76,.706))
	_solid("MonitorAndRing",Vector3(-.12,1.10,-1.966),Vector3(1.07,.72,.125))
	_solid("Chair",Vector3(-.267,.45,-1.055),Vector3(.51,.90,.50))
	_solid("Bed",Vector3(-3.38,.38,-.81),Vector3(1.30,.76,2.16))
	_solid("Headboard",Vector3(-3.38,.50,-1.84),Vector3(1.32,1.,.10))
	_solid("Armoire",Vector3(-4.19,1.14,1.31),Vector3(.75,2.28,1.30))
	_solid("BoxStack",Vector3(-3.15,.37,1.82),Vector3(1.05,.74,.56))
	_solid("KitchenCounter",Vector3(1.63,.468,-1.835),Vector3(1.82,.936,.73))
	_solid("KitchenWallCabinets",Vector3(1.34,1.94,-1.98),Vector3(1.23,.70,.42))
	_solid("Fridge",Vector3(2.925,.90,-1.765),Vector3(.682,1.80,.87))
	_solid("EnamelBath",Vector3(4.36,.293,2.35),Vector3(.80,.59,1.70))
	_solid("ShowerScreen",Vector3(4.01,1.31,1.69),Vector3(.10,1.44,.68))
	_solid("Vanity",Vector3(2.92,.516,1.13),Vector3(.78,1.032,.57))
	_solid("Toilet",Vector3(3.013,.29,3.53),Vector3(.47,.58,.68))
	_solid("Tank",Vector3(3.013,.60,3.68),Vector3(.43,.64,.26))

func _build_floor() -> void:
	_solid("ContinuousFloor",Vector3(0,-.12,(NORTH+SOUTH)*.5),Vector3(EAST-WEST+.30,.24,SOUTH-NORTH+.30))
	# Flush plank/tile junction: square-cut oak on the dry side and open
	# ceramic floor in the bathroom. All visible surfaces lie at Y=0.
	_paint_box("floors",Vector3(0,-.128,(NORTH+SOUTH)*.5),Vector3(EAST-WEST,.252,SOUTH-NORTH),Color("65584d"),1)
	# Wet room starts at +.80; rows align at that split, not "approximate" by clipping.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4609
	var boards := ["b08d70","aa8464","a78366","ae8868","a37c60","a98166","987a61","a88569"]
	for row in 32:
		var low: float = NORTH+row*.2
		var high: float = minf(low+.20,SOUTH)
		var right := EAST if row<15 else 2.05
		var x := WEST
		while x<right-.001:
			var width: float = minf(right-x,rng.randf_range(.60,1.68))
			if width>.035 and high-low>.015:
				_paint_box("floors",Vector3(x+width*.5,-.008,(low+high)*.5),Vector3(width,.016,high-low),Color(boards[rng.randi()%boards.size()]),1)
			x += width
	var tiles := ["b9c9b8","becbb9","b2c2b2","b9c5b7","abbcac"]
	var tile_w: float = (EAST-2.05)/9.
	var tile_d: float = (SOUTH-.80)/11.
	_box(Vector3((2.05+EAST)*.5,-.005,(SOUTH+.80)*.5),Vector3(EAST-2.05,.008,SOUTH-.80),"grout","floors")
	for ix in 9:
		for iz in 11:
			var pos := Vector3(2.05+(ix+.5)*tile_w,-.008,.80+(iz+.5)*tile_d)
			_paint_box("floors",pos,Vector3(tile_w-.004,.016,tile_d-.004),Color(tiles[rng.randi()%tiles.size()]),7)
	_box(Vector3(2.05,.0004,bathroom_door.z),Vector3(.034,.0008,1.46),"brass","floors")

func _build_shell() -> void:
	_solid("Ceiling",Vector3(0,CEILING+.05,(NORTH+SOUTH)*.5),Vector3(EAST-WEST+.22,.10,SOUTH-NORTH+.24))
	_box(Vector3(0,CEILING+.025,(NORTH+SOUTH)*.5),Vector3(EAST-WEST+.24,.05,SOUTH-NORTH+.24),"ceiling")
	for side: int in [-1,1]:
		var x := float(side)*4.84
		_wall_x("OuterWall"+str(side),x,NORTH,SOUTH,"bedroom" if side<0 else "plaster")
		_box(Vector3(float(side)*4.764,2.848,(NORTH+SOUTH)*.50),Vector3(.055,.105,SOUTH-NORTH),"shell")
	_wall_z("FrontWall",SOUTH+.06,WEST,EAST,"plaster")
	_box(Vector3(0,2.848,3.994),Vector3(EAST-WEST,.105,.065),"shell")
	_box(Vector3(0,2.848,-2.179),Vector3(EAST-WEST,.105,.065),"shell")
	_window_wall()
	# Bedroom door 1.42 m, bath 1.46 m, headroom 2.30 m. No invisible plugs.
	_partition("BedroomOpening",bedroom_door.x,NORTH,2.43,bedroom_door.z,1.42,"bedroom")
	_wall_z("BedroomInnerEnd",2.43,WEST,bedroom_door.x,"bedroom")
	_partition("BathroomOpening",bathroom_door.x,.80,SOUTH,bathroom_door.z,1.46,"bath")
	_wall_z("BathroomNorth",.80,bathroom_door.x,EAST,"bath")
	_tile_backsplash()
	_entry_details()
	_practical("BedroomWarmFill",Vector3(-3.21,2.50,.02),Color("ffdbad"),3.12,.24,.68)
	_practical("VanityWarmFill",Vector3(2.94,1.96,1.47),Color("ffe7ba"),2.00,.31,.52)
	_practical("EntryWarmFill",Vector3(-.15,2.54,3.39),Color("ffd5a1"),3.08,.24,.70)

func _window_wall() -> void:
	var a := -3.35
	var b := -.34
	var wide := .93
	var narrow := .93*.83
	_wall_z("RearWallWest",-2.26,WEST,a-wide,"plaster")
	_wall_z("RearWallCenter",-2.26,a+wide,b-narrow,"plaster")
	_wall_z("RearWallEast",-2.26,b+narrow,EAST,"plaster")
	_solid("RearGlassAndSill",Vector3(0,CEILING*.50,-2.26),Vector3(EAST-WEST,CEILING,.12))
	for k in 2:
		var ctr := a if k==0 else b
		var width := wide*2. if k==0 else narrow*2.
		_box(Vector3(ctr,.41,-2.26),Vector3(width,.82,.12),"plaster")
		_box(Vector3(ctr,2.6575,-2.26),Vector3(width,.505,.12),"plaster")
		_box(Vector3(ctr,.071,-2.17),Vector3(width,.142,.042),"base")

func _partition(id: String,x: float,from: float,to: float,ctr: float,clear_width: float,finish: String) -> void:
	var lo := ctr-clear_width*.5
	var hi := ctr+clear_width*.5
	_wall_x(id+"North",x,from,lo-.068,finish,false)
	_wall_x(id+"South",x,hi+.068,to,finish,false)
	for endpoint: float in [lo,hi]:
		var ac := signf(endpoint-ctr)
		_box(Vector3(x,1.145,endpoint+ac*.034),Vector3(.165,2.29,.068),"walnut")
		_box(Vector3(x,1.175,endpoint+ac*.099),Vector3(.205,2.35,.067),"shell")
		_box(Vector3(x,1.191,endpoint+ac*.138),Vector3(.222,2.382,.023),"bead")
		_solid(id+("StartJamb" if ac<0. else "EndJamb"),Vector3(x,1.145,endpoint+ac*.034),Vector3(.197,2.29,.068))
	var lintel_low := 2.29
	var lintel := CEILING-lintel_low
	_solid(id+"Lintel",Vector3(x,lintel_low+lintel*.5,ctr),Vector3(.19,lintel,clear_width+.136))
	_box(Vector3(x,2.33,ctr),Vector3(.165,.080,clear_width+.136),"walnut")
	_box(Vector3(x,(2.37+CEILING)*.5,ctr),Vector3(.12,CEILING-2.37,clear_width+.136),finish)
	_box(Vector3(x,2.396,ctr),Vector3(.209,.064,clear_width+.283),"shell")
	_box(Vector3(x,2.437,ctr),Vector3(.222,.022,clear_width+.303),"bead")

func _wall_x(id: String,x: float,lo: float,hi: float,finish: String,skirt: bool=true) -> void:
	var depth := hi-lo
	_solid(id,Vector3(x,CEILING*.5,(lo+hi)*.5),Vector3(.12,CEILING,depth))
	_box(Vector3(x,CEILING*.5,(lo+hi)*.5),Vector3(.12,CEILING,depth),finish)
	if skirt:
		for side in [-1,1]:
			_box(Vector3(x+float(side)*.067,.073,(lo+hi)*.5),Vector3(.032,.146,depth),"base")
			_box(Vector3(x+float(side)*.073,.150,(lo+hi)*.5),Vector3(.029,.016,depth),"bead")

func _wall_z(id: String,z: float,lo: float,hi: float,finish: String) -> void:
	var width := hi-lo
	_solid(id,Vector3((lo+hi)*.5,CEILING*.5,z),Vector3(width,CEILING,.12))
	_box(Vector3((lo+hi)*.5,CEILING*.5,z),Vector3(width,CEILING,.12),finish)
	for side in [-1,1]:
		_box(Vector3((lo+hi)*.5,.073,z+float(side)*.067),Vector3(width,.146,.032),"base")
		_box(Vector3((lo+hi)*.5,.150,z+float(side)*.073),Vector3(width,.016,.029),"bead")

func _tile_backsplash() -> void:
	# Biscuit bevel on each tile catches the same practical as the porcelain.
	var tw := (EAST-2.15)/13.
	var td := (SOUTH-.86)/15.
	for iy in 8:
		var height := .249+iy*.166
		var finish := "tile_dark" if iy==6 else "tile"
		for ix in 13:
			_box(Vector3(2.15+(ix+.5)*tw,height,.869),Vector3(tw-.004,.162,.026),finish)
		for iz in 15:
			_box(Vector3(4.762,height,.86+(iz+.5)*td),Vector3(.032,.162,td-.004),finish)
	_box(Vector3(2.92,2.014,.949),Vector3(.55,.032,.24),"brass")
	_box(Vector3(2.92,1.987,1.006),Vector3(.51,.018,.157),"lens")

func _entry_details() -> void:
	# Entry carries the original modeled door and isolated oak/sage wainscot
	# back to the main room; there is no redundant dead-end test corridor.
	_box(Vector3(2.03,.557,3.963),Vector3(4.76,.848,.033),"sage")
	_box(Vector3(2.03,1.00,3.952),Vector3(4.76,.077,.062),"shell")
	for bay in 5:
		var x := .14+bay*.94
		for s in [-1,1]:
			_box(Vector3(x+float(s)*.402,.548,3.938),Vector3(.028,.689,.022),"bead")
		for y in [.21,.884]:
			_box(Vector3(x,y,3.938),Vector3(.83,.023,.022),"bead")
	_hall_prints63()
	_box(Vector3(.69,2.155,3.930),Vector3(.37,.040,.082),"brass")
	_box(Vector3(.69,2.130,3.916),Vector3(.34,.018,.040),"lens")
	# Low-profile joinery tags, not floating quest icons.
	_sign("СПАЛЬНЯ",Vector3(-1.315,1.53,1.53),PI*.50)
	_sign("ВАННАЯ",Vector3(1.941,1.53,1.21),-PI*.50)

func _sign(title: String,pos: Vector3,yaw: float) -> void:
	_box(pos,Vector3(.022,.095,.35),"ebony")
	var mark := Label3D.new()
	mark.text = title
	mark.font_size = 34
	mark.pixel_size = .00155
	mark.modulate = Color("efe6ca")
	mark.outline_size = 0
	mark.position = pos+Vector3(sin(yaw)*.014,0,0)
	mark.rotation.y = yaw
	mark.double_sided = false
	add_child(mark)

func _practical(id: String,p: Vector3,c: Color,rng: float,day: float,dusk: float) -> void:
	var light := OmniLight3D.new()
	light.name = id
	light.position = p
	light.light_color = c
	light.omni_range = rng
	light.omni_attenuation = 1.18
	light.shadow_enabled = false
	light.set_meta("day",day)
	light.set_meta("dusk",dusk)
	add_child(light)
	_practicals.append(light)

func _solid(id: String,pos: Vector3,dims: Vector3) -> void:
	var piece := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dims
	piece.shape = shape
	piece.position = pos
	piece.name = id
	_solids.add_child(piece)

func _box(pos: Vector3,dims: Vector3,finish: String,batch: String="shell") -> void:
	_paint_box(batch,pos,dims,Color(PALETTE[finish][0]),PALETTE[finish][1])

func _batch_key51(batch:String,pos:Vector3,kind:int)->String:
	var cell_x := clampi(floori((pos.x-WEST)/3.2),0,2)
	var cell_z := clampi(floori((pos.z-NORTH)/3.1),0,1)
	return batch + "_%d_%d_%s" % [cell_x,cell_z,"plaster" if kind==2 else "pbr"]

# Static window directions in room space. On each flat generated face
# both incidences are constant. UV2 is free on the procedural batches.
const SUN90=Vector3(-.531,.438,-.725)
const WINDOW90=Vector3(-.41,.43,-.80)
func _bake_face90(tool:SurfaceTool,n:Vector3)->void:
	tool.set_uv2(Vector2(maxf(0.,SUN90.dot(n)),maxf(0.,WINDOW90.dot(n))))

func _paint_box(batch: String,pos: Vector3,dims: Vector3,c: Color,kind: int) -> void:
	# Fail back to the general material if a future floor recipe needs it.
	if batch=="floors" and (kind not in [1,2,5,7] or pos.y+dims.y*.5>.02):
		_floor_ok88=false
	if not _replaying51:
		_boxes51.append([batch,pos,dims,c,kind])
	if _fast51:
		# Mesh AABBs drive Godot Compatibility's per-object omni lists. A giant
		# shell previously intersected every lamp even well outside its range.
		batch = _batch_key51(batch,pos,kind)
	if not _batches.has(batch):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[batch]=tool
	var tool: SurfaceTool = _batches[batch]
	var v: PackedVector3Array = _unit_box[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = _unit_box[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = _unit_box[Mesh.ARRAY_INDEX]
	tool.set_color(c.srgb_to_linear())
	tool.set_uv(Vector2(kind,0))
	if _fast51 and kind==2 and maxf(dims.x,maxf(dims.y,dims.z))>.25:
		_emit_plaster_grid51(tool,pos,dims)
		return
	for i in indices:
		if _fast51:
			# Undersides of opaque floors lie below the collision plane.
			if batch.begins_with("floors_") and n[i].y<-.99:continue
			_bake_face90(tool,n[i])
		tool.set_normal(n[i])
		# profile54: physical plank ends use the unused UV.y. No extra vertex attribute.
		if kind==1 and batch.begins_with("floors"):
			tool.set_uv(Vector2(kind,v[i].x+.5))
		tool.add_vertex(v[i]*dims+pos)

# Extra *coplanar* vertices sample the existing point-light attenuation on
# long flat walls; interpolation never moves a silhouette, UV or normal.
func _emit_plaster_grid51(tool: SurfaceTool,pos: Vector3,dims: Vector3) -> void:
	for face in 6:
		var axis := floori(float(face)/2.)
		var sign_v := 1. if face%2==0 else -1.
		var u_axis := (axis+1)%3
		var v_axis := (axis+2)%3
		var n := Vector3.ZERO
		n[axis]=sign_v
		var origin:=pos+n*dims*.5
		# Only skip planes facing entirely outside the playable volume.
		# These batches are never shadow casters. Keep both sides of partitions.
		if (n.x<-.99 and origin.x<WEST-.01) or (n.x>.99 and origin.x>EAST+.01):continue
		if (n.z<-.99 and origin.z<NORTH-.01) or (n.z>.99 and origin.z>SOUTH+.01):continue
		if (n.y>.99 and origin.y>CEILING+.01) or (n.y<-.99 and origin.y<=0.):continue
		_bake_face90(tool,n)
		var su:=maxi(1,ceili(dims[u_axis]/.22))
		var sv:=maxi(1,ceili(dims[v_axis]/.22))
		var du:=Vector3.ZERO
		var dv:=Vector3.ZERO
		du[u_axis]=dims[u_axis]/float(su)
		dv[v_axis]=dims[v_axis]/float(sv)
		origin-=du*su*.5+dv*sv*.5
		tool.set_normal(n)
		for i in su:
			for j in sv:
				var a:=origin+du*i+dv*j
				var b:=a+du
				var c:=b+dv
				var d:=a+dv
				# Clockwise winding viewed from the outside, as in Godot BoxMesh.
				if sign_v>0.:
					tool.add_vertex(a);tool.add_vertex(c);tool.add_vertex(b)
					tool.add_vertex(a);tool.add_vertex(d);tool.add_vertex(c)
				else:
					tool.add_vertex(a);tool.add_vertex(b);tool.add_vertex(c)
					tool.add_vertex(a);tool.add_vertex(c);tool.add_vertex(d)

func _finish_architecture() -> void:
	for batch in _batches:
		var tool: SurfaceTool = _batches[batch]
		tool.index()
		var result := MeshInstance3D.new()
		result.name = "Built_"+str(batch)
		result.mesh = tool.commit()
		result.material_override = (_plaster51 if str(batch).ends_with("_plaster") else _joinery51) if _fast51 else room_material
		if _floor_ok88 and _fast51 and str(batch).begins_with("floors_") and result.material_override==_joinery51:
			result.material_override=_floor88
		# The original stage light sits outside the apartment; architectural
		# ambient contacts are baked at the actual floor instead of letting
		# the roof absorb all daylight. The original furniture and One cast.
		result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(result)
		_draw_nodes51.append(result)
	_batches.clear()
func is_optimized_lighting51() -> bool:
	return _fast51

func set_optimized_lighting51(enabled: bool) -> void:
	if enabled==_fast51 or _boxes51.is_empty():return
	_fast51=enabled
	for inst in _draw_nodes51:
		inst.free()
	_draw_nodes51.clear()
	for inst in _eligible_fixture51:
		inst.material_override = _furniture51 if enabled else room_material
	_replaying51=true
	for recipe in _boxes51:
		_paint_box(recipe[0],recipe[1],recipe[2],recipe[3],recipe[4])
	_replaying51=false
	_finish_architecture()
	if _configured87:_rebuild_receivers87()

func _hall_prints63() -> void:
	# Two editorial prints share one imported atlas, material and opaque surface.
	# No SVG parse, live ImageTexture, mipmap generation or second paper draw.
	var ink := StandardMaterial3D.new()
	ink.albedo_texture=preload("res://data/atelier_room/hall_prints63.svg")
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ink.roughness=.96
	var paper:=SurfaceTool.new()
	paper.begin(Mesh.PRIMITIVE_TRIANGLES)
	paper.set_material(ink)
	var quad:=QuadMesh.new().get_mesh_arrays()
	var verts:PackedVector3Array=quad[Mesh.ARRAY_VERTEX]
	var uvs:PackedVector2Array=quad[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=quad[Mesh.ARRAY_INDEX]
	var turn:=Basis(Vector3.UP,PI)
	for panel in 2:
		var pos:=Vector3(.70,1.70,3.971) if panel==0 else Vector3(1.44,1.55,3.971)
		var d:=Vector2(.52,.68) if panel==0 else Vector2(.36,.48)
		_box(pos+Vector3.BACK*.005,Vector3(d.x+.054,d.y+.054,.041),"ebony")
		for index in indices:
			var v:=verts[index]
			paper.set_normal(Vector3.FORWARD)
			paper.set_uv(Vector2((float(panel)+uvs[index].x)*.5,uvs[index].y))
			paper.add_vertex(pos+Vector3.FORWARD*.023+turn*Vector3(v.x*d.x,v.y*d.y,0.))
	var art:=MeshInstance3D.new()
	art.name="HallPrints63"
	art.mesh=paper.commit()
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(art)

func _desk_fixture() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = .1745
	torus.outer_radius = .200
	torus.rings = 56
	torus.ring_segments = 8
	var lens := StandardMaterial3D.new()
	lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.albedo_color = Color("fff2cc")
	_ring.mesh = torus
	_ring.name = "RecordingLampDiffuser"
	_ring.material_override = lens
	_ring.position = Vector3(.213,1.217,-1.975)
	_ring.rotation.x = PI * .5
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_light.name = "PracticalDeskGlow"
	_light.position = Vector3(.20,1.27,-1.75)
	_light.light_color = Color("ffcb8b")
	_light.omni_range = 2.25
	_light.shadow_enabled = false
	add_child(_light)

# Room and original avatar share existing studio lights; the static layer and
# new city are isolated here and never change navigation, camera or cosmetics.
func set_sunset_weight54(weight: float) -> void:
	_sunset54=clampf(weight,0.,1.)
	var refined:=career_cycle or _sunset54>=.5
	_worktop55.set_sunset(refined)
	if career_cycle:
		_worktop55.new_mat.set_shader_parameter("baked_sun56",_sunset54)
	if _rug_instance55!=null:
		var rug55:=_rug_jacquard55 if refined else _rug_original55
		if _rug_instance55.mesh!=rug55: _rug_instance55.mesh=rug55
	if _kitchen_instance55 != null:
		var desired55:=_kitchen_sunset55 if refined else _kitchen_original55
		if _kitchen_instance55.mesh!=desired55:
			_kitchen_instance55.mesh=desired55
	room_material.set_shader_parameter("sunset54",_sunset54)
	for mat in _variants51: mat.set_shader_parameter("sunset54",_sunset54)
	if _new_sky54:
		_new_sky54.set_sunset_weight(_sunset54)
		_new_sky54.set_portal_visible(_portal_visible54)
	if _exterior: _exterior.visible=not career_cycle and _portal_visible54 and _sunset54<.5

func window_light64(amount:float) -> void:
	room_material.set_shader_parameter("day_window64",amount)
	for mat in _variants51: mat.set_shader_parameter("day_window64",amount)

var last_actor_xz_u:=Vector2(INF,INF)
func set_actor_position(at: Vector3) -> void:
	var xz:=Vector2(at.x,at.z)
	if xz==last_actor_xz_u:return
	last_actor_xz_u=xz
	room_material.set_shader_parameter("one_position",Vector2(at.x,at.z))
	for mat in _variants51:
		mat.set_shader_parameter("one_position",Vector2(at.x,at.z))

func set_career_ambient(dawn:float,night:float) -> void:
	_phase_night=night; _dawn56=dawn; _evening=night>=.5
	room_material.set_shader_parameter("night",night)
	for mat in _variants51: mat.set_shader_parameter("night",night)
	if _exterior: _city_material.set_shader_parameter("dusk",night)
	if is_instance_valid(_new_sky54):_new_sky54.cycle56(dawn,night)
	for practical in _practicals:
		var ratio:=.53 if _lighting==0 else (1.10 if _lighting==2 else 1.)
		var base_day:float=float(practical.get_meta("day"))
		if _lighting==0 and practical.name not in ["VanityWarmFill","BedroomWarmFill"]:base_day=0.
		practical.light_energy=lerpf(base_day,float(practical.get_meta("dusk")),night)*ratio
		practical.visible=practical.light_energy>.0
	set_desk_active(_recording)

func set_daylight(evening: bool) -> void:
	if career_cycle:
		set_career_ambient(_dawn56,_phase_night)
		return
	_evening = evening
	room_material.set_shader_parameter("night",float(evening))
	for mat in _variants51:
		mat.set_shader_parameter("night",float(evening))
	_city_material.set_shader_parameter("dusk",float(evening))
	for room_light in _practicals:
		var ratio := .53 if _lighting==0 else (1.10 if _lighting==2 else 1.)
		room_light.light_energy = float(room_light.get_meta("dusk" if evening else "day"))*ratio
		if _lighting==0 and room_light.name!="VanityWarmFill" and room_light.name!="BedroomWarmFill":
			room_light.light_energy=0. if not evening else room_light.light_energy
		room_light.visible=room_light.light_energy>.0
	set_desk_active(_recording)

func set_desk_active(on: bool) -> void:
	_recording = on
	_ring.visible = on
	var mix_night:=_phase_night if career_cycle else float(_evening)
	_light.light_energy=lerpf(.82,1.12,mix_night) if on else lerpf(.10,.59,mix_night)


func set_render_quality(lighting: int, detail: int) -> void:
	_lighting=lighting
	set_daylight(_evening)
	# Geometry itself is unmodified. Import-generated LODs from the original
	# models are selected by distance/screen-space in the same renderer.
	if is_instance_valid(_exterior):
		for child in _exterior.find_children("*","MeshInstance3D",true,false):
			child.lod_bias=[.64,1.,1.15,1.3][detail]

func cull_exterior(camera: Camera3D) -> void:
	if not is_instance_valid(camera) or (not is_instance_valid(_exterior) and not is_instance_valid(_new_sky54)):
		return
	var pose := camera.global_transform
	var rect_size := camera.get_viewport().get_visible_rect().size
	if pose.is_equal_approx(_last_city_pose) and rect_size==_last_city_size and is_equal_approx(_last_city_fov,camera.fov):
		return
	_last_city_pose=pose
	_last_city_size=rect_size
	_last_city_fov=camera.fov
	var frustum := camera.get_frustum()
	var inside := pose.origin-pose.basis.z*.85
	var any_window_visible := false
	for corners: Array in APERTURES:
		var entirely_outside := false
		for plane: Plane in frustum:
			var inside_sign := 1. if plane.distance_to(inside)>=0. else -1.
			var all_out := true
			for corner: Vector3 in corners:
				if plane.distance_to(corner)*inside_sign>=-.060:
					all_out=false
					break
			if all_out:
				entirely_outside=true
				break
		if not entirely_outside:
			any_window_visible=true
			break
	# Both apertures are fully surrounded by opaque walls and ceiling. No
	# "point-in-frustum" shortcut: visibility remains true if a window spans
	# the entire frustum even when none of its own corners are in frame.
	_portal_visible54=any_window_visible
	if _exterior: _exterior.visible=not career_cycle and any_window_visible and _sunset54<.5
	if _new_sky54: _new_sky54.set_portal_visible(any_window_visible)

func _rebuild_receivers87()->void:
	_receivers87.configure(self,[room_material,_furniture51,_joinery51,_plaster51,_worktop55.new_mat,_floor88])
	_receivers87.select(_lighting87.active)

func set_optimized_lighting87(enabled: bool) -> void:
	_lighting87.select(enabled)
	_receivers87.select(_lighting87.active)

func is_optimized_lighting87()->bool:
	return _lighting87.active
