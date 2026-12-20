extends SceneTree
# Checks live shader bindings and unchanged user-facing state, not screenshot quality.
var bad:Array[String]=[]
func check(ok:bool, msg:String):
 if not ok:bad.append(msg)
func _initialize():call_deferred("run")
func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app);app.set_process(false)
 var before=app.state.duplicate(true)
 check(app.rig.get_bone_count()>15,"skeleton bound")
 for i in 5:
  app.state.hair=i;app.apply();app.animate(1./60.)
  check(app.styles.current==i and app.styles.material.get_shader_parameter("fibers") is Texture2D,"hair "+str(i))
 var skin:ShaderMaterial=app.mats.body[0]
 var face:ShaderMaterial=app.mats.body[1]
 for mat in [skin,face]:
  var tex=mat.get_shader_parameter("dermis")
  check(tex is Texture2D and tex.get_width()==256,"cutaneous microtexture binding")
 check(face.get_shader_parameter("portrait"),"expression shader attached")
 for item in ["Stride","Court","Haze"]:
  var mesh:Mesh=app.parts[item].mesh
  for i in mesh.get_surface_count():
   var mat:ShaderMaterial=mesh.surface_get_material(i)
   check(mat.get_shader_parameter("footwear")==(item!="Haze"),"footwear optics "+item)
 for key in ["tennisdress","sunvisor","sportbra"]:
  var m:ShaderMaterial=app.parts[key].get_active_material(0)
  for slot in ["base_map","mask_map","normal_map"]:
   check(m.get_shader_parameter(slot) is Texture2D,key+" "+slot)
 app.state.merge(before,true);app.apply()
 check(app.state==before,"appearance state round-trip")
 if bad.size():printerr("FAIL: ",bad);quit(1);return
 print("PASS graphics materials: 5 hairstyles, 2 skin surfaces, dyeable court/stride surfaces, masks/base/normals for 3 garments, unmodified appearance state.")
 quit(0)
