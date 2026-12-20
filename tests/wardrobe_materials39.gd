extends SceneTree
# Run against actual assembled materials; do not modify saves.
var bad:Array[String]=[]
var rows:Array=[]
var seen:Dictionary={}
func ck(ok:bool,msg:String):
 if not ok:bad.append(msg)
func _initialize():call_deferred("go")
func go():
 var scene=load("res://studio.tscn").instantiate();root.add_child(scene);scene.set_process(false)
 var kit=load("res://data/kit.glb").instantiate()
 var styles=load("res://atelier_textiles.gd")
 for node in kit.find_children("*","MeshInstance3D",true,false):
  var id=String(node.name)
  if id in ["Iris","Luna"]:continue # independent fit/material system owns these
  var node_live=scene.parts[id]
  var m0=node.mesh
  for i in m0.get_surface_count():
   var label=m0.surface_get_material(i).resource_name
   var m=node_live.get_active_material(i)
   var expected=styles.style(id,label)
   ck(m is ShaderMaterial,id+":"+label)
   if m is ShaderMaterial:
    ck(m.get_shader_parameter("cloth_profile")==expected,id+":"+label+" physical material assignment")
    var tile=m.get_shader_parameter("swatch")
    var scale=m.get_shader_parameter("material_scale")
    ck(tile is Texture2D and tile.get_width()==256,id+":"+label+" calibrated mip texture")
    ck(scale is Vector2 and scale.x>.001 and scale.y>.001,id+":"+label+" physical UV density")
    seen[expected]=true
    rows.append([id,label,expected,scale])
 kit.free()
 for n in range(10):ck(seen.has(n),"coverage profile %d"%n)
 var book=scene.panel.lookbook
 for id in book.items:
  var item:Dictionary=book.items[id]
  ck(book.apply_item(scene.state,item),"equip "+id)
  scene.apply()
  var obj=scene.parts.get(id,null)
  if id=="Ivory":obj=scene.parts.sneakers
  if id=="chain":obj=scene.necklace
  if id=="cuff":obj=scene.bracelet
  ck(obj is Node3D and obj.is_visible_in_tree(),"visible "+id)
  if obj is MeshInstance3D:
   for j in obj.mesh.get_surface_count():
    var mat=obj.get_active_material(j)
    ck(mat!=null,id+" surface=%d"%j)
    if id in ["tennisdress","sportbra","sunvisor"]:
     for param in ["base_map","normal_map","mask_map"]:ck(mat.get_shader_parameter(param) is Texture2D,id+":"+param)
     var before_maps=[mat.get_shader_parameter("normal_map"),mat.get_shader_parameter("mask_map")]
     for dye in [0,1,7,10]:
      scene.state[item.slot+"_primary"]=dye;scene.state[item.slot+"_detail"]=10-dye;scene.apply()
      ck(before_maps==[mat.get_shader_parameter("normal_map"),mat.get_shader_parameter("mask_map")],id+" roughness/normal independent of dye")
    if id in ["Ivory","sneakers","shirt","shorts"]:
     for param in ["tex","norm","roughmap"]:ck(mat.get_shader_parameter(param) is Texture2D,id+":"+param)
  if id in ["chain","cuff"]:
   for wire in obj.find_children("*","MeshInstance3D",true,false):
    var metal=wire.material_override
    ck(metal is StandardMaterial3D and not metal.emission_enabled and metal.roughness>=.4,id+" non-emissive finish")
 for hose in [1,2]:
  scene.state.hosiery=hose
  scene.apply()
  for m in [scene.mats.body[0],scene.morphs.feet.material]:ck(m.get_shader_parameter("hosiery_mode")==hose,"hosiery coverage foot/body")
 print("Kit surface mappings (non-underwear) ",rows.size(),": ",rows)
 if bad.size():printerr("FAILED: ",bad);quit(1);return
 print("PASS: ",rows.size()," physical kit surface bindings, ",seen.size()," material profiles incl. stock; ",book.items.size()," catalogue items; 2 hosiery variants; 3 capsule maps+dye slots; 4 original baked wardrobe shader bindings; jewelry.")
 quit()
