extends SceneTree
# Run with Godot 4.5.1 and original #73 hair_motion.gd absolute path after --.
func _initialize():run.call_deferred()

func sample(hair,rig,st,n,poses:=false):
 hair.configure({"hair":st,"length":65,"face":45,"volume":40,"density":48,"weight":38,"chest":50,"shoulder":44,"arms":50,"waist":38,"vest":0})
 hair.ready=false
 var t0=Time.get_ticks_usec()
 var trajectory=PackedVector3Array()
 for i in n:
  var t=float(i)/60.
  rig.position=Vector3(sin(t*.9)*.69,0,cos(t*.8)*.19)
  hair.update(rig,.95*sin(t*.9),1./60.)
  if poses and i%2==0:trajectory.append_array(hair.shifts)
 return trajectory if poses else float(Time.get_ticks_usec()-t0)/n

func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1 or not FileAccess.file_exists(args[0]):
  print("Missing baseline: pass -- /absolute/baseline/project/hair_motion.gd");quit(2);return
 var base=GDScript.new()
 base.source_code=FileAccess.get_file_as_string(args[0])
 if base.reload()!=OK:quit(3);return
 var a=base.new();var b=load("res://hair_motion.gd").new()
 var rig=Skeleton3D.new()
 root.add_child(rig)
 rig.add_bone("Head");rig.add_bone("Chest")
 var m1=ShaderMaterial.new();var m2=ShaderMaterial.new()
 var shader=load("res://studio_hair.gdshader")
 if not shader is Shader:quit(4);return
 m1.shader=shader;m2.shader=shader
 a.install(rig,m1);b.install(rig,m2)
 var errors=0
 var maxdiff=0.
 var guides=0
 for st in 5:
  var aa=sample(a,rig,st,600,true);var bb=sample(b,rig,st,600,true)
  if aa.size()!=19800 or aa.size()!=bb.size():errors+=1;break
  guides+=aa.size()
  for i in aa.size():
   var diff=aa[i].distance_to(bb[i])
   if not is_finite(diff) or diff>.000001:errors+=1
   maxdiff=maxf(maxdiff,diff)
 var one=m1.get_shader_parameter("guide")
 var two=m2.get_shader_parameter("guide")
 if not one is PackedVector3Array or not two is PackedVector3Array or one.size()!=66 or one!=two:errors+=1
 var A=[];var B=[]
 for k in 6:
  if k%2==0:
   A.append(sample(a,rig,k%5,1200));B.append(sample(b,rig,k%5,1200))
  else:
   B.append(sample(b,rig,k%5,1200));A.append(sample(a,rig,k%5,1200))
 print("HAIR BENCH original_us/update ",A," optimized ",B," positions ",guides," maxdiff_m ",maxdiff," actual_shader_guides ",two.size() if two is PackedVector3Array else -1," errors ",errors)
 rig.free()
 quit(1 if errors>0 else 0)
