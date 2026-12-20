extends SceneTree
# Run with Godot 4.5.1 in an isolated test profile: no player save is needed.
func _initialize():call_deferred("run")

func run():
 if OS.get_environment("ATELIER_TEST")!="1" or FileAccess.file_exists("user://one-look.json"):
  quit(2)
  return
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 app.set_process(false)
 app.panel.campus()
 app.panel.choose("foot",0)
 app.panel.enter_home()
 var home=app.panel.apartment
 home.set_process(false)
 var walk=app.living.walk
 var rig=app.rig
 home.go(3)
 var heel_samples=0
 var repeat_contact=0.
 var max_drift=0.
 var min_height=99.
 var last={}
 for frame in 960:
  app.animate(1./120.)
  if not walk.active:break
  if walk.duration<=0. or walk.contact_blend<.995:continue
  if not walk.heel_contact:continue
  var swing=posmod(walk.step+walk.support,2)
  var right=swing==1
  var id=rig.find_bone("Foot"+(".R" if right else ".L"))
  var foot=rig.get_bone_global_pose(id)
  var back=Vector3(0.,-.1145,-.07176)
  var local_center=rig.get_bone_global_rest(id).origin
  var matrix=rig.global_transform*foot*rig.get_bone_global_rest(id).affine_inverse()
  var p=matrix*(local_center+back)
  min_height=minf(min_height,p.y-walk.base_y-walk.floor_at(Vector2(p.x,p.z)))
  var key=str(walk.step)
  if last.has(key):
   repeat_contact+=1.
   max_drift=maxf(max_drift,p.distance_to(last[key]))
  last[key]=p
  if walk.pitch[swing]<-.012: heel_samples+=1
 assert(not walk.active and walk.node==3)
 # A conservative contact window spans about 4-5 frames per eligible step.
 assert(heel_samples>=3 and repeat_contact>=6,str([heel_samples,repeat_contact]))
 assert(max_drift<.0018 and min_height>-.0025,str([max_drift,min_height]))
 print("PASS footfall: heel=",heel_samples," double-contact frames=",repeat_contact," fixed rocker drift m=",max_drift," clearance m=",min_height)
 quit()
