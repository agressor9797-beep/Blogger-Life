extends SceneTree
## Use a dedicated test XDG_DATA_HOME. The legacy56 flag skips #57 menu/audio so
## this audit drives the real room motor with its independent sound-event probe.
## godot --headless --fixed-fps 60 --path project -s res://tests/test_foot57.gd -- --legacy56
const Contact = preload("res://audio/foot_contact.gd")
const Soles = preload("res://sole_profiles.gd")
class Capture:
    extends RefCounted
    var events := []
    var detector
    var tick := 0
    var trial := ""
    func footstep(surface: String, footwear: String, position: Vector3):
        events.append({"trial":trial,"tick":tick,"side":detector.last_side,"surface":surface,"footwear":footwear,"point":[position.x,position.y,position.z]})

var d = Contact.new()
var sink = Capture.new()
var errs := []
var trials := []
var rig: Skeleton3D
var bones := [-1,-1]
var inv := [Basis.IDENTITY,Basis.IDENTITY]
var samples := []
var stage
var r

func _initialize():
    run.call_deferred()

func check(ok: bool, message: String):
    if not ok:
        errs.append(message)
        push_error(message)

func ground_truth(side: int) -> Vector3:
    # Independent reference, sampled AFTER posing against the original shoe's
    # convex footprint. Not mocap.planted_point and not the detector's state.
    var b := rig.get_bone_global_pose(bones[side])
    var turn := Basis(Vector3.UP,stage.spin)
    var scale_y: float = stage.pivot.scale.y
    var p: Vector3 = stage.pivot.position + turn * Vector3(b.origin.x, b.origin.y * scale_y, b.origin.z)
    var orient: Basis = turn * b.basis.orthonormalized() * inv[side]
    var lowest := Vector3(0,INF,0)
    for vertex: Vector3 in Soles.flat_points[Soles.kind(stage.state.foot)][side]:
        var v := orient*vertex
        if v.y < lowest.y:
            lowest = v
    return p+Vector3(lowest.x,lowest.y*scale_y,lowest.z)

var toe_vertices=[PackedVector3Array(),PackedVector3Array()]
var toe_shifts=[PackedVector3Array(),PackedVector3Array()]
var toe_active=0
var toe_support=0
var toe_support_errors=0
var toe_shoe_errors=0
var toe_lowest_air=INF
var toe_max_shift=0.
var toe_max_weight=0.
func audit_toes():
 var barefoot=stage.visible_footwear()==0
 var h:float=stage.pivot.scale.y
 var turn=Basis(Vector3.UP,stage.spin)
 for side in 2:
  var weight:float=stage.morphs.feet.bare.get_blend_shape_value(side)
  if not barefoot:
   if absf(weight)>.00001:toe_shoe_errors+=1
   continue
  var oracle:Vector3=ground_truth(side)
  if oracle.y<=.015 or r.walk.contacts[side]>=.58:
   toe_support+=1
   if weight!=0.:toe_support_errors+=1
  if weight<=.00001:continue
  toe_active+=1;toe_max_weight=maxf(toe_max_weight,weight)
  var foot=rig.get_bone_global_pose(bones[side])
  var orient:Basis=turn*foot.basis.orthonormalized()*inv[side]
  var ankle_y:float=stage.pivot.position.y+foot.origin.y*h
  for i in toe_vertices[side].size():
   var d:Vector3=toe_shifts[side][i]*weight
   var pt:Vector3=orient*(toe_vertices[side][i]+d)
   toe_lowest_air=minf(toe_lowest_air,ankle_y+pt.y*h)
   toe_max_shift=maxf(toe_max_shift,d.length())
func run():
    stage=load("res://studio.tscn").instantiate()
    root.add_child(stage)
    var game=stage.career_game
    if not game.is_created():
        stage.state.name="Проверка шага"
        game.confirm_creation()
        if game.has_method("_select_start_mode"):game._select_start_mode("sandbox")
        game._finish_creation()
    for i in 6:
        await physics_frame
    r=stage.roam
    check(is_instance_valid(r),"real apartment must open")
    if not is_instance_valid(r):
        quit(2)
        return
    r.set_physics_process(false)
    game.life.real_seconds_per_game_hour=999999.
    rig=stage.rig
    for side in 2:
        bones[side]=rig.find_bone("Foot.L" if side==0 else "Foot.R")
        inv[side]=rig.get_bone_global_rest(bones[side]).basis.orthonormalized().inverse()
    var raw=stage.morphs.feet.bare.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for v:Vector3 in raw:
        var w=stage.morphs.feet.toe_endpoint(v)-v
        if w.length_squared()<1e-14:continue
        var side=0 if v.x>0. else 1
        toe_vertices[side].append(v-rig.get_bone_global_rest(bones[side]).origin)
        toe_shifts[side].append(w)
    d.bind(r,sink)
    sink.detector=d
    for pair in [[Vector3(.3,0,.8),"carpet"],[Vector3(3.0,0,2.),"tile"],[Vector3(1.7,0,2.1),"wood"]]:
        check(d.surface_at(pair[0])==pair[1],"floor material "+str(pair))
    for variant in [[0,1.0],[1,.65],[2,.80],[3,.85],[4,.40]]:
        stage.state.foot=variant[0]
        stage.apply()
        var strength: float = variant[1]
        await trial("tile_shoe%d"%int(variant[0]),Vector3(-.72,0,2.22),Vector3.RIGHT,3.98,strength,true)
        await trial("rug_shoe%d"%int(variant[0]),Vector3(.40,0,-.64),Vector3.BACK,2.80,strength,true)
    await trial("silent_walk_menu",Vector3(-.72,0,2.22),Vector3.RIGHT,2.,.7,false)
    check(toe_active>30 and toe_max_weight>.2,"toe flex driven by real swing frames")
    check(toe_support>30 and toe_support_errors==0 and toe_shoe_errors==0,"zero toe correction on support and in all footwear")
    check(toe_lowest_air>.005 and toe_max_shift<.007,"deformed nail and toe clearance during swing")
    print("TOE63 active_frames=",toe_active," support_checks=",toe_support," support_errors=",toe_support_errors," shoe_errors=",toe_shoe_errors," max_weight=",toe_max_weight," min_deformed_toe_Y_mm=",toe_lowest_air*1000.," max_end_displacement_mm=",toe_max_shift*1000.)
    var report={"engine":Engine.get_version_info().string,"mode":"Godot headless; real game motor, final rig, measured outsole vertices; not Android","trials":trials,"events":sink.events,"failures":errs}
    if OS.get_environment("FOOT57_LOG")!="":
        var f=FileAccess.open(OS.get_environment("FOOT57_LOG"),FileAccess.WRITE)
        f.store_string(JSON.stringify(report,"  "))
        f.close()
        var sample_file=FileAccess.open(OS.get_environment("FOOT57_LOG")+".jsonl",FileAccess.WRITE)
        for o in samples:sample_file.store_line(JSON.stringify(o))
        sample_file.close()
    print("FOOT57 ",JSON.stringify(trials)," checks=",errs)
    d.audio=null
    sink.detector=null
    quit(0 if errs.is_empty() else 1)

func trial(label: String,start: Vector3,direction: Vector3,distance: float,strength: float,audible: bool):
    r.body.position=start
    r.drive=Vector3.ZERO
    r.body.velocity=Vector3.ZERO
    r.hud.stick=Vector2.ZERO
    d.reset()
    for i in 35:
        await physics_frame
        r._physics_process(1./60.)
    var first: int = sink.events.size()
    sink.trial=label
    var previous: Vector3 = r.body.position
    var moved:=0.
    var i:=0
    var finished:=false
    var stopped:=0
    var silent_events:=0
    var idle_frames:=0
    var max_gap:=-INF
    # Mark an independent heel/forefoot contact from the FINAL rigged shoe
    # vertices reaching <=4mm after three samples clearly above 18mm (no detector latch,
    # MoCap confidence, or precomputed planted point is used in this oracle).
    var reference_armed := [false,false]
    var high_samples := [0,0]
    var expected := []
    var drift := 0
    var unexpected := 0
    var misses := 0
    while i<1150:
        await physics_frame
        var command: Vector3 = direction.rotated(Vector3.UP,-r.movement_yaw())*strength
        r.hud.stick=Vector2.ZERO if finished else Vector2(command.x,command.z)
        r._physics_process(1./60.)
        audit_toes()
        var p: Vector3 = r.body.position
        var vel: Vector3 = (p-previous)*60.
        vel.y=0.
        previous=p
        if not finished:moved+=(vel/60.).dot(direction)
        sink.tick=i
        var old_n: int = sink.events.size()
        d.step(vel,1./60.,not audible)
        if vel.length()<.025:
            idle_frames+=1
            silent_events+=sink.events.size()-old_n
        var oracle := [ground_truth(0),ground_truth(1)]
        for side in 2:
            var ground: Vector3 = oracle[side]
            if vel.length()<.035 or not audible or r.walk.state_key in ["idle","pivot"]:
                reference_armed[side]=false
                high_samples[side]=0
            else:
                high_samples[side]=high_samples[side]+1 if ground.y>.018 else 0
                if high_samples[side]>=3:reference_armed[side]=true
                if reference_armed[side] and ground.y<=.004:
                    expected.append({"tick":i,"side":side,"matched":false})
                    reference_armed[side]=false
        for evt in range(old_n,sink.events.size()):
            var event: Dictionary = sink.events[evt]
            var ref: Vector3 = oracle[event.side]
            var gap: float = ref.y
            max_gap=maxf(max_gap,gap)
            check(gap<.0045,"false airborne event %s tick %d %f"%( [label,i,gap] ))
            check(event.footwear==("bare" if int(stage.state.foot)==0 else "shoe"),"footwear "+label)
            check(d.surface_at(ref)==event.surface,"event surface disagrees with final foot "+label)
        samples.append([label,i,vel.length(),r.walk.state_key,r.walk.contacts.x,r.walk.contacts.y,oracle[0].y,oracle[1].y,old_n,sink.events.size()])
        if moved>=distance:finished=true
        if finished:
            stopped+=1
            if stopped>45:break
        i+=1
    var count: int = sink.events.size()-first
    check(finished,"route reached destination "+label+" moved "+str(moved))
    check(silent_events==0,"no audible steps with stationary capsule")
    check(count>=3 if audible else count==0,"event count "+label+" "+str(count))
    for ei in range(first,sink.events.size()):
        var ev: Dictionary = sink.events[ei]
        var chosen: Dictionary = {}
        var difference:=9999
        for candidate in expected:
            var gap:=absi(int(candidate.tick)-int(ev.tick))
            if not candidate.matched and candidate.side==ev.side and gap<difference:
                difference=gap
                chosen=candidate
        if difference<=3:
            chosen.matched=true
            drift=maxi(drift,difference)
        else:
            unexpected+=1
    for candidate in expected:
        if not candidate.matched:misses+=1
    check(misses==0,"missed independently detected contacts "+label+": "+str(misses))
    check(unexpected==0,"unmatched event "+label+": "+str(unexpected))
    trials.append({"expected_actual_contacts":expected.size(),"misses":misses,"unmatched_events":unexpected,"max_timing_delta_ticks":drift,"route":label,"distance_m":moved,"events":count,"idle_frames":idle_frames,"false_idle":silent_events,"highest_sole_at_event_mm":max_gap*1000. if count else null,"frames":i})
