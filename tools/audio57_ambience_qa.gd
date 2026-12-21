extends SceneTree
# Real Godot audio-mixer integration: dummy output device, real imported streams.
# Run with Godot 4.5.1 --headless --audio-driver Dummy --path project -s /absolute/path/to/this.gd
class Roamer extends Node3D:
 var body:=CharacterBody3D.new()
func _initialize():call_deferred("run")
var n:=0
var bad:Array=[]
func check(ok:bool,what:String)->void:
 n+=1
 if not ok:bad.append(what);printerr("FAIL: ",what)
 else:print("OK: ",what)
func run():
 var stage:=Node3D.new()
 root.add_child(stage);current_scene=stage
 var roamer:=Roamer.new();stage.add_child(roamer);roamer.add_child(roamer.body)
 var cam:=Camera3D.new();roamer.add_child(cam);cam.position=Vector3(-.2,1.3,-1.);cam.current=true
 var director=load("res://audio/director.gd").new(); stage.add_child(director);director.setup(stage)
 # Capture AFTER all the real 2D and positional voices have been mixed.
 var master:=AudioServer.get_bus_index("Master")
 var capture:=AudioEffectCapture.new();capture.buffer_length=.3
 AudioServer.add_bus_effect(master,capture)
 for bus in ["Music","Ambience","SFX","UI"]:
  check(AudioServer.get_bus_index(bus)>0,"bus "+bus)
 director.set_scene("title")
 await create_timer(.48).timeout
 var data:=capture.get_buffer(mini(1024,capture.get_frames_available()))
 var p:=0.
 for sample in data:p=maxf(p,sample.length())
 # Some Dummy backends don't tick; use a delayed second read for calibration.
 capture.clear_buffer();await create_timer(.55).timeout
 data=capture.get_buffer(mini(4096,capture.get_frames_available()))
 for sample in data:p=maxf(p,sample.length())
 print("actual Master peak (linear): ",p)
 check(p>.0001,"nonzero actual stereo PCM from Godot mix")
 var first:String=director.previous_track["title"]
 director.music[director.focus].seek(director.music[director.focus].stream.get_length()-.75)
 director.fade_age=director.FADE
 await create_timer(.32).timeout
 check(first!=director.previous_track["title"],"end-of-song handoff without immediate repeat")
 check(director.music[0].playing and director.music[1].playing,"both soundtrack voices overlap, not hard cut")
 director.set_scene("editor");check(director.previous_track["editor"].begins_with("editor"),"fitting room music")
 director.bind_room(roamer);director.set_clock(450);director.set_scene("day")
 await create_timer(.16).timeout
 var a=director.environment
 check(a.beds["fridge"].playing and a.beds["pc"].playing and a.beds["city"].playing,"three independent physical daytime sources")
 check(a.beds["fridge"].position.distance_to(a.beds["pc"].position)>3.,"correctly separated appliance emitters")
 check(a.beds["fridge"].max_distance<a.beds["city"].max_distance and not a.beds["night"].playing,"different attenuation, silent daytime night layer")
 a.timers.bird=0.;a.timers.car=0.;await create_timer(.25).timeout
 check(a.spots["bird"].playing and a.spots["car"].playing,"morning songbird and moving car")
 var x:float=a.spots["car"].position.x;await create_timer(.35).timeout
 check(absf(x-a.spots["car"].position.x)>.001,"car travels past real windows")
 director.set_clock(1350);await create_timer(.12).timeout
 check(director.context=="night" and a.beds["night"].playing and a.beds["city"].volume_db< -18.,"clock changes music + exterior layers")
 var v:Vector3=roamer.to_global(Vector3(.5,.02,-.6))
 director.footstep("wood","shoe",v);await process_frame
 var found=false
 for voice in director.space:
  if voice.playing and voice.stream.resource_path.contains("step_wood_shoe_") and voice.global_position.is_equal_approx(v):found=true
 check(found,"sampled footsteps originate at actual contact")
 director.event("fridge_open");await process_frame
 found=false
 for voice in director.space:
  if voice.playing and voice.stream.resource_path.contains("fridge_open_") and voice.global_position.x>2.:found=true
 check(found,"door foley localised to fridge")
 for id in director.FX:
  for i in [1,2,3]:
   if director._clip(id+"_"+str(i))==null:bad.append(id+"_"+str(i))
 for surface in ["wood","carpet","tile"]:
  for footwear in ["bare","shoe"]:
   for i in [1,2,3,4]:
    if director._clip("step_"+surface+"_"+footwear+"_"+str(i))==null:bad.append(surface+footwear+str(i))
 check(director.samples.size()==director.FX.size()*3+24,"all unique foley samples imported and loadable")
 director.set_paused(true);paused=true
 director.event("ui");await process_frame
 check(a.beds["fridge"].stream_paused and not director.music[director.focus].stream_paused,"ordinary pause holds room, keeps soundtrack")
 found=false
 for voice in director.plane:
  if voice.bus==&"UI" and voice.playing and not voice.stream_paused:found=true
 check(found,"menu audible even with entire SceneTree paused")
 director.set_backgrounded(true)
 check(director.music[director.focus].stream_paused,"Android suspension also holds music")
 director.set_backgrounded(false);paused=false;director.set_paused(false)
 check(not a.beds["fridge"].stream_paused and not director.music[director.focus].stream_paused,"independent resume")
 director.set_level("ambient",0.);director.set_level("master",.83);director.flush_levels()
 check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")),"zero actually mutes the bus")
 var c:=ConfigFile.new()
 check(c.load(director.SAVE)==OK and is_equal_approx(c.get_value("sounds","master",0.),.83),"levels reach dedicated save file")
 director.set_scene("editor")
 check(not a.beds["city"].playing and not a.spots["car"].playing,"room sounds stop on entering wardrobe")
 var stable:Array=[]
 for round_ in 2:
  for j in 16:
   director.set_scene(["title","editor","day","night"][j%4])
   await create_timer(.065).timeout
  await create_timer(2.85).timeout
  stable.append(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)))
 print("resource count after 16 and 32 context switches: ",stable)
 check(absi(stable[0]-stable[1])<=2,"repeated switching releases outgoing streams")
 check(director.music.size()==2 and director.space.size()==9 and director.plane.size()==5,"fixed voice pool after room switching")
 print("Godot audio integration: ",n," checks; failures: ",bad)
 AudioServer.remove_bus_effect(master,AudioServer.get_bus_effect_count(master)-1)
 director.shutdown();stage.queue_free();await create_timer(.48).timeout
 quit(0 if bad.is_empty() else 1)
