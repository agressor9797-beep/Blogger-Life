extends SceneTree

var hud
var count := 0
var failed := 0
var orbit_sum := Vector2.ZERO
var orbits := 0
var light_hits := 0

func _initialize():
	call_deferred("_run")

func report(condition: bool, label: String):
	count+=1
	if not condition:failed+=1
	print(("PASS" if condition else "FAIL")," | ",label)

func press(id: int,p: Vector2,held: bool,cancel: bool=false):
	var e:=InputEventScreenTouch.new()
	e.window_id=root.get_window_id(); e.index=id; e.pressed=held; e.canceled=cancel
	e.position=root.get_final_transform()*p
	Input.parse_input_event(e); Input.flush_buffered_events()

func drag(id:int,p:Vector2,delta:Vector2=Vector2.ZERO):
	var e:=InputEventScreenDrag.new()
	e.window_id=root.get_window_id();e.index=id;e.position=root.get_final_transform()*p
	e.relative=root.get_final_transform().basis_xform(delta);e.screen_relative=e.relative
	Input.parse_input_event(e);Input.flush_buffered_events()

func tap(id:int,p:Vector2):
	press(id,p,true);press(id,p,false)

func _run():
	root.content_scale_size=Vector2i(1280,720)
	root.size=Vector2i(1280,720)
	hud=load("res://thirdperson_hud.gd").new();root.add_child(hud)
	await process_frame
	hud.profile.reset()
	hud.orbit.connect(func(delta:Vector2):orbit_sum+=delta;orbits+=1)
	hud.toggle_daylight.connect(func():light_hits+=1)
	var s:Vector2=hud.stick_center()
	var right:=Vector2(1030,390)
	press(2,s+Vector2(33,0),true)
	report(hud.move_id==2 and hud.stick.x>.4 and hud.stick.x<.6,"fixed: immediate analog offset on down")
	drag(2,s+Vector2(4,0));report(hud.stick==Vector2.ZERO,"within 8% radius no drift")
	drag(2,s+Vector2(6,0));report(hud.stick.x>0.0 and hud.stick.x<0.03,"very short precision motion just beyond threshold")
	press(7,right,true)
	drag(2,Vector2(800,500));drag(7,Vector2(400,370),Vector2(-1,-1))
	report(hud.move_id==2 and hud.view_id==7 and hud.stick.length()>.99,"independent ownership after fingers cross halves")
	report(orbit_sum.is_equal_approx(Vector2(-630,-20)) and orbits==1,"look delta belongs to same finger and is emitted only once")
	press(9,Vector2(989,360),true);drag(9,Vector2(970,360));press(9,Vector2(970,360),false)
	report(hud.move_id==2 and hud.view_id==7 and orbits==1,"third finger cannot steal a role")
	press(2,Vector2(800,500),false,true)
	report(hud.move_id<0 and hud.stick==Vector2.ZERO and hud.view_id==7,"cancel left does not drop right")
	press(1,s,true);drag(1,s+Vector2(0,-250))
	press(7,Vector2(400,370),false,true)
	report(hud.view_id<0 and hud.move_id==1 and hud.stick==Vector2.UP,"cancel right does not drop left")
	press(7,Vector2(430,360),true);drag(7,Vector2(1050,360));press(7,Vector2(1050,360),false)
	report(hud.view_id<0 and orbits==1,"an unowned drag entering camera half does not hijack view")
	press(7,right,true)
	hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	drag(7,Vector2(1090,400));drag(1,s+Vector2(10,55))
	report(hud.stick==Vector2.ZERO and hud.move_id<0 and hud.view_id<0 and orbits==1,"focus loss clears both; stale events ignored")
	press(1,s,false);press(7,right,false)
	var lamp:Vector2=hud.light_button.get_global_rect().get_center()
	press(2,lamp,true);drag(2,lamp-Vector2(0,200));drag(2,lamp);press(2,lamp,false)
	report(light_hits==0,"drag off HUD button and back cannot accidentally trigger it")
	tap(0,lamp)
	report(light_hits==1,"one native Android-style tap triggers exactly one lamp signal")
	var ctrl:Vector2=hud.controls_button.get_global_rect().get_center()
	press(2,s,true);drag(2,s+Vector2(0,-100));tap(3,ctrl)
	report(hud.controls_open() and hud.move_id<0 and hud.stick==Vector2.ZERO,"touch settings opens and cancels held stick")
	var panel:Node=hud.controls_panel
	var mode:Vector2=panel.mode.get_global_rect().get_center()
	tap(0,mode)
	report(hud.profile.floating and panel.mode.text=="Под пальцем","real touch changes stick mode once")
	var dz:Rect2=panel.sliders.deadzone.get_global_rect()
	press(5,dz.get_center(),true);drag(5,Vector2(dz.end.x+100,dz.get_center().y));press(5,dz.get_center(),false)
	report(is_equal_approx(hud.profile.deadzone,.30),"touch slider can reach endpoint even if dragging beyond the track")
	var sens:Rect2=panel.sliders.sensitivity.get_global_rect()
	tap(0,Vector2(sens.end.x-1,sens.get_center().y))
	var look:Rect2=panel.sliders.look_sensitivity.get_global_rect()
	tap(0,Vector2(look.end.x-1,look.get_center().y))
	report(is_equal_approx(hud.profile.sensitivity,1.50) and is_equal_approx(hud.profile.look_sensitivity,2.0),"touch controls change both sensitivities")
	tap(0,panel.done_button.get_global_rect().get_center())
	report(not hud.controls_open() and hud.move_id<0 and hud.view_id<0,"done closes modal without gameplay touch-through")
	var fresh=load("res://touch_profile53.gd").new();fresh.load_profile()
	report(fresh.floating and is_equal_approx(fresh.deadzone,.3) and is_equal_approx(fresh.sensitivity,1.5) and is_equal_approx(fresh.look_sensitivity,2.0),"settings survive reload in isolated test profile")
	press(2,s,false)
	var floating_origin:=Vector2(370,530)
	press(1,floating_origin,true);drag(1,floating_origin+Vector2(13,0))
	report(hud.anchor.is_equal_approx(floating_origin) and hud.move_id==1 and hud.stick==Vector2.ZERO,"floating origin follows thumb; configured 30% threshold applied")
	drag(1,floating_origin+Vector2(43,0))
	report(hud.stick.x>.61 and hud.stick.x<.66,"sensitivity curve affects real radial travel without reducing max")
	press(4,right,true);drag(4,right+Vector2(15,10))
	report(orbit_sum.is_equal_approx(Vector2(-600,0)),"look sensitivity scales same-finger pointer displacement")
	press(1,s,false);press(4,right,false)
	tap(0,ctrl);panel=hud.controls_panel;tap(0,panel.reset_button.get_global_rect().get_center())
	report(not hud.profile.floating and is_equal_approx(hud.profile.deadzone,0.08) and is_equal_approx(hud.profile.sensitivity,1.) and is_equal_approx(hud.profile.look_sensitivity,1.),"reset restores real defaults")
	tap(0,panel.done_button.get_global_rect().get_center())
	root.remove_child(hud);hud.free();await process_frame
	print("TOUCH53: %d / %d checks passed (Godot synthetic indexed touch events; not a physical phone)" % [count-failed,count])
	quit(1 if failed>0 else 0)
