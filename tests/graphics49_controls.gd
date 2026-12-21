extends SceneTree
# Isolate user data by setting XDG_DATA_HOME before running.
func _initialize():call_deferred("go")
func go():
 if OS.get_environment("ATELIER_TEST")!="1":
  push_error("Use ATELIER_TEST=1 with disposable user data."); quit(2);return
 var path:=str(ProjectSettings.get_setting("application/run/main_scene"))
 var stage=load(path).instantiate()
 root.add_child(stage)
 await process_frame
 stage.panel.enter_home()
 await process_frame
 var gfx=stage.graphics
 gfx.open()
 gfx.select_preset(1,false)
 var requested := {"fps":60,"scale":.85,"shadows":3,"textures":0,"lighting":2,"aa":0,"detail":3}
 for key in requested:
  var target: Variant=requested[key]
  var button: Button=gfx.panel.value_buttons[key]
  var tries:=0
  while gfx.values[key]!=target and tries<6:
   var p:=button.get_global_rect().get_center()
   for down in [true,false]:
    var e:=InputEventMouseButton.new()
    e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=down
    root.push_input(e,true);await process_frame
   tries+=1
  assert(gfx.values[key]==target,"Manual control "+key)
 assert(Engine.max_fps==60 and is_equal_approx(root.scaling_3d_scale,.85))
 assert(is_equal_approx(root.mesh_lod_threshold,.43) and root.msaa_3d==0)
 assert(stage.key_light.shadow_enabled and is_equal_approx(stage.key_light.directional_shadow_max_distance,12.))
 assert(stage.roam.room._lighting==2 and stage.roam.room.get_node("BedroomWarmFill").light_energy>.24)
 gfx.close()
 stage.roam.exit_test()
 await process_frame
 stage.queue_free()
 await process_frame
 var again=load(path).instantiate()
 root.add_child(again)
 await process_frame
 assert(again.graphics.values==requested)
 assert(again.graphics.profile_index==-1 and Engine.max_fps==60)
 print("PASS all 7 controls via real clicks, render settings, restore a custom profile in fresh Studio")
 again.queue_free()
 await process_frame
 quit()
