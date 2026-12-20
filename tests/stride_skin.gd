extends SceneTree
# Validate the mesh that the game consumes, not a Python-only GLB simulation.
func _initialize():call_deferred("run")
func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app);app.set_process(false)
 var native=load("res://data/kit.glb").instantiate()
 var original=native.find_child("Stride",true,false)
 var rendered=app.parts.Stride
 var fixture=preload("res://stride_skin.gd")
 var remaps=fixture.bind_remaps(rendered.skin)
 var changed=0
 var affected=0
 var failures=0
 for s in original.mesh.get_surface_count():
  var b=rendered.mesh.surface_get_arrays(s)
  var a=original.mesh.surface_get_arrays(s)
  for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_WEIGHTS]:
   if a[channel]!=b[channel]:failures+=1
  var expected=fixture.repair(a,remaps)
  var weights:PackedFloat32Array=b[Mesh.ARRAY_WEIGHTS]
  var old:PackedInt32Array=original.mesh.surface_get_arrays(s)[Mesh.ARRAY_BONES]
  var fresh:PackedInt32Array=b[Mesh.ARRAY_BONES]
  for j in fresh.size():
   if fresh[j]!=old[j] and weights[j]>0.:changed+=1
   if fresh[j]!=a[Mesh.ARRAY_BONES][j]:failures+=1
  affected+=expected
  print(original.mesh.surface_get_material(s).resource_name," corrected expected ",expected)
 native.free()
 if failures==0 and changed==affected and affected>300:
  print("PASS Stride corrected ",changed," cross-shoe influences; no positions, UVs, indices, or scalar weights differ.")
  quit(0)
 else:
  printerr("change ",changed," expected ",affected," failures ",failures)
  quit(1)
