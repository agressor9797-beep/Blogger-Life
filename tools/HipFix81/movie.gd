extends SceneTree
# Diagnostic camera follows the original actor in its real apartment physics simulation.
# Outfit selection uses the real store and lookbook. No body part, mesh or material is replaced.
var st;var r;var cam:Camera3D;var out:String
func _initialize():
 RenderingServer.render_loop_enabled=false
 seed(20080);go.call_deferred()
func go():
 out=OS.get_environment("HIP_OUT")
 var sid=OS.get_environment("HIP_SKU")
 if out=="" or sid=="":quit(2);return
 var p=load("res://studio.tscn");st=p.instantiate();root.add_child(st)
 var g=st.career_game
 if not g.is_created():g.confirm_creation();g._select_start_mode("sandbox");g._finish_creation()
 if not is_instance_valid(st.roam):g.open_world()
 await physics_frame
 r=st.roam;r.set_physics_process(false)
 if not g.items.has(sid):printerr("Missing offer ",sid);quit(2);return
 if sid not in g.life.s.wardrobe.get("owned",[]): 
  var ret=g.buy_clothes(sid)
  if not ret.ok:printerr("Buy error ",ret);quit(2);return
 if not st.panel.lookbook.apply_item(st.state,g.items[sid]):printerr("Cannot wear ",sid);quit(2);return
 var profile=OS.get_environment("HIP_PROFILE")
 if profile in ["min","max"]:
  for k in st.morphs.body_keys:
   if k!="chestCompact":st.state[k]=0 if profile=="min" else 100
 g.life.real_seconds_per_game_hour=999999.
 st.apply();st.set_process(false);st.graphics.set_process(false)
 r.body.position=Vector3(-.72,0,2.22)
 for layer in st.find_children("*","CanvasLayer",true,false):layer.hide()
 for layer in root.find_children("*","CanvasLayer",true,false):layer.hide()
 var old=root.get_camera_3d()
 cam=Camera3D.new();root.add_child(cam);cam.environment=old.environment;cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.09;cam.near=.025;cam.far=40.;cam.current=true
 root.scaling_3d_scale=1.;root.msaa_3d=Viewport.MSAA_DISABLED
 st.expression.rng.seed=7302
 var n=0;var manifest=[]
 var stride=maxi(1,int(OS.get_environment("HIP_STRIDE")));var imgs=0
 var early=OS.get_environment("HIP_EARLY")=="1"
 for tick in 141:
  await physics_frame
  var direction:=Vector3.ZERO
  if tick>=15 and tick<128:direction=Vector3.RIGHT
  var cmd:Vector3=direction.rotated(Vector3.UP,-r.movement_yaw())*.82
  r.hud.stick=Vector2(cmd.x,cmd.z);r._physics_process(1./60.)
  if tick<33 or (tick-33)%stride:continue
  if early and n>0:break
  st.rig.force_update_all_bone_transforms();st.pivot.visible=true
  var basis_pose=st.parts.body.global_transform
  var t=Vector3(0,.852,0)
  for angle in [0,45,180]:
   var a=deg_to_rad(float(angle));var eye=t+Vector3(sin(a)*.67,.008,cos(a)*.67)
   cam.look_at_from_position(basis_pose*eye,basis_pose*t,Vector3.UP);cam.make_current();cam.force_update_transform()
   RenderingServer.force_draw(false,1./60.)
   var img:Image=root.get_texture().get_image()
   if img.is_empty():printerr("Missing framebuffer ",tick);quit(3);return
   if img.save_png(out.path_join("%03d-%03d.png"%[angle,n]))!=OK:quit(3);return
   imgs+=1
  var bones=[]
  for i in st.rig.get_bone_count():
   var b=st.rig.get_bone_global_pose(i);bones.append([b.origin.x,b.origin.y,b.origin.z])
  manifest.append({"tick":tick,"walk":r.walk.state_key,"xyz":[r.body.position.x,r.body.position.y,r.body.position.z],"bones_xyz":bones})
  n+=1
  if n==1 or n%12==0:print("HIP_FILM ",sid," tick ",tick," count ",imgs)
 var f=FileAccess.open(out.path_join("frames.json"),FileAccess.WRITE);f.store_string(JSON.stringify(manifest));f.close()
 print("HIP_MOVIE_DONE ",sid," ",imgs);st.free();quit()
