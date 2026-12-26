extends SceneTree
func _initialize():run.call_deferred()
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 var m=w.mats.body[0]
 var keys=["shirt","Noir","Cloud","Haze","Rider","PinkCozyHoodie","Luna","shorts"]
 var h=w.hair_motion
 var count=0
 for hair in [0,4,3,1,2,0]:
  for top in [2,3,1,4,0,5,2]:
   w.state.vest=top%5
   w.state.pinkcozy=top==5
   w.state.hair=hair
   w.state.rider=top==1
   w.apply()
   w.animate(.033)
   h.publish_guides86()
   var a=m.get_shader_parameter("outfit91a")
   var b=m.get_shader_parameter("outfit91b")
   if m.get_shader_parameter("wardrobe91")==null:quit(2);return
   for slot in 8:
    var node=w.parts.get(keys[slot])
    var visible=node!=null and node.visible
    if visible != bool(a[slot] if slot<4 else b[slot-4]):quit(3);return
   for receiver in h.receivers91:
    var anchors=receiver.get_shader_parameter("locks91")
    if anchors.size()!=6 or (anchors[0].w>0.)!=(hair in [0,3]):quit(4);return
    for p in anchors:
     if not p.is_finite():quit(5);return
   count+=1
 print("PASS wardrobe transitions=",count," native=",h.core85!=null)
 w.queue_free()
 await process_frame
 quit()
