extends SceneTree
# Collect actual skin palette produced by the game's animation and steering code.
var stage
var game
var out=OS.get_environment("IVORY96_QA_MESH")
var result=[]
func _initialize():run.call_deferred()
func frames(n:int):
 for i in n:await process_frame
func steps(n:int):
 for i in n:await physics_frame
func block(f,arr):
 var bytes=arr.to_byte_array()
 f.store_32(bytes.size());f.store_buffer(bytes)
func dyn(m,item:String):
 # Unlike dummy rendering API shape retrieval, native serialized ArrayMesh buffers retain real positions.
 var packed:Dictionary=m.mesh.get("_surfaces")[0]
 var stride:int=packed.vertex_data.size()
 var p=m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var f=FileAccess.open(out.path_join("dyn-"+item+".bin"),FileAccess.WRITE)
 for target in ["chestLift","seatLift"]:
  var k:int=m.find_blend_shape_by_name(target)
  var arr:PackedVector3Array=packed.blend_shapes.slice(k*stride,k*stride+p.size()*12).to_vector3_array()
  for i in p.size():arr[i]-=p[i]
  block(f,arr)
 f.close()
func mat(t:Transform3D)->Array:
 return [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z,0.,0.,0.,1.]
func collect(label:String):
 var skin:Skin=stage.parts.body.skin
 var rig:Skeleton3D=stage.rig
 var palette=[]
 var rel=stage.parts.body.global_transform.affine_inverse()*rig.global_transform
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if skin.get_bind_name(i)!=&"":b=rig.find_bone(skin.get_bind_name(i))
  palette.append(mat(rel*rig.get_bone_global_pose(b)*skin.get_bind_pose(i)))
 var lifts={}
 for k in ["chestLift","seatLift"]:
  lifts[k]=stage.parts.body.get_blend_shape_value(stage.parts.body.find_blend_shape_by_name(k))
 result.append({"label":label,"palette":palette,"lifts":lifts,"pos":[game.roam.body.position.x,game.roam.body.position.y,game.roam.body.position.z],"visible":[stage.ivory.pieces[0].visible,stage.ivory.pieces[1].visible]})
func segment(label:String,stick:Vector2,n:int):
 game.roam.hud.stick=stick
 for i in n:
  await physics_frame
  if i%2==0:collect(label+"-"+str(i))
func action(label:String,n:int,pos:Vector3):
 game.roam.body.position=pos;game.roam.body.velocity=Vector3.ZERO;game.roam.drive=Vector3.ZERO;game.roam.hud.stick=Vector2.ZERO
 await steps(10)
 game.roam.career_actions.pose(label)
 for i in n:
  await physics_frame;await process_frame
  if i%10==0:collect(label+"-"+str(i))
 game.roam.career_actions.pose("")
 await steps(15)
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 var end=Time.get_ticks_msec()+90000
 while Time.get_ticks_msec()<end:
  await process_frame
  if is_instance_valid(current_scene) and current_scene.scene_file_path=="res://studio.tscn":
   stage=current_scene;await frames(6);break
 if not is_instance_valid(stage):quit(2);return
 game=stage.career_game
 game.audio_session.title._button.pressed.emit();await frames(8)
 if not game.is_created():
  game.confirm_creation();await frames(5)
  game.start_dialog.find_child("SandboxMode",true,false).pressed.emit();game.start_dialog.confirmed.emit()
 await steps(20)
 if not is_instance_valid(game.roam):quit(3);return
 if not game.owns_clothes("ivory"):
  if not game.buy_clothes("ivory").ok:quit(4);return
 game.apply_saved_wear()
 var p=game.view();p.outfit="ivory";game.preview_appearance(p);game.save_wear()
 game.life.autosave=false
 dyn(stage.parts.body,"Body");dyn(stage.ivory.pieces[0],"Top");dyn(stage.ivory.pieces[1],"Short")
 await segment("idle",Vector2.ZERO,14)
 await segment("forward",Vector2(0,-.8),32)
 await segment("left-turn",Vector2(-.8,0),30)
 await segment("reverse-turn",Vector2(.6,.65),30)
 await segment("stop",Vector2.ZERO,22)
 await action("closet",130,Vector3(-3.48,0,1.04))
 await action("closet_exit",100,Vector3(-3.48,0,1.04))
 await action("desk",165,Vector3(.17,0,-.96))
 await action("fridge",125,Vector3(2.93,0,-.97))
 await action("rest",125,Vector3(-2.51,0,-.23))
 await action("bed_enter",234,Vector3(-2.51,0,-.23))
 game.roam.career_actions.pose("bed");await steps(15);collect("bed-steady")
 game.roam.career_actions.pose("bed_exit")
 for n in 225:
  await physics_frame;await process_frame
  if n%12==0:collect("bed_exit-"+str(n))
 game.roam.career_actions.pose("")
 game.life.s.towel_mode=true;game.apply_towel_mode();await steps(6);collect("after-shower-towel")
 game.life.s.towel_mode=false;game.apply_towel_mode()

 var f=FileAccess.open(out.path_join("actual-motion-actions.json"),FileAccess.WRITE);f.store_string(JSON.stringify(result));f.close()
 print("RUNTIME_MOTION sample frames ",result.size()," visible ",stage.ivory.pieces[0].visible," movement ",result[0].pos," -> ",result.back().pos)
 quit()
