extends SceneTree
# Exercises actual One skinned and morphed court assets, not just rig metadata.
var issues=[]
var stage
var sample_count=0
var peaks={}
var frames={}
var rest_cache={}
func _initialize():call_deferred("run")
func inspect_mesh(node,cache):
 var mesh=node.mesh
 var a=mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
 var count=mesh.get_blend_shape_count()
 var weights_key=[]
 for i in count:weights_key.append(node.get_blend_shape_value(i))
 var signature=str(node.name)+str(weights_key)
 if rest_cache.has(signature):v=rest_cache[signature]
 elif count>0:
  if DisplayServer.get_name()=="headless":
   # The dummy rasterizer does not retain uploaded blend targets; reconstruct the
   # same authored normalized offsets the game's add_targets() installed.
   if count!=stage.morphs.body_keys.size():issues.append("unexpected morph count");return
   for j in v.size():
    var offsets=stage.morphs.body_offsets(v[j],false)
    for k in count:v[j]+=offsets[k]*float(weights_key[k])
  else:
   var shapes=mesh.surface_get_blend_shape_arrays(0)
   if shapes.size()!=count:issues.append("renderer cannot read blend-shape target arrays");return
   for i in count:
    var w=weights_key[i]
    if absf(w)<.001:continue
    var dest=shapes[i][Mesh.ARRAY_VERTEX];var base=a[Mesh.ARRAY_VERTEX]
    if dest.size()!=v.size():issues.append("invalid morph array length");return
    for j in v.size():v[j]+=(dest[j]-base[j])*w
  rest_cache[signature]=v
 var xyz=PackedVector3Array();xyz.resize(v.size())
 var bones=a[Mesh.ARRAY_BONES];var weights=a[Mesh.ARRAY_WEIGHTS]
 for i in v.size():
  for k in 4:
   var at=i*4+k;var wt=weights[at]
   if wt>0:xyz[i]+=(cache[bones[at]]*v[i])*wt
 var ids=a[Mesh.ARRAY_INDEX];var worst=1.;var max_diff=0.;var anomalous=0
 for i in range(0,ids.size(),3):
  for k in 3:
   var m=ids[i+k];var n=ids[i+(k+1)%3];var src=v[m].distance_to(v[n])
   if src<.004:continue # inner lining / UV seams are 1.4 mm
   var dst=xyz[m].distance_to(xyz[n])
   if not is_finite(dst):issues.append("non-finite edge");return
   var diff=dst-src;var ratio=dst/src
   worst=maxf(worst,ratio);max_diff=maxf(max_diff,diff)
   if ratio>2.5 and diff>.014:anomalous+=1
 var key=node.name
 if not peaks.has(key):peaks[key]=[1.,0.,0]
 peaks[key][0]=maxf(peaks[key][0],worst);peaks[key][1]=maxf(peaks[key][1],max_diff);peaks[key][2]=maxi(peaks[key][2],anomalous)
 if anomalous>0:issues.append("%s anomalous edges %d"%[key,anomalous])
 sample_count+=1
func inspect(slot,phase):
 var skin=stage.parts.body.skin;var cache=[]
 for i in skin.get_bind_count():
  var bone=skin.get_bind_bone(i)
  if (bone<0 or not skin.get_bind_name(i).is_empty()):bone=stage.rig.find_bone(skin.get_bind_name(i))
  cache.append(stage.rig.get_bone_global_pose(bone)*skin.get_bind_pose(i))
 for key in [slot,"sunvisor"]:
  var node=stage.parts[key]
  if not node.visible:issues.append("hidden "+key)
  inspect_mesh(node,cache)
 frames[phase]=int(frames.get(phase,0))+1
func run():
 stage=load("res://studio.tscn").instantiate();root.add_child(stage);stage.set_process(false);stage.panel.campus()
 for body in [{"weight":38,"chest":50,"shoulder":44,"hip":45,"height":52},{"weight":100,"chest":100,"shoulder":100,"hip":100,"height":100},{"weight":0,"chest":0,"shoulder":0,"hip":0,"height":0}]:
  for outfit in ["tennisdress","sportbra"]:
   for k in body:stage.state[k]=body[k]
   stage.state.batch_top=outfit;stage.state.batch_extra="sunvisor";stage.state.denims=2;stage.state.foot=4;stage.apply()
   var before=stage.state.duplicate();stage.panel.enter_home();var h=stage.panel.apartment;h.set_process(false)
   var w=stage.living.walk
   for i in range(5):stage.animate(1./60.)
   inspect(outfit,"idle")
   for goal in [3,4,0]:
    h.go(goal)
    var got_corner=false;var got_walk=false
    for tick in 780:
     stage.animate(1./60.)
     if tick==3:inspect(outfit,"start")
     if not got_corner and absf(w.turn_gain)>.48:
      inspect(outfit,"turn");got_corner=true
     if not got_walk and w.route_gain>.73 and absf(w.turn_gain)<.15:
      inspect(outfit,"walk");got_walk=true
     if not w.active:
      inspect(outfit,"stop");break
    if w.active or w.node!=goal:issues.append("wrong endpoint %d"%goal)
   h.exit_room()
   if before!=stage.state:issues.append("outfit changed during route")
 print("COURT frames=",frames," checks=",sample_count," worst [ratio, edge extension (m), bad edges per pose] ",peaks)
 if sample_count!=144 or not frames.has("turn") or not frames.has("walk"):issues.append("Insufficient coverage: %d"%sample_count)
 if not issues.is_empty():printerr(issues.slice(0,15))
 quit(0 if issues.is_empty() else 1)
