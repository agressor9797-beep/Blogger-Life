extends SceneTree
func _initialize():call_deferred("test")
func test():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 var ui=scene.panel
 for key in ["Ivory","Noir","Jade","Rider","Riviera","Haze","Muse","Stride"]:
  assert(ui.wardrobe_icon(key)!=null)
 for key in ["Cloud","Haze","Muse","Stride","Rider","Jade","Noir","Iris","Luna","Jeans","Court","Riviera"]:
  var mesh=scene.parts[key].mesh
  for surface in mesh.get_surface_count():
   var mat=mesh.surface_get_material(surface)
   for param in ["base_map","pbr_normal","arm_map","fiber"]:
    assert(mat.get_shader_parameter(param) is Texture2D)
   assert(mat.get_shader_parameter("arm_map").get_width()==512)
 for top in [3,4]:
  scene.state.merge({"vest":top,"rider":true,"foot":8,"denims":-1},true)
  scene.apply()
  assert(not scene.parts.Rider.visible and not scene.state.rider)
  assert(scene.parts.Iris.visible and scene.state.foot==0)
 for i in 32:
  for j in 5:
   var key=["vest","denims","foot","rider","belt"][j]
   scene.state[key]=type_convert((i>>j)&1,typeof(scene.state[key]))
  scene.apply()
  for j in 5:
   var obj=scene.parts[["Noir","Riviera","sneakers","Rider","Jade"][j]]
   assert(obj.visible==bool(i&(1<<j)))
   for idx in obj.skin.get_bind_count():
    if obj.skin.get_bind_name(idx)!=&"":assert(scene.rig.find_bone(obj.skin.get_bind_name(idx))>=0)
 for k in ["weight","waist","hip","arms","legs","shoulder","muscle","chest"]:scene.state[k]=100
 scene.apply()
 for k in ["Rider","Jade","Riviera","Noir"]:
  assert(scene.parts[k].get_blend_shape_value(0)>.99)
 for c in 4:ui.navigate(c,true)
 var a=scene.angle
 ui.camera_action(0)
 assert(a!=scene.angle)
 ui.camera_action(3)
 assert(scene.target<1.91)
 scene.shot="test"
 ui.underwear()
 assert(!scene.parts.Cloud.visible and !scene.parts.Jeans.visible and !scene.parts.Court.visible)
 ui.street()
 for k in ["Jeans","Court","Cloud"]:
  assert(scene.parts[k].visible and scene.parts[k].get_blend_shape_value(0)>.99)
 ui.choose("rider",true)
 assert(!scene.parts.Cloud.visible and scene.parts.Rider.visible)
 ui.choose("vest",3)
 assert(scene.parts.Cloud.visible and !scene.parts.Rider.visible)
 for vest in 5:
  for bottom in 6:
   for shoe in 5:
    scene.state.merge({"vest":vest,"denims":bottom,"foot":shoe},true)
    scene.apply()
    assert(scene.parts.Jeans.visible==(bottom==3))
    assert(scene.parts.Cloud.visible==(vest==3))
    assert(scene.parts.Court.visible==(shoe==3))
    assert(scene.parts.Stride.visible==(shoe==4))
    assert(scene.parts.Haze.visible==(vest==4))
    assert(scene.parts.Muse.visible==(bottom==4))
    assert(scene.parts.Contour.visible==(bottom==5))
 print("PASS 150 wardrobe variants")
 for top in [false,true]:
  for bottom in [false,true]:
   for vest in [0,4]:
    for cut in [0,4,5]:
     scene.state.merge({"satin_top":top,"satin_bottom":bottom,"vest":vest,"denims":cut},true)
     scene.apply()
     assert(scene.parts.Satin.visible==((top and vest==0) or (bottom and cut==0)))
     assert(scene.parts.Luna.visible==(vest==0 and not top))
     assert(scene.parts.Iris.visible==(cut==4 or (cut==0 and not bottom)))
     assert(scene.mats.body[0].get_shader_parameter("satin_bottom")==(bottom and cut==0))
 scene.state.merge({"satin_top":false,"satin_bottom":false},true)
 print("PASS 24 underwear combinations")
 for mode in [0,1,2,3]:
  if mode==0:ui.underwear()
  elif mode==1:ui.street()
  elif mode==2:ui.campus()
  else:
   ui.choose("vest",1)
   ui.choose("denims",1)
   ui.choose("foot",1)
   ui.choose("rider",true)
  for k in [["Iris","Luna"],["Jeans","Court","Cloud"],["Haze","Muse","Stride"],["Noir","Riviera","Rider"]][mode]:
   var obj=scene.parts[k]
   assert(obj.visible)
   assert(obj.get_node(obj.skeleton)==scene.rig)
   for idx in obj.skin.get_bind_count():
    assert(scene.rig.find_bone(obj.skin.get_bind_name(idx))>=0)
  for size in [0,50,100]:
   for k in ["weight","muscle","shoulder","waist","hip","arms","legs","chest","legLength","torso"]:scene.state[k]=size
   scene.apply()
   for frame in 96:
    scene.angle+=.018
    scene.animate(.04166)
    for i in scene.rig.get_bone_count():assert(scene.rig.get_bone_global_pose(i).is_finite())
 print("PASS 1152 animation steps")
 print("PASS 32 outfits, bones, morphs, tabs, zoom and rotation")
 quit()
