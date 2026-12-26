extends SceneTree
# Confirm actual #62 editor instance derives all body targets from the baked,
# free rest model. Existing save states need no new key; no store API is called.
const SAMPLES = [
 Vector3(.000985976,1.049497604,-.039754100),
 Vector3(.001629761,1.112300634,-.038823180),
 Vector3(.000609093,1.175146580,-.055618435),
 Vector3(.001176534,1.236366034,-.071228489),
 Vector3(.001441557,1.299902916,-.082813472),
 Vector3(.001767305,1.354380846,-.081579447),
]
var failures: Array = []
var checks := 0

func _initialize():
 run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures.append(label)
  printerr("BACK62 FAILURE ", label)

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():
  printerr("BACK62 requires a disposable XDG_DATA_HOME.")
  quit(2)
  return
 var s = load("res://studio.tscn").instantiate()
 root.add_child(s)
 for i in 4: await process_frame
 s.career_game.audio_session.title.play_requested.emit()
 for i in 4: await process_frame
 var body: MeshInstance3D = s.parts.body
 check(body != null, "runtime body")
 var xyz: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for expected in SAMPLES:
  var nearest := 1.0
  for p in xyz:
   nearest = minf(nearest,p.distance_to(expected))
  # Runtime glTF import can quantize vertices; much tighter than shape difference.
  check(nearest < .00018, "rest sample "+str(expected)+"; distance "+str(nearest))
 check(body.find_blend_shape_by_name("chest")>=0,"chest preserved")
 check(body.find_blend_shape_by_name("seatCurve")>=0,"hip preserved")
 check(s.morphs.head.find_blend_shape_by_name("face")>=0,"facial morph preserved")
 s.career_game.audio_session.director.shutdown()
 s.career_game.life.minute_hook=Callable()
 s.queue_free()
 for i in 8: await process_frame
 print("BACK62 ",checks," checks, failures=",failures)
 quit(0 if failures.is_empty() else 1)
