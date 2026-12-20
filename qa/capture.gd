extends SceneTree
var one
var cam
var out=OS.get_environment("DEST")
func _initialize():call_deferred("run")
func bone(k):
 return one.rig.to_global(one.rig.get_bone_global_pose(one.rig.find_bone(k)).origin)
func snap(key,c,d,sz):
 cam.size=sz
 cam.global_position=c+d.normalized()*2.
 cam.look_at(c)
 for i in 2:await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg(out+"/"+key+".jpg",.96)
func run():
 one=load("res://studio.tscn").instantiate()
 root.add_child(one)
 one.set_process(false)
 one.panel.root.hide()
 one.state.batch_top="sportbra"
 one.state.denims=2
 one.state.foot=0
 one.angle=0.;one.spin=0.
 cam=one.camera
 for n in ["min","max","mid"]:
  for k in ["chest","height","arms","shoulder","muscle","weight","hip","legs","legLength","torso","waist"]:
   one.state[k]={"min":0,"max":100,"mid":50}[n]
  one.apply()
  for i in 40:one.animate(1./60.)
  await snap(n,Vector3(0,.88,0),Vector3(0,.04,1),2.3)
 var c=Vector3(0,.88,0)
 for v in [["side",Vector3.RIGHT],["back",Vector3.BACK*-1],["angle",Vector3(.7,.04,.7)]]:
  await snap(v[0],c,v[1],2.3)
 await snap("hand",bone("Middle1.L"),Vector3(1,.15,.65),.23)
 await snap("nails",bone("Middle2.L"),Vector3(1,-.12,.4),.105)
 await snap("feet",bone("Foot.L")+Vector3(0,-.025,.055),Vector3(.55,.65,1),.29)
 if OS.get_environment("MOVIE")=="1":
  one.panel.root.show();one.panel.enter_home()
  var h=one.panel.apartment
  h.set_process(false);h.hud.hide();h.go(2);h.cam.make_current()
  for i in 100:
   one.animate(1./60.);one.animate(1./60.)
   var pos=one.pivot.global_position+Vector3.UP*.94
   h.cam.size=2.15;h.cam.global_position=pos+Vector3(.9,.18,.7)*2.;h.cam.look_at(pos)
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(out+"/m%03d.jpg"%i,.91)
 quit()
