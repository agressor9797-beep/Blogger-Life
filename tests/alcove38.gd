extends SceneTree
# Smoke/regression test: click proxies, restoration & meshes behind mobile cutaways.
func _initialize():call_deferred("verify")
func require(v:bool,reason:String):
 if not v:
  push_error(reason)
  quit(1)
  return false
 return true
func verify():
 var s=load("res://studio.tscn").instantiate()
 root.add_child(s)
 var st=s.state.duplicate(true)
 var originals=[s.key_light.shadow_opacity,s.key_light.shadow_bias,s.key_light.shadow_normal_bias,s.key_light.directional_shadow_max_distance]
 s.panel.enter_home()
 var a=s.panel.apartment
 for name in ["Bed","Desk","Window"]:
  var p=a.room.get_node(name)
  if not require(p.layers==0 and p.visible and p.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Duplicated or missing original interaction proxy: "+name):return
 for name in ["AlcoveBed","WriterDesk","FittedJoinery","WindowDressing"]:
  var n=a.room.find_child(name,true,false)
  if not require(n!=null and n is MeshInstance3D and n.mesh.get_surface_count()==1,"Missing/neither single-batch: "+name):return
 var trim=a.room.get_node("Storage/ArmoireTrim")
 a.focus_zone(1,true)
 if not require(not trim.is_visible_in_tree(),"Door trim leaked through the cutaway"):return
 a.focus_zone(0,true)
 if not require(trim.is_visible_in_tree(),"Door trim missing in overview"):return
 for lst in [[Vector3(-2.52,.66,-.86),1],[Vector3(-.21,.94,-1.74),2]]:
  if not require(a.zone_at(a.cam.unproject_position(lst[0]))==lst[1],"Original zone tap broken"):return
 a.toggle_time();a.focus_zone(2,true);a.exit_room()
 if not require(st==s.state,"Entering the room mutated One's saved outfit"):return
 if not require([s.key_light.shadow_opacity,s.key_light.shadow_bias,s.key_light.shadow_normal_bias,s.key_light.directional_shadow_max_distance]==originals,"Room lights leaked into creator"):return
 print("PASS #38: 5 single-batch craft meshes; 3 proxies/no duplicate shadows; cutaway inheritance, primary taps, wardrobe & lighting restored.")
 quit()
