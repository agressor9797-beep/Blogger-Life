extends SceneTree
# Run with -- --legacy56 --diagnostics-test. In a real renderer use --full-pair for 2x60s.
# Fresh disposable user directory is REQUIRED. No pretend GPU metrics on headless.
var failures=[]
func check(ok:bool,what:String):
 if not ok:failures.append(what)
func _initialize():call_deferred("run")
func run():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 var g=stage.career_game
 if g.is_created():print("requires fresh XDG_DATA_HOME");quit(2);return
 if not g.life.create_profile63("career",stage.state,{"owned":g.FREE.duplicate(),"wear":stage.panel.lookbook.snapshot()}):quit(3);return
 g.open_world()
 var r=g.roam
 stage.graphics.set_option("diagnostics_enabled",true)
 check(r.hud.diagnostics_button.visible,"career diag option")
 r.open_diagnostics_panel()
 var d=r.diagnostics
 if not is_instance_valid(d):print("diagnostic access refused");quit(4);return
 var minute=g.life.s.minute
 var saved_modes=stage.graphics.values.duplicate(true)
 var orig_fps=Engine.max_fps
 var p=r.body.position
 var full="--full-pair" in OS.get_cmdline_user_args()
 for enabled in [false,true]:
  var policy="adaptive" if enabled else "fixed"
  p=r.body.position
  if full:
   # Simulate the real menu button signal; no private runner option overrides.
   var b=d.panel.find_child("DiagnosticsAdaptive63" if enabled else "DiagnosticsFixed63",true,false)
   b.pressed.emit()
  else:
   var opt={"quick":true,"qa_headless":true,"qa_duration_s":.55,"qa_warmup_s":.15}
   var row={"mode":0,"scale":.50,"clean_scale":policy,"capture_profile":"frame_clock","sample_pss":false}
   check(d.start([row],opt),"start")
  check(d.active() and not d.panel.visible and not r.hud.visible,"no HUD")
  check(not d._draw_panel and not d._collect_counters and not d._render_timer and not d._pss_recording_enabled,"no competing monitors")
  check((stage.graphics._benchmark_governor!=null)==enabled,"governor active only for adaptive")
  check(Engine.max_fps==30,"both capped 30")
  var deadline=Time.get_ticks_msec()+(75000 if full else 8000)
  while d.active() and Time.get_ticks_msec()<deadline:await process_frame
  if d.active():print("TIMEOUT ",policy);quit(5);return
  var c=d.report.cases[0]
  check(d.report.build.build_number==63 and d.report.build.application_id==null,"real desktop metadata")
  check(c.scale_selection==policy and not c.scale_trace.is_empty(),"scale mode/timeline")
  check(c.telemetry_samples.is_empty() and not c.config.pss_recording_enabled and not c.config.render_time_queries,"no PSS or costly queries")
  check(g.life.s.minute==minute,"no career tick "+str([g.life.s.minute,minute]))
  check(Vector2(r.body.position.x-p.x,r.body.position.z-p.z).length()<.0001,"XZ restored "+str([p,r.body.position]))
  check(stage.graphics.values==saved_modes and Engine.max_fps==orig_fps and stage.graphics._benchmark_governor==null,"restore")
  if full:check(c.status=="complete" and c.stats.sample_count>10,"render coverage")
  print("CLEAN63 ",policy," ",d.report_path," samples=",c.stats.sample_count," tier changes=",c.scale_trace.size()," status=",c.status)
 # Also exercise a mid-run interruption (the Android focus/back path calls cancel).
 var row={"mode":0,"scale":.50,"clean_scale":"adaptive","capture_profile":"frame_clock","sample_pss":false}
 var opts={"qa_headless":true,"qa_duration_s":.55,"qa_warmup_s":.15}
 check(d.start([row],opts),"cancel start")
 d.cancel("qa_interrupt")
 check(d.report.status=="cancelled" and not d.active() and stage.graphics._benchmark_governor==null and Engine.max_fps==orig_fps and g.life.s.minute==minute,"cancel restores state")
 d.close()
 stage.graphics.set_option("diagnostics_enabled",false)
 check(not r.hud.diagnostics_button.visible and r.diagnostics==null,"disable removes callbacks/panel")
 stage.free()
 print("CLEAN63_RESULT failures=",failures)
 quit(int(not failures.is_empty()))
