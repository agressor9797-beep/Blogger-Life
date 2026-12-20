extends SceneTree
# Actual editor bind weights; compare runtime cage to 3D authoring endpoints.
var issues=[]
var checks=0
func check(x,msg):
 checks+=1
 if not x:issues.append(msg)
func _initialize():call_deferred("go")
func go():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage);stage.set_process(false)
 var plus=stage.morphs.body_keys.find("chest")
 var minus=stage.morphs.body_keys.find("chestCompact")
 check(plus>=0 and minus>=0 and plus!=minus,"two artist endpoints")
 var samples=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("THORAX_REFERENCE")))
 if not samples is Array:printerr("THORAX_REFERENCE must point to a fixture file");quit(2);return
 for a in samples:
  var p=Vector3(a[0],a[1],a[2]);var dmax=Vector3(a[3],a[4],a[5]);var dmin=Vector3(a[6],a[7],a[8])
  check(dmax.distance_to(stage.morphs.chest_delta(p))<0.000002,"full differs from authoring file")
  check(dmin.distance_to(stage.morphs.chest_delta(p,true))<0.000002,"compact differs from authoring file")
 var face_value=stage.state.face
 var hair_value=stage.state.hair
 for s in [0,5,25,48,49,50,51,52,75,95,100]:
  stage.panel.choose("chest",s)
  var wup=stage.parts.body.get_blend_shape_value(plus);var wlo=stage.parts.body.get_blend_shape_value(minus)
  check(wup>=0 and wup<=1 and wlo>=0 and wlo<=1 and wup*wlo<.000001,"nonnegative independent bases")
  if s==0:check(is_equal_approx(wlo,1.) and is_zero_approx(wup),"full compact target")
  if s==50:check(is_zero_approx(wup+wlo),"neutral")
  if s==100:check(is_equal_approx(wup,1.) and is_zero_approx(wlo),"full target")
  for key in ["shirt","Haze","Rider","Cloud","Noir","sportbra","tennisdress","Luna","Satin"]:
   var n=stage.parts[key]
   check(is_equal_approx(n.get_blend_shape_value(plus),wup) and is_equal_approx(n.get_blend_shape_value(minus),wlo),key+" follows both keys")
  check(stage.state.hair==hair_value and stage.state.face==face_value,"isolated edit")
 check(not stage.state.has("chestCompact"),"internal morph must not leak into saves")
 check(stage.panel.persist(),"save")
 var save_data=JSON.parse_string(FileAccess.get_file_as_string("user://one-look.json"))
 check(save_data.chest==100 and not save_data.has("chestCompact"),"legacy numeric save schema")
 if not issues.is_empty():printerr("FAIL torso40: ",issues.slice(0,10));quit(1);return
 print("PASS torso40: ",checks," checks: Blender endpoint agreement at sampled coordinates, editor slider, rigged garment bindings, legacy schema.")
 quit()
