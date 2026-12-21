extends SceneTree
# Teleport ONLY the QA capsule between known contact points to evaluate fixture alignment independently from routing.
var passed:=0
var failed:=0
func ck(value:bool,message:String):
 if value:passed+=1;print("PASS: ",message)
 else:failed+=1;push_error(message)
func _initialize():run.call_deferred()
func run():
 var stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 var game=stage.career_game
 if not game.is_created():
  game.confirm_creation();game._finish_creation()
 for frame in 5:await physics_frame
 var r=stage.roam
 if not is_instance_valid(r):ck(false,"apartment did not open");quit(2);return
 var a=r.career_actions;var rig:Skeleton3D=stage.rig
 # Avoid writing to player save: harness runs under private XDG_DATA_HOME.
 game.life.real_seconds_per_game_hour=999999.
 var positions={}
 for name_s in ["desk","fridge","bed","closet"]:
  var anchor:Vector3=a.SITES[name_s][0]
  r.body.position=anchor;r.body.velocity=Vector3.ZERO
  await physics_frame;await physics_frame
  ck(game.nearby==name_s,"accessible front of "+name_s+" triggers only this context (got "+str(game.nearby)+")")
  if name_s=="closet":continue
  var below=r.body.position
  r.career_pose(name_s)
  for f in 85:await physics_frame
  var hip:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hips")).origin)
  var knee:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Shin.L")).origin)
  var ankle:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Foot.L")).origin)
  var head:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
  var left:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hand.L")).origin)
  var right:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hand.R")).origin)
  print(name_s,": pelvis ",hip," knee ",knee," ankle ",ankle," head ",head," LH ",left," RH ",right)
  if name_s=="desk":
   ck(hip.y>.50 and hip.y<.69 and abs(hip.x+.267)<.11,"hips at measured real cushion")
   ck(knee.z<hip.z-.20 and ankle.y>.045 and ankle.y<.14,"seated knee points under desk and feet rest near ground")
   ck(left.y>.75 and left.y<.93 and left.z< -1.32 and right.z< -1.32,"hands land in keyboard/mouse working zone")
  if name_s=="bed":
   ck(head.z<hip.z-.50 and hip.z<ankle.z-.5 and minf(head.y,hip.y)>.6,"recumbent length follows pillow and mattress")
  if name_s=="fridge":
   ck(is_instance_valid(a.bowl) and a.bowl.visible and a.spoon.visible,"meal and spoon are visible in motion")
   var closest:=99.;var lowest:=99.;var high:=-99.
   for j in 160:
    await physics_frame
    var hand:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hand.R")).origin)
    lowest=minf(lowest,hand.y);high=maxf(high,hand.y);closest=minf(closest,hand.distance_to(head))
   ck(high-lowest>.18 and closest<.26,"meal has distinct dish and face hand positions")
  ck(r.body.position.distance_to(below)<.02,"action never teleports physical body "+name_s)
  positions[name_s]=[str(hip),str(knee),str(ankle),str(head)]
  r.career_pose("")
  for f in 68:await physics_frame
  ck(not a.posing() and abs(stage.pivot.position.x-r.body.position.x)<.001 and abs(stage.pivot.rotation.x)<.001,"action safely restores walk "+name_s)
 r.body.position=Vector3(-1.03,0,-.65)
 await physics_frame;await physics_frame
 ck(game.nearby!="bed","bed cannot be used through partition")
 for pair in [[480,0],[720,-1],[1120,1],[0,2]]:
  r.career_set_clock(pair[0])
  for f in 170:await physics_frame
  var phase:Vector3=r._clock_now
  print("TIME ",pair[0]," weights ",phase)
  ck((phase.length()<.015 if pair[1]==-1 else phase[pair[1]]>.9),"distinct expected light at "+str(pair[0]))
  ck(r.room._kitchen_instance55.mesh==r.room._kitchen_sunset55 and r.room._rug_instance55.mesh==r.room._rug_jacquard55,"refined kitchen and rug retained")
  ck(r.room._new_sky54._cycle56 and not r.room._exterior.visible,"single skyline across the day, no silhouette swap")
 game.life.begin_sleep(4)
 r.body.position=r.room.spawn_point
 a.restore(r)
 ck(r.body.position.distance_to(a.SITES["bed"][0])<.01,"pending sleep resumes by the bed, not across the room")
 print("ROOM56 ",passed," passed, ",failed," failed.")
 quit(0 if failed==0 else 1)
