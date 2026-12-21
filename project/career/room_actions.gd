extends RefCounted
## Fixture-relative, non-locomotion actions; the capsule always stays in its accessible aisle.
## All additive poses are rebuilt from the authentic skeleton/height every physics sample.
const SITES = {
 "desk":[Vector3(.17,0,-.96),Vector3(-.25,1.08,-1.37),.92],
 "bed":[Vector3(-2.51,0,-.23),Vector3(-2.70,1.05,-.27),1.01],
 "fridge":[Vector3(2.93,0,-.97),Vector3(2.93,1.03,-1.30),.96],
 "closet":[Vector3(-3.48,0,1.04),Vector3(-3.80,1.08,1.15),.94],
 # Stand on the free tile in front of the existing fixtures. Line-of-sight
 # ends on the aisle side, not inside the toilet tank or shower screen.
 "toilet":[Vector3(3.013,0,2.88),Vector3(3.013,1.08,3.18),.73],
 "shower":[Vector3(3.46,0,1.81),Vector3(3.91,1.15,1.81),.75]}
const PRIVATE_ACTIONS := ["toilet","shower"]
func restore(roam):
 # A restored, unfinished job is already underway at a known, reachable station.
 # Do not translate the physical capsule through rooms or write every-frame saves.
 var action:Dictionary=roam.career_game.life.activity()
 if not action.is_empty():
  var k:String=str(action.kind)
  var id: String="bed" if k in ["sleep","rest"] else ("fridge" if k in ["eat","help"] else "desk")
  if k in PRIVATE_ACTIONS:id=k
  roam.body.position=SITES[id][0]
var selected: String = "__new"
var last_station_at:=Vector3(999,999,999)
var ray:=PhysicsRayQueryParameters3D.new()
var mode: String=""
var wanted: String=""
var blend:=0.
var age:=0.
var ids:Dictionary={}
var rest_q:Dictionary={}
var bowl:MeshInstance3D
var spoon:MeshInstance3D
var head_goal:=Vector3.ZERO
func bind(roam):
 ray.exclude=[roam.body.get_rid()];ray.collision_mask=1;ray.collide_with_areas=false
 var rig:Skeleton3D=roam.stage.rig
 for i in rig.get_bone_count():
  var k:String=rig.get_bone_name(i);ids[k]=i;rest_q[k]=rig.get_bone_global_rest(i).basis.get_rotation_quaternion()
func site(roam)->String:
 var pos:Vector3=roam.body.position
 if pos.distance_squared_to(last_station_at)<.0004:return selected
 last_station_at=pos
 var candidate: String="";var closest:=INF
 for key:String in SITES:
  var row:Array=SITES[key];var p:Vector3=row[0]
  var distance:=Vector2(pos.x-p.x,pos.z-p.z).length()
  if distance>float(row[2])+(.10 if selected==key else 0.) or distance>=closest:continue
  # The Armoire is approached inside the bedroom, never through its partition.
  if key=="closet" and (pos.x< -3.91 or pos.z>1.91):continue
  if key=="bed" and (pos.x< -2.80 or pos.z< -1.32):continue
  if key=="desk" and pos.z < -1.38:continue
  if key=="fridge" and pos.z < -1.37:continue
  if key in PRIVATE_ACTIONS and (pos.x<2.22 or pos.z<.95):continue
  ray.from=pos+Vector3.UP*1.07;ray.to=row[1]
  if not roam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  candidate=key;closest=distance
 selected=candidate
 return candidate
func pose(id:String):
 wanted = id if id in ["desk","bed","rest","fridge"] or id in PRIVATE_ACTIONS else ""
func posing()->bool:return wanted!="" or blend>0.
func step(roam,dt:float):
 # Keep movement locked via posing(), without depicting bathroom use.
 # The fully covered avatar remains standing in the aisle until completion.
 if wanted in PRIVATE_ACTIONS:
  mode="";blend=0.;age=0.
  return
 if wanted!=mode and blend<=0.00001:
  mode=wanted;age=0.
 if mode=="":return
 age+=dt
 var entering:=mode==wanted
 blend=move_toward(blend,1. if entering else 0.,dt/(.94 if mode=="bed" else .62))
 var w:=smoothstep(0.,1.,blend)
 var stage=roam.stage
 var pivot:Node3D=stage.pivot
 var rig:Skeleton3D=stage.rig
 var hips:=int(ids.Hips);var h:float=rig.get_bone_global_pose(hips).origin.y
 var ground:=pivot.position
 var face:float=roam.facing;var lay:=0.
 var k:=float(pivot.scale.y)
 var seat:bool=mode in ["rest","desk"]
 var site_pos:=ground
 if seat:
  var cushion:=.515 if mode=="desk" else .64
  var xz:=Vector2(-.242,-1.155) if mode=="desk" else Vector2(-2.87,-.47)
  site_pos=Vector3(xz.x,cushion+.095*k-h*k,xz.y)
  face=PI if mode=="desk" else PI*.5
 elif mode=="bed":
  # Pillow is at the north end; horizontal body faces the ceiling (never the mattress).
  site_pos=Vector3(-3.34,.796,.15);face=0.;lay=-PI*.486
 elif mode=="fridge":
  face=atan2(2.925-ground.x,-1.76-ground.z)
 pivot.position=ground.lerp(site_pos,w)
 pivot.rotation=Vector3(lay*w,lerp_angle(roam.facing,face,w),0.)
 if seat:
  # Transfer the pelvis horizontally before lowering onto the upholstered cushion.
  var lift:float=sin(PI*w)*.085
  pivot.position.y+=lift
  set_from_rest(rig,"Hips",Basis.from_euler(Vector3(.015,0.,0.)),w)
  set_from_rest(rig,"Spine",Basis.from_euler(Vector3(.194 if mode=="desk" else -.048,.014,.017)),w)
  set_from_rest(rig,"Chest",Basis.from_euler(Vector3(.028,.006*sin(age),0.)),w)
  set_from_rest(rig,"Head",Basis.from_euler(Vector3(.055,.014*sin(age*.6),.012)),w)
  for sign_k in [1,-1]:
   var side: String=".L" if sign_k==1 else ".R"
   var root_pos:Vector3=rig.get_bone_global_pose(ids["Thigh"+side]).origin
   var ankle:=Vector3(root_pos.x+float(sign_k)*.052,(.091-pivot.position.y)/k,root_pos.z+(.35 if mode=="desk" else .26)+float(sign_k)*.040)
   bend(rig,"Thigh"+side,"Shin"+side,"Foot"+side,ankle,Vector3(.12*sign_k,-.05,1.),w)
   set_from_rest(rig,"Foot"+side,Basis(Vector3.UP,sign_k*.055),w)
   # Flat keyboard has independent left/right tapping and a right-hand mouse reach.
   var tap:=sin(age*(4.3 if sign_k>0 else 3.14)+float(sign_k))
   var target:=Vector3(.105*sign_k,(.818-pivot.position.y)/k,.542+.012*tap)
   if mode=="rest":target=Vector3(.13*sign_k,h-.07+.006*tap,.235)
   bend(rig,"UpperArm"+side,"LowerArm"+side,"Hand"+side,target,Vector3(.8*sign_k,-1.,-.18),w)
   set_from_rest(rig,"Hand"+side,Basis(Vector3.UP,-sign_k*1.19)*Basis(Vector3.BACK,-sign_k*.11),w)
 elif mode=="bed":
  # Hands fold loosely over the blanket. Keeping both legs long (not feet IK to the floor)
  # and offsetting one knee slightly gives the resting silhouette natural asymmetry.
  set_from_rest(rig,"Hips",Basis.from_euler(Vector3(.018,.014,0.)),w)
  set_from_rest(rig,"Spine",Basis.from_euler(Vector3(-.026,0.,0.)),w)
  set_from_rest(rig,"Chest",Basis.from_euler(Vector3(.014*sin(age*.96),0.,0.)),w)
  set_from_rest(rig,"Head",Basis.from_euler(Vector3(.085,-.105,.02)),w)
  for sign_k in [1,-1]:
   var side: String=".L" if sign_k==1 else ".R"
   var sign_f:=float(sign_k)
   set_from_rest(rig,"Thigh"+side,Basis(Vector3.BACK,sign_f*.054)*Basis(Vector3.RIGHT,-(.09 if sign_k==1 else .018)),w)
   set_from_rest(rig,"Shin"+side,Basis(Vector3.RIGHT,.12 if sign_k==1 else .038),w)
   set_from_rest(rig,"Foot"+side,Basis(Vector3.RIGHT,-.23),w)
   var target:=Vector3(sign_f*.125,h+.085,.182 if sign_k==1 else .14)
   bend(rig,"UpperArm"+side,"LowerArm"+side,"Hand"+side,target,Vector3(sign_f,-.8,-.25),w)
   set_from_rest(rig,"Hand"+side,Basis(Vector3.BACK,-sign_f*.92)*Basis(Vector3.UP,-sign_f*.46),w)
 elif mode=="fridge":
  var cycle:=fposmod(maxf(0.,age-.48),2.6)/2.6
  var scoop:=smoothstep(.09,.38,cycle)*(1.-smoothstep(.53,.87,cycle))
  var head:Vector3=rig.get_bone_global_pose(ids.Head).origin
  var meal:=Vector3(.045,h+.32,.227)
  var mouth:=Vector3(-.015,head.y+.012,.14)
  bend(rig,"UpperArm.L","LowerArm.L","Hand.L",meal+Vector3(.05,-.025,0),Vector3(1.,-.8,0.),w)
  var right:=meal.lerp(mouth,scoop)+Vector3(-.071,-.034,.022)+Vector3(-.036,0.,.062)*sin(scoop*PI)
  bend(rig,"UpperArm.R","LowerArm.R","Hand.R",right,Vector3(-1.,-.7,-.15),w)
  set_from_rest(rig,"Hand.L",Basis(Vector3.UP,-1.23),w)
  set_from_rest(rig,"Hand.R",Basis(Vector3.UP,.93),w)
  set_from_rest(rig,"Head",Basis.from_euler(Vector3(.115-.08*scoop,.012,0.)),w)
  if not is_instance_valid(bowl):
   bowl=mesh_prop("CeramicBowl",true);spoon=mesh_prop("Spoon",false)
   roam.add_child(bowl);roam.add_child(spoon)
  bowl.visible=w>.45;spoon.visible=bowl.visible
  var hand_l:Transform3D=rig.global_transform*rig.get_bone_global_pose(ids["Hand.L"])
  var hand_r:Transform3D=rig.global_transform*rig.get_bone_global_pose(ids["Hand.R"])
  bowl.global_position=hand_l.origin+pivot.basis.orthonormalized()*Vector3(-.036,.016,.018)
  spoon.global_transform=Transform3D(pivot.basis.orthonormalized()*Basis(Vector3.FORWARD,-.1-scoop*.20),hand_r.origin+pivot.basis.orthonormalized()*Vector3(.005,.017,0.))
 if w>.04:stage.living.device.visible=false
 if is_instance_valid(bowl) and mode!="fridge":bowl.hide();spoon.hide()
 if blend<=0. and not entering:
  mode="";pivot.rotation=Vector3(0.,roam.facing,0.)
  if is_instance_valid(bowl):bowl.hide();spoon.hide()
func set_from_rest(rig:Skeleton3D,bone:String,world_change:Basis,weight:float):
 var i:=int(ids[bone]);var parent:=rig.get_bone_parent(i)
 var par:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
 var requested:Quaternion=par.inverse()*world_change.get_rotation_quaternion()*rest_q[bone]
 rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(requested.normalized(),weight))
func bend(rig:Skeleton3D,a:String,b:String,c:String,goal:Vector3,pole:Vector3,w:float):
 var ai:=int(ids[a]);var bi:=int(ids[b]);var ci:=int(ids[c])
 var ar:=rig.get_bone_global_rest(ai).origin;var br:=rig.get_bone_global_rest(bi).origin;var cr:=rig.get_bone_global_rest(ci).origin
 var origin:=rig.get_bone_global_pose(ai).origin
 var l1:=origin.distance_to(rig.get_bone_global_pose(bi).origin)
 var l2:=rig.get_bone_global_pose(bi).origin.distance_to(rig.get_bone_global_pose(ci).origin)
 if minf(l1,l2)<.0001:return
 var axis:Vector3=(goal-origin).normalized()
 var distance:=clampf(origin.distance_to(goal),absf(l1-l2)+.001,l1+l2-.0001)
 var d:=clampf((l1*l1-l2*l2+distance*distance)/(2.*distance),0.,l1)
 var normal:Vector3=(pole-axis*axis.dot(pole)).normalized()
 var elbow:=origin+axis*d+normal*sqrt(maxf(0.,l1*l1-d*d))
 var first:=Basis(Quaternion((br-ar).normalized(),(elbow-origin).normalized()))
 var second:=Basis(Quaternion((cr-br).normalized(),(origin+axis*distance-elbow).normalized()))
 set_from_rest(rig,a,first,w)
 set_from_rest(rig,b,second,w)
 if a.begins_with("Thigh"):set_from_rest(rig,"Knee"+a.right(2),first.slerp(second,.5),w)
 elif a.begins_with("UpperArm"):set_from_rest(rig,"Elbow"+a.right(2),first.slerp(second,.5),w)
func mesh_prop(title:String,is_bowl:bool)->MeshInstance3D:
 # An original lathed glazed dish with a separate food surface, or a slim stainless eating spoon.
 var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ceramic:=Color("d4e4dc").srgb_to_linear();var meal:=Color("c68a59").srgb_to_linear()
 var steel:=Color("c4d2d3").srgb_to_linear();var seg:=24 if is_bowl else 16
 var rings:Array= [[.032,0.],[.046,.003],[.075,.032],[.080,.039],[.077,.042],[.073,.038],[.065,.024],[.049,.016],[0.,.018]] if is_bowl else [[0.,0.],[.002,0.],[.002,.066],[.008,.076],[.011,.086],[.008,.094],[0.,.098]]
 for j in rings.size()-1:
  for i in seg:
   var poly:=PackedVector3Array()
   for pair in [[j,i],[j+1,i],[j+1,(i+1)%seg],[j,(i+1)%seg]]:
    var ring:Array=rings[pair[0]];var t:float=float(pair[1])*TAU/seg
    var radius:float=ring[0];var height:float=ring[1]
    poly.append(Vector3(cos(t)*radius,height,sin(t)*radius) if is_bowl else Vector3(height,sin(t)*radius*.22,cos(t)*radius))
   var n:Vector3=(poly[1]-poly[0]).cross(poly[2]-poly[0]).normalized()
   for index in [0,2,1,0,3,2]:
    surf.set_color((meal if j>=6 else ceramic) if is_bowl else steel);surf.set_normal(n);surf.add_vertex(poly[index])
 var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.roughness=.52 if is_bowl else .27;material.metallic=0. if is_bowl else .55
 var part:=MeshInstance3D.new();part.mesh=surf.commit();part.material_override=material;part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;part.name=title
 return part

## Piecewise C1 continuous time weights, sampled on game-minute boundaries (not frame-rate).
## Each raised cosine window has a broad hold and distinct warm sunrise and amber evening.
static func clock_weights(m:int)->Vector3:
 var hour:=float(posmod(m,1440))/60.
 var dawn:=smoothstep(4.5,7.15,hour)*(1.-smoothstep(7.7,11.0,hour))
 var gold:=smoothstep(15.,18.5,hour)*(1.-smoothstep(19.2,21.5,hour))
 var night:float=maxf(1.-smoothstep(4.5,8.,hour),smoothstep(19.2,22.,hour))
 return Vector3(dawn,gold,night)
