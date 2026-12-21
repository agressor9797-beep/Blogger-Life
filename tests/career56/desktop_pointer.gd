extends SceneTree
# Validates real GUI event dispatch to the visible targets; not physical Android latency testing.
const D=preload("res://career/desktop.gd")
const L=preload("res://career/life.gd")
const C=preload("res://career/channel.gd")
var d
var errors:Array=[]
var clicks:=0
func _initialize(): call_deferred("_run")
func press_button(label:String) -> bool:
	var found:Button
	for b in d.find_children("*","Button",true,false):
		if b.text==label:
			found=b;break
	if not is_instance_valid(found):
		errors.append("missing "+label);return false
	var p:Node=found
	while p:
		if p is ScrollContainer:
			p.ensure_control_visible(found)
			break
		p=p.get_parent()
	for i in 3: await process_frame
	var pt:=found.get_global_rect().get_center()
	if not d.get_global_rect().has_point(pt):
		errors.append("out of reach "+label);return false
	var pointer:=InputEventMouseMotion.new();pointer.position=pt;pointer.global_position=pt;root.push_input(pointer,true)
	var down:=InputEventMouseButton.new();down.button_index=MOUSE_BUTTON_LEFT;down.position=pt;down.global_position=pt;down.pressed=true;down.button_mask=MOUSE_BUTTON_MASK_LEFT;root.push_input(down,true)
	var up:=down.duplicate() as InputEventMouseButton;up.pressed=false;up.button_mask=0;root.push_input(up,true)
	await process_frame
	clicks+=1;return true
func _run():
	var l=L.new();l.autosave=false;l.save_path="user://desktop56_pointer_test";l.s.profile.created=true
	var c=C.new(l);l.minute_hook=c.on_time_advanced; c.create_channel("Проверка устройств ввода")
	d=D.new();root.add_child(d);d.setup(l,c)
	for resolution in [Vector2i(832,378),Vector2i(1280,720)]:
		root.size=resolution
		d.open_page("home")
		for i in 4: await process_frame
		await press_button("Видеостудия")
		if d._page!="create":errors.append("studio not opened at "+str(resolution))
		await press_button("Посмотреть идеи")
		if d._topic=="":errors.append("topic not picked at "+str(resolution))
		await press_button("Назад к темам")
		await press_button("Биржа монтажа")
		await press_button("Условия заказа")
		if d._job_id=="":errors.append("contract not inspected at "+str(resolution))
		await press_button("Назад")
		await press_button("Закрыть ПК")
		if d.visible:errors.append("desktop did not close at "+str(resolution))
	print("DESK56 pointer: %d actual clicks; %d failures: %s"%[clicks,errors.size(),errors])
	quit(0 if errors.is_empty() else 1)
