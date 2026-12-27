extends SceneTree
# Read-only source; isolated user:// fixture, real wardrobe & stage. Export generated runtime poses
# to independent geometry QA without relying on display server or shader masks.
var output=""
var stage
var game
var room
var assets={}
var frames=[]
var mats=[]
var mesh_nodes=[]
func _initialize():
 run.call_deferred()

func wait_process(n:int):
 for i in n:await process_frame
func wait_phys(n:int):
 for i in n:await physics_frame
 await process_frame

func transform(t:Transform3D)->Array:
 return [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z,0,0,0,1]

func capture(label:String,k:int):
 var r:Skeleton3D=stage.rig
 var skin:Skin=stage.parts.body.skin
 var pose=[]
 var target=r.global_transform
 var rel=stage.parts.body.global_transform.affine_inverse()*target
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if String(skin.get_bind_name(i))!="":b=r.find_bone(skin.get_bind_name(i))
  assert(b>=0)
  pose.append(transform(rel*r.get_bone_global_pose(b)*skin.get_bind_pose(i)))
 var weights=[]
 for node in mesh_nodes:
  var ws=[]
  for i in node.mesh.get_blend_shape_count():ws.append(node.get_blend_shape_value(i))
  weights.append(ws)
 var p:Vector3=room.body.position
 frames.append({"label":label,"k":k,"pose":pose,"weights":weights,"pos":[p.x,p.y,p.z],"yaw":room.facing,"visible":[stage.ivory.pieces[0].visible,stage.ivory.pieces[1].visible]})

func write_mesh(node:MeshInstance3D,label:String):
 var file=FileAccess.open(output.path_join(label+".bin"),FileAccess.WRITE)
 assert(file!=null)
 var m:ArrayMesh=node.mesh
 file.store_32(m.get_surface_count())
 file.store_32(m.get_blend_shape_count())
 for s in m.get_surface_count():
  var a=m.surface_get_arrays(s)
  for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
   var b=a[slot].to_byte_array()
   file.store_32(b.size());file.store_buffer(b)
  for j in m.get_blend_shape_count():
   var ss=m.surface_get_blend_shape_arrays(s)[j]
   var b=ss[Mesh.ARRAY_VERTEX].to_byte_array()
   file.store_32(b.size());file.store_buffer(b)
 file.close()
 var names=[]
 for i in m.get_blend_shape_count():names.append(String(m.get_blend_shape_name(i)))
 print("MESH ",label," surfaces ",m.get_surface_count()," shapes ",names)
 return names

func sample(label:String,secs:float,heading:Vector2):
 room.hud.stick=heading
 var n:int=int(secs*60)
 for i in n:
  await physics_frame
  await process_frame
  if i%6==0:capture(label,i)
 room.hud.stick=Vector2.ZERO

func action_pose(label:String,seconds:float,pos:Vector3):
 room.body.position=pos;room.body.velocity=Vector3.ZERO;room.drive=Vector3.ZERO;room.hud.stick=Vector2.ZERO
 await wait_phys(10)
 room.career_actions.pose(label)
 for i in int(seconds*60):
  await physics_frame
  await process_frame
  if i%12==0:capture(label,i)
 room.career_actions.pose("")
 await wait_phys(15)

func run():
 output=OS.get_environment("IVORY_MOTION_DIR")
 print("ACTUAL_RUNTIME_MOTION Godot ",Engine.get_version_info().string," display ",DisplayServer.get_name())
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 var end=Time.get_ticks_msec()+90000
 while Time.get_ticks_msec()<end:
  await process_frame
  if current_scene!=null and current_scene.scene_file_path=="res://studio.tscn":
   stage=current_scene;await wait_process(8);break
 if not is_instance_valid(stage):printerr("NO STAGE");quit(2);return
 game=stage.career_game
 game.audio_session.title._button.pressed.emit()
 await wait_process(10)
 stage.state.name="Ivory motion QA"
 game.confirm_creation()
 await wait_process(8)
 game.start_dialog.find_child("SandboxMode",true,false).pressed.emit()
 game.start_dialog.confirmed.emit()
 await wait_phys(20)
 room=game.roam
 game.life.autosave=false
 if not stage.ivory.ready:printerr("Ivory not ready");quit(3);return
 game.life.s.cash=5000
 var pay=game.buy_clothes("ivory")
 assert(pay.ok)
 var app=game.view()
 app["outfit"]="ivory"
 game.preview_appearance(app)
 assert(game.save_wear())
 game.apply_saved_wear()
 await wait_phys(15)
 assert(stage.ivory.pieces.all(func(x):return x.visible))
 mesh_nodes=[stage.parts.body,stage.ivory.pieces[0],stage.ivory.pieces[1]]
 var shape_names=[]
 for i in mesh_nodes.size():shape_names.append(write_mesh(mesh_nodes[i],str(i)))
 await sample("idle",.75,Vector2.ZERO)
 await sample("walk_forward",1.3,Vector2(0.,-.8))
 await sample("turn_right_walk",1.3,Vector2(.8,0.))
 await sample("reverse_walk",1.3,Vector2(0.,.8))
 await sample("turn_left_walk",1.3,Vector2(-.8,0.))
 await sample("stop",.75,Vector2.ZERO)
 await action_pose("desk",2.5,Vector3(.17,0,-.96))
 await action_pose("fridge",1.2,Vector3(2.93,0,-.97))
 await action_pose("rest",1.2,Vector3(-2.51,0,-.23))
 await action_pose("bed_enter",3.9,Vector3(-2.51,0,-.23))
 room.career_actions.pose("bed")
 await wait_phys(10);capture("bed",1)
 room.career_actions.pose("bed_exit")
 for n in 225:
  await physics_frame
  await process_frame
  if n%12==0:capture("bed_exit",n)
 room.career_actions.pose("")
 var f=FileAccess.open(output.path_join("runtime_poses.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"frames":frames,"names":shape_names}))
 print("MOTION_EXPORT ",frames.size()," poses")
 quit()
