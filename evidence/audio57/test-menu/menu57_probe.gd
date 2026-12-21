extends SceneTree
# Isolated test of the actual #57 UI nodes through the root viewport. No device claim.
const T=preload("res://audio/title.gd")
const M=preload("res://audio/menu.gd")
class Mixer extends Node:
	var v={"master":0.8,"music":0.4,"ambient":0.2,"foley":0.7,"ui":1.0}
	func get_level(key):return v[key]
	func set_level(key,val):v[key]=val
var failures=[]
var checks=0
var mixer=Mixer.new()
var title=T.new()
var menu=M.new()
var events=[]
var output=OS.get_environment("MENU57_OUT")
func _initialize():run.call_deferred()
func check(key:String,ok:bool):
	checks+=1
	if not ok:
		failures.append(key);print("FAIL ",key)
func tick():
	await process_frame
	await process_frame
	await process_frame
func push(p:Vector2,pressed:bool):
	var ev:=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.global_position=p;ev.position=p;ev.pressed=pressed
	root.push_input(ev,true)
func press(node,words):
	await tick()
	for b in node.find_children("*","Button",true,false):
		if b.text==words and b.is_visible_in_tree():
			var p=b.get_global_rect().get_center()
			push(p,true);await tick();push(p,false);await tick()
			return
	check("found "+words,false)
func visible_button(node,words):
	for b in node.find_children("*","Button",true,false):
		if b.text==words and b.is_visible_in_tree():return true
	return false
func bounds(node):
	var all=root.get_visible_rect()
	for c in node.find_children("*","Control",true,false):
		if c.is_visible_in_tree() and c.focus_mode==Control.FOCUS_ALL:
			check("bound %s of %s" % [c.name,str(all)],all.grow(1).encloses(c.get_global_rect()))
func finger(p:Vector2,down:bool,index:int=0,canceled:bool=false):
	var e=InputEventScreenTouch.new()
	e.position=p;e.index=index;e.pressed=down;e.canceled=canceled
	root.push_input(e,true)
func finger_drag(p:Vector2,index:int=0):
	var e=InputEventScreenDrag.new()
	e.position=p;e.index=index
	root.push_input(e,true)
func screenshot(id):
	if output!="" and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var img:Image=root.get_texture().get_image()
		if img!=null and not img.is_empty():img.save_png(output+"/"+id+".png")
func run():
	var dim:=OS.get_environment("MENU57_RES").split("x")
	assert(dim.size() == 2, "MENU57_RES requires e.g. 1280x720")
	root.size=Vector2i(int(dim[0]),int(dim[1]))
	await tick()
	print("window=",root.size,", logical=",root.get_visible_rect())
	check("set actual window size",root.size==Vector2i(int(dim[0]),int(dim[1])))
	root.add_child(mixer);root.add_child(title);root.add_child(menu);menu.setup(mixer)
	paused=true
	title.play_requested.connect(func():events.append("play"))
	title.settings_requested.connect(func():menu.present("title","settings"))
	menu.resume_requested.connect(func():events.append("resume");menu.dismiss())
	menu.save_requested.connect(func():events.append("save");menu.set_status("Игра сохранена."))
	menu.graphics_requested.connect(func():events.append("graphics"))
	menu.controls_requested.connect(func():events.append("controls"))
	menu.title_requested.connect(func():events.append("title"))
	title.present(false)
	await tick()
	bounds(title)
	check("new game", title._button.text=="Начать игру")
	await screenshot("title")
	await press(title,"Настройки")
	check("title settings open while tree paused",menu.visible and menu._page=="settings" and paused)
	check("title settings omit unavailable controls",not visible_button(menu,"Управление"))
	await press(menu,"Графика")
	check("graphics delegate",events.has("graphics"))
	await press(menu,"Звук")
	check("sound page",menu._page=="audio")
	await tick();bounds(menu)
	var channels=menu.find_children("*","HSlider",true,false)
	check("five audio buses",channels.size()==5)
	for b in channels:
		var r=b.get_global_rect()
		var p=r.position+r.size*Vector2(.6,.5)
		push(p,true);await tick();push(p,false);await tick()
		check("touch volume "+b.name,absf(float(mixer.v[str(b.name)])-.6)<.04)
	# Sliders retain only their own finger and are allowed to reach exact mute.
	var s0:Control=channels[0];var s1:Control=channels[1]
	var p0=s0.get_global_rect().get_center();var p1=s1.get_global_rect().get_center()
	finger(p0,true,1);finger(p1,true,2)
	finger_drag(p0-Vector2(2000,0),1);finger_drag(p1+Vector2(2000,0),2)
	finger(p0-Vector2(2000,0),false,1);finger(p1+Vector2(2000,0),false,2)
	await tick()
	check("two independent sliders via ScreenTouch/ScreenDrag",mixer.v.master==0.0 and mixer.v.music==1.0)
	await screenshot("settings")
	menu.back()
	check("audio back returns settings",menu._page=="settings")
	menu.back()
	check("settings back releases only overlay",not menu.visible and title.visible)
	var btn_pos=title._button.get_global_rect().get_center()
	finger(btn_pos,true,0);finger(btn_pos,false,0,true);await tick()
	check("cancelled finger does not start game",events.count("play")==0)
	finger(btn_pos,true,0);finger(btn_pos,false,0);await tick()
	check("new game via native touch",events.count("play")==1)
	await press(title,"Начать игру")
	check("no duplicate activation",events.count("play")==1)
	title.present(true,"Анна");await tick()
	check("greeting + save state",title._button.text=="Продолжить" and "Анна" in title._profile.text)
	title.hide();menu.present("world","home");await tick();bounds(menu)
	await screenshot("menu")
	await press(menu,"Сохранить")
	check("save button retains pause + feedback",events.has("save") and menu._footer.text=="Игра сохранена." and menu.visible)
	await press(menu,"Настройки")
	await press(menu,"Управление")
	check("real controls delegation",events.has("controls"))
	menu.back()
	await press(menu,"На главный экран")
	check("return home delegate",events.has("title"))
	menu.back()
	menu.present("world","settings");await tick()
	menu.back();await tick()
	check("return from secondary controls/graphics goes back to home menu",menu.visible and menu._page=="home")
	menu.dismiss()
	menu.present("editor","home");await tick()
	check("no noop save in new editor",not visible_button(menu,"Сохранить"))
	check("no simulation unpause by menu itself",paused)
	menu.dismiss()
	print("MENU57 ",checks," checks, failures=",failures)
	quit(0 if failures.is_empty() else 1)
