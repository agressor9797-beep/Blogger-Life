extends SceneTree
var fail=[]
var looks=0
func _initialize():call_deferred("run")
func need(ok,text):
 if not ok:fail.append(text)
func run():
 var stage=load("res://studio.tscn").instantiate();root.add_child(stage);stage.set_process(false)
 for id in ["Luna","Iris","Satin"]:
  var part=stage.parts[id]
  need(part.mesh!=stage.parts.body.mesh,"garment references body geometry: "+id)
  need(part.skin==stage.parts.body.skin and part.get_node(part.skeleton)==stage.rig,"wrong skin "+id)
  var count=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
  need(count>1800 and count!=stage.parts.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),"missing cut pattern "+id)
  need(part.get_blend_shape_count()==stage.morphs.body_keys.size(),"lost fit targets "+id)
  var a=part.mesh.surface_get_arrays(0)
  for k in count:
   var weight=0.
   for w in 4:
    weight+=a[Mesh.ARRAY_WEIGHTS][4*k+w]
   if absf(weight-1.)>.0002:
    fail.append("weight "+id+" "+str(k));break
 for size in [0,50,100]:
  for key in ["hip","waist","weight","muscle","chest","shoulder","arms","legs","torso","legLength","chestLift","chestSpacing","seatCurve","seatLift"]:stage.state[key]=size
  for top in [false,true]:
   for bottom in [false,true]:
    for d in 6:
     for extra in ["","tennisdress","sportbra"]:
      stage.state.merge({"satin_top":top,"satin_bottom":bottom,"vest":2,"denims":d,"batch_top":extra,"linen":4},true)
      stage.apply();looks+=1
      var sat=stage.parts.Satin
      need(sat.material_override.get_shader_parameter("bra")==bool(top and extra!="sportbra"),"wrong upper panel")
      need(sat.material_override.get_shader_parameter("high_cut")==bottom,"wrong lower panel")
      need(sat.visible==bool((top and extra!="sportbra") or bottom),"wrong visibility")
      need(stage.parts.Iris.visible==not bottom,"wrong brief")
      for key in ["Satin","Iris","Luna"]:
       var p=stage.parts[key]
       for i in p.get_blend_shape_count():need(is_equal_approx(p.get_blend_shape_value(i),stage.parts.body.get_blend_shape_value(i)),"divergent fit "+key)
       need(p.material_override.get_shader_parameter("dye")==Color(stage.colors[4]),"dye "+key)
 stage.career_game.audio_session.director.shutdown()
 stage.career_game.life.minute_hook=Callable()
 stage.queue_free()
 stage=null
 for i in 12:await process_frame
 if fail.size()>0:printerr(fail.slice(0,10));quit(1);return
 print("PASS foundation: 4 actual fitted cuts; all per-vertex weights normalized; ",looks," layered looks across three morph sizes including jeans, skirt, shorts, dress, sport top and leggings.")
 quit(0)
