extends SceneTree
# Dump real installed ArrayMesh arrays and runtime slider weights; no edits to game.
var stage
var out=OS.get_environment("IVORY96_QA_MESH")
func _initialize():run.call_deferred()
func block(f,arr):
 var bytes=arr.to_byte_array()
 f.store_32(bytes.size());f.store_buffer(bytes)
func dump(m,item:String,tag:String):
 var a=m.mesh.surface_get_arrays(0)
 var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
 var packed:Dictionary=m.mesh.get("_surfaces")[0]
 var stride:int=packed.vertex_data.size()
 var names=m.mesh.get_blend_shape_count()
 assert(packed.blend_shapes.size()==stride*names)
 var first:Vector3=packed.blend_shapes.slice(0,p.size()*12).to_vector3_array()[0]
 var weights={}
 for k in m.mesh.get_blend_shape_count():
  var w=m.get_blend_shape_value(k)
  var name=m.mesh.get_blend_shape_name(k)
  if String(name).begins_with("IvoryPose") or String(name).begins_with("ivoryShortPose_") or String(name).begins_with("ivoryTopPose_"):w=0.0
  weights[name]=w
  if w==0:continue
  var target:PackedVector3Array=packed.blend_shapes.slice(k*stride,k*stride+p.size()*12).to_vector3_array()
  for i in p.size():p[i]+=w*(target[i]-a[Mesh.ARRAY_VERTEX][i])
 var f=FileAccess.open(out.path_join(tag+"-"+item+".bin"),FileAccess.WRITE)
 block(f,p);block(f,a[Mesh.ARRAY_INDEX]);block(f,a[Mesh.ARRAY_BONES]);block(f,a[Mesh.ARRAY_WEIGHTS])
 f.close()
 print(tag," ",item," verts ",p.size()," weights ",weights," baseVsFirstShape ",a[0][0]," ",first)
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 var end=Time.get_ticks_msec()+90000
 while Time.get_ticks_msec()<end:
  await process_frame
  if is_instance_valid(current_scene) and current_scene.scene_file_path=="res://studio.tscn":
   stage=current_scene;break
 if not is_instance_valid(stage):quit(2);return
 var original=stage.state.duplicate(true)
 stage.state.outfit="ivory";stage.apply()
 for tag in ["def","neutral","slim","strong","full"]:
  stage.state=original.duplicate(true)
  stage.state.outfit="ivory"
  match tag:
   "neutral":
    for k in stage.morphs.defaults:
     if stage.state.has(k):stage.state[k]=stage.morphs.defaults[k]
   "slim":
    stage.state.weight=16;stage.state.hip=20;stage.state.waist=15
   "strong":
    stage.state.muscle=75;stage.state.shoulder=75;stage.state.arms=75;stage.state.legs=75
   "full":
    stage.state.weight=85;stage.state.hip=85;stage.state.waist=75
  stage.apply()
  for i in range(stage.ivory.pieces.size()):
   dump(stage.ivory.pieces[i],"Top" if i==0 else "Short",tag)
  dump(stage.parts.body,"Body",tag)
 stage.state=original
 stage.apply();current_scene.queue_free();stage=null;await process_frame;await process_frame;quit()
