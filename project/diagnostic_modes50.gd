extends RefCounted
## Temporary isolation for the diagnostic runner. This never edits a save,
## presets, imported resources, locomotion clips or baseline gameplay.
const FULL := 0
const EMPTY := 1
const APARTMENT := 2
const ONE_ONLY := 3
const NO_HAIR := 4
const NO_IK := 5
const NO_MORPHS := 6
const NO_SHADOWS := 7
const BASE_LIGHT := 8
const NO_TRANSPARENCY := 9
const IDS := ["full","empty","apartment","one_only","no_hair","no_foot_ik","no_morphs","no_shadows","base_light","no_transparency"]
const NAMES := ["Полная сцена","Пустая сцена","Только квартира","Только One","Без физики волос","Без Foot IK","Без влияния морфов","Без динамических теней","Без дополнительных источников","Без прозрачных материалов"]
const DESCRIPTIONS := [
	"Квартира, One и обычное обновление игры без подмены качества.",
	"Квартира, One, физическая капсула и источники света сняты с дерева. Нет обновления персонажа. Тот же цвет фона и интерфейс замера.",
	"Квартира и свет остаются. One и её капсула сняты с дерева; маршрут и анимация One не обновляются.",
	"Только One визуально. Квартира и её локальные источники света сняты с дерева; коллизии сохранены для того же маршрута, Foot IK и камеры.",
	"Те же волосы следуют голове; пружины, их контакты и расчёт направляющих не исполняются. Защитная форма в шейдере сохранена.",
	"Базовый ретаргет Motion Capture и скелет остаются. Привязка стоп, коррекции контакта и опоры в стойке отключены.",
	"Веса геометрических морфов временно нулевые, новые веса мимики не отправляются. Кости, настройка роста, взгляд и моргание остаются. Буферы морфов не удаляются.",
	"Та же геометрия, освещение и модель; динамические карты теней источников отключены. Запечённое контактное затенение сохраняется.",
	"Основной направленный свет и окружающий свет остаются. Другие направленные и локальные источники не участвуют; свечение самих материалов сохраняется.",
	"Объёмные надписи с альфа-смешиванием скрыты, прозрачные материалы 3D заменены непрозрачными копиями. Альфа-интерфейс и одноразрядные вырезы непрозрачных шейдеров не меняются."
]
var active_mode := -1
var _stage: Node3D
var _roam: Node3D
var _room: Node3D
var _pivot: Node3D
var _lights: Array[Light3D] = []
var _light_change: Array[Array] = []
var _detached: Array[Array] = []
var _restores: Array[Array] = []
var _shape_values: Array[Array] = []
var _colliders: Node3D
var _collider_parent: Node
var _collider_index := -1
var _did_reparent := false
var _session := false
var _material_substitutions := 0
var _world_labels_suppressed := 0
var _alpha_shader_instances_suppressed := 0
var _instance_fades_disabled := 0
var _no_shape_writes := false
var _shape_surfaces := 0
var _pretest_flags := Vector4i.ZERO

func setup(stage: Node3D, roam: Node3D) -> void:
	if _session:
		restore()
	_stage=stage
	_roam=roam
	_room=roam.room
	_pivot=stage.pivot
	_colliders=_room.get_node_or_null("WorldSolids_Layer1")
	_session=is_instance_valid(_pivot) and is_instance_valid(_room)
	if not _session:return
	for n in stage.get_children():
		if n is Light3D:_lights.append(n)
	for n in _room.find_children("*","Light3D",true,false):
		_lights.append(n)
	_pretest_flags=Vector4i(int(stage.diagnostic_no_character50),int(stage.diagnostic_no_hair50),
		int(stage.diagnostic_no_ik50),int(stage.diagnostic_no_morph_writes50))

func character_updates_enabled() -> bool:
	return active_mode not in [EMPTY,APARTMENT]

func route_enabled() -> bool:
	return character_updates_enabled()

func apply_mode(index: int) -> bool:
	if not _session or index<0 or index>=IDS.size():
		return false
	_revert_condition()
	active_mode=index
	match index:
		EMPTY:
			_stage.diagnostic_no_character50=true
			_detach(_pivot)
			_detach(_roam.body)
			_detach(_room)
			for lamp in _lights:
				if lamp.is_inside_tree():_detach(lamp)
		APARTMENT:
			_stage.diagnostic_no_character50=true
			_detach(_pivot)
			_detach(_roam.body)
		ONE_ONLY:
			# Do not do a different walking/camera workload just because the
			# apartment's render instances are gone.
			if not is_instance_valid(_colliders):
				active_mode=-1
				return false
			_collider_parent=_colliders.get_parent()
			_collider_index=_colliders.get_index()
			_colliders.reparent(_roam)
			_did_reparent=true
			_detach(_room)
		NO_HAIR:
			_stage.diagnostic_no_hair50=true
		NO_IK:
			_stage.diagnostic_no_ik50=true
		NO_MORPHS:
			_neutralize_shapes()
		NO_SHADOWS:
			for lamp in _lights:
				if lamp.shadow_enabled:
					_snapshot_light(lamp)
					lamp.shadow_enabled=false
		BASE_LIGHT:
			for lamp in _lights:
				if lamp!=_stage.key_light and lamp.visible:
					_snapshot_light(lamp)
					lamp.hide()
		NO_TRANSPARENCY:
			_remove_3d_alpha(_pivot)
			_remove_3d_alpha(_room)
	return true

func _detach(node: Node) -> void:
	if not is_instance_valid(node) or not is_instance_valid(node.get_parent()):
		return
	var parent := node.get_parent()
	_detached.append([node,parent,node.get_index(),node.owner])
	parent.remove_child(node)

func _snapshot_light(lamp: Light3D) -> void:
	_light_change.append([lamp,lamp.visible,lamp.shadow_enabled,lamp.light_energy,lamp.light_color])

func _neutralize_shapes() -> void:
	_stage.diagnostic_no_morph_writes50=true
	_no_shape_writes=true
	for n: MeshInstance3D in _pivot.find_children("*","MeshInstance3D",true,false):
		var count: int=n.get_blend_shape_count()
		if count==0:continue
		_shape_surfaces+=1
		var prev := PackedFloat32Array()
		prev.resize(count)
		for j in count:
			prev[j]=n.get_blend_shape_value(j)
			if prev[j]!=0.:n.set_blend_shape_value(j,0.)
		_shape_values.append([n,prev])

func _remove_3d_alpha(root: Node3D) -> void:
	var alpha := RegEx.create_from_string("\\bALPHA\\s*([*/+\\-]?=)")
	for text: Label3D in root.find_children("*","Label3D",true,false):
		if text.is_visible_in_tree() and text.alpha_cut==Label3D.ALPHA_CUT_DISABLED:
			_restores.append([text,"visible",text.visible])
			text.hide()
			_world_labels_suppressed+=1
	for n: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if not n.is_visible_in_tree() or n.mesh==null:continue
		if n.transparency>0.:
			_restores.append([n,"transparency",n.transparency])
			n.transparency=0.
			_instance_fades_disabled+=1
		var materials: Array[Material] = []
		for s in n.mesh.get_surface_count():
			materials.append(n.get_active_material(s))
		var unknown_alpha := false
		for mat in materials:
			if mat is ShaderMaterial and mat.shader!=null and alpha.search(mat.shader.code)!=null:
				unknown_alpha=true
				break
		# Never edit a global shader in place. There are no such visible
		# shader passes on One or the #49 room in the normal test scene.
		if unknown_alpha:
			_restores.append([n,"visible",n.visible])
			n.hide()
			_alpha_shader_instances_suppressed+=1
			continue
		if n.material_override!=null:
			var replacement := _opaque_version(n.material_override)
			if replacement!=null:
				_restores.append([n,"material_override",n.material_override])
				n.material_override=replacement
				_material_substitutions+=1
			continue
		for s in materials.size():
			var replacement := _opaque_version(materials[s])
			if replacement==null:continue
			_restores.append([n,"surface:"+str(s),n.get_surface_override_material(s)])
			n.set_surface_override_material(s,replacement)
			_material_substitutions+=1

func _opaque_version(mat: Material) -> Material:
	if not mat is BaseMaterial3D or mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
		return null
	var opaque := mat.duplicate() as BaseMaterial3D
	opaque.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
	return opaque

func _revert_condition() -> void:
	if not _session:return
	# Restore siblings in reverse detach order to reconstruct the indices.
	for i in range(_detached.size()-1,-1,-1):
		var row: Array=_detached[i]
		var child: Node=row[0]
		var parent: Node=row[1]
		if not is_instance_valid(child):continue
		if is_instance_valid(parent) and child.get_parent()==null:
			parent.add_child(child)
			parent.move_child(child,mini(row[2],parent.get_child_count()-1))
			if is_instance_valid(row[3]) and row[3].is_ancestor_of(child):
				child.owner=row[3]
	_detached.clear()
	if _did_reparent and is_instance_valid(_colliders) and is_instance_valid(_collider_parent):
		_colliders.reparent(_collider_parent)
		_collider_parent.move_child(_colliders,mini(_collider_index,_collider_parent.get_child_count()-1))
	_did_reparent=false
	_collider_parent=null
	for row in _light_change:
		var lamp: Light3D=row[0]
		if not is_instance_valid(lamp):continue
		lamp.visible=row[1]
		lamp.shadow_enabled=row[2]
		lamp.light_energy=row[3]
		lamp.light_color=row[4]
	_light_change.clear()
	for i in range(_restores.size()-1,-1,-1):
		var row: Array=_restores[i]
		var n: Node=row[0]
		if not is_instance_valid(n):continue
		var key: String=row[1]
		if key.begins_with("surface:"):
			n.set_surface_override_material(int(key.trim_prefix("surface:")),row[2])
		else:n.set(key,row[2])
	_restores.clear()
	for row in _shape_values:
		var n: MeshInstance3D=row[0]
		if not is_instance_valid(n):continue
		var prev: PackedFloat32Array=row[1]
		for s in prev.size():
			if n.get_blend_shape_value(s)!=prev[s]:n.set_blend_shape_value(s,prev[s])
	_shape_values.clear()
	if is_instance_valid(_stage):
		_stage.diagnostic_no_character50=bool(_pretest_flags.x)
		_stage.diagnostic_no_hair50=bool(_pretest_flags.y)
		_stage.diagnostic_no_ik50=bool(_pretest_flags.z)
		_stage.diagnostic_no_morph_writes50=bool(_pretest_flags.w)
	_material_substitutions=0
	_world_labels_suppressed=0
	_alpha_shader_instances_suppressed=0
	_instance_fades_disabled=0
	_no_shape_writes=false
	_shape_surfaces=0

func restore() -> void:
	_revert_condition()
	_session=false
	active_mode=-1
	_lights.clear()
	_stage=null
	_roam=null
	_room=null
	_pivot=null
	_colliders=null

func report() -> Dictionary:
	var lights:=0
	var shadows:=0
	var visible_shapes:=0
	for lamp in _lights:
		if lamp.is_inside_tree() and lamp.is_visible_in_tree() and lamp.light_energy>.0:
			lights+=1
			if lamp.shadow_enabled:shadows+=1
	if is_instance_valid(_pivot) and _pivot.is_inside_tree():
		for n: MeshInstance3D in _pivot.find_children("*","MeshInstance3D",true,false):
			if n.is_visible_in_tree() and n.get_blend_shape_count()>0:visible_shapes+=1
	return {
		"index":active_mode, "id":IDS[active_mode] if active_mode>=0 else "inactive",
		"description":DESCRIPTIONS[active_mode] if active_mode>=0 else "",
		"apartment_in_tree":is_instance_valid(_room) and _room.is_inside_tree(),
		"one_in_tree":is_instance_valid(_pivot) and _pivot.is_inside_tree(),
		"room_colliders_in_tree":is_instance_valid(_colliders) and _colliders.is_inside_tree(),
		"animation_updates":character_updates_enabled(),
		"hair_simulation":character_updates_enabled() and active_mode!=NO_HAIR,
		"foot_ik":character_updates_enabled() and active_mode!=NO_IK,
		"morph_weight_writes":character_updates_enabled() and not _no_shape_writes,
		"visible_morph_instances":visible_shapes, "neutralized_morph_instances":_shape_surfaces,
		"light_sources":lights, "dynamic_shadow_sources":shadows,
		"opaque_material_substitutions":_material_substitutions, "transparent_label_drawables_removed":_world_labels_suppressed,
		"alpha_shader_drawables_removed":_alpha_shader_instances_suppressed, "instance_fades_disabled":_instance_fades_disabled,
	}
