extends SceneTree
# Headless control-path only. Real game stage, no fake GPU or Android FPS.
var errors:=PackedStringArray()
var checks:=0
func check(b:bool,label:String):
 checks+=1
 if not b:errors.append(label)
func _initialize():call_deferred("go")
func go():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 var game=stage.career_game
 if game.is_created():printerr("Requires disposable save");quit(2);return
 if not game.life.create_profile63("career",stage.state,{"owned":game.FREE.duplicate(),"wear":stage.panel.lookbook.snapshot()}):quit(3);return
 game.open_world()
 var r=game.roam
 var nb=0
 var tri=0
 var deviation=0.
 for mi in r.room._draw_nodes51:
  var arr=mi.mesh.surface_get_arrays(0)
  var normal:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
  var field:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
  tri+=mi.mesh.surface_get_array_index_len(0)/3
  for i in normal.size():
   var n=normal[i]
   var expected90=Vector2(maxf(0.,n.dot(Vector3(-.531,.438,-.725))),maxf(0.,n.dot(Vector3(-.41,.43,-.80))))
   deviation=maxf(deviation,expected90.distance_to(field[i]))
   nb+=1
 print("STATIC90 vertices=",nb," triangles=",tri," max_error=",deviation)
 check(nb>0 and deviation<.0002,"angular field")
 var count=0
 for node in r.room._draw_nodes51:
  if node.material_override==r.room._floor88:
   count+=1
   check(node.name.begins_with("Built_floors_") and node.get_aabb().end.y<.03,"floor bounds")
   var uv=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
   for point in uv:
    if roundi(point.x) not in [1,5,7]:errors.append("unexpected kind")
 check(count>0 and r.room._lighting87.materials.has(r.room._floor88),"floor path")
 print("FLOOR88 batches=",count)
 r.room.set_optimized_lighting51(false)
 r.room.set_optimized_lighting51(true)
 check(r.room._draw_nodes51.filter(func(node):return node.material_override==r.room._floor88).size()==count,"restore batches")
 stage.graphics.select_preset(3,false)
 stage.graphics.set_option("diagnostics_enabled",true)
 r.open_diagnostics_panel()
 var d=r.diagnostics
 check(is_instance_valid(d) and d.can_switch_light87(),"native lamp A/B accessible")
 check(d.panel.find_child("DiagnosticsLight87AB",true,false).visible,"actual comparison button visible")
 check(d.panel._native_suite(),"native-only suite on Ultra default")
 var before=stage.graphics.values.duplicate(true)
 var pos=r.body.position
 var minute=game.life.s.minute
 var caps=Engine.max_fps
 var plan=[]
 for enabled in [false,true,true,false]:
  plan.append({"mode":0,"scale":1.0,"clean_scale":"native","capture_profile":"frame_clock","sample_pss":false,"optimized_light87":enabled})
 var opts={"quick":true,"light87_comparison":true,"qa_headless":true,"qa_duration_s":.55,"qa_warmup_s":.15}
 check(d.start(plan,opts),"start native comparison")
 if not d.active():printerr(d.last_error);quit(4);return
 check(not d.panel.visible and not r.hud.visible and not d._collect_counters and not d._pss_recording_enabled,"quiet measurement")
 var deadline=Time.get_ticks_msec()+12000
 while d.active() and Time.get_ticks_msec()<deadline:await process_frame
 check(not d.active() and d.report.cases.size()==4,"four legs finished")
 if d.active():d.cancel("qa_timeout")
 var expected=[false,true,true,false]
 for i in range(d.report.cases.size()):
  var leg:Dictionary=d.report.cases[i]
  check(leg.light87_actual==expected[i],"actual light path "+str(i))
  check(leg.clean_protocol.allowed_scales==[1.0] and leg.telemetry_samples.size()==0 and not leg.config.pss_recording_enabled,"native and quiet leg "+str(i))
 check(d.optimized_light87() and stage.graphics.values==before and Engine.max_fps==caps and is_equal_approx(root.scaling_3d_scale,1.0),"all settings and light path restored")
 check(r.body.position.distance_to(pos)<.0001 and is_equal_approx(game.life.s.minute,minute),"world state restored")
 check(d.start(plan,opts),"second start for cancel test")
 d.cancel("manual_cancel_QA")
 check(d.optimized_light87() and root.scaling_3d_scale==1.0 and stage.graphics.values==before,"cancel restored")
 check(int(d.report.build.build_number)==90,"new revision")
 d.close()
 stage.free()
 print("LIGHT87_AB_ROOM checks=",checks," errors=",errors)
 quit(int(not errors.is_empty()))
