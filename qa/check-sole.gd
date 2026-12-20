extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 app.set_process(false)
 var feet=app.morphs.feet
 var a=feet.bare.mesh.surface_get_arrays(0)
 var body=app.parts.body.mesh.surface_get_arrays(0)
 var seam=0
 var samples=[]
 for i in a[0].size():
  var p=a[0][i]
  if p.y>=feet.CUT:
   var j=body[0].find(p)
   assert(j>=0)
   for slot in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
    assert(body[slot].slice(j*4,j*4+4)==a[slot].slice(i*4,i*4+4))
   seam+=1
  if p.y<.00051:samples.append(i)
 assert(seam==69 and samples.size()>10)
 for size in [0,50,100]:
  for key in ["height","legLength","weight","legs","muscle"]:app.state[key]=size
  for shoe in [1,2,3,4,0]:
   app.state.foot=shoe
   app.apply()
   assert(feet.bare.visible==(shoe==0) and feet.covered.visible==(shoe!=0))
   if shoe!=0:continue
   for frame in 72:
    app.animate(.5)
    for side in [".L",".R"]:
     var id=app.rig.find_bone("Foot"+side)
     var transform=app.rig.global_transform*app.rig.get_bone_global_pose(id)*app.rig.get_bone_global_rest(id).affine_inverse()
     for i in samples:
      var p=a[0][i]
      if (p.x>0)==(side==".L"):
       var expected=app.pivot.position.y+p.y*app.pivot.scale.y
       assert(absf((transform*p).y-expected)<.00005)
 print("PASS ankle seam ",seam,", sole samples ",samples.size(),", 216 poses and 15 shoe selections with rest offset")
 quit()
