extends "res://captured_gait.gd"
# Decode the full captured pose onto One's existing bind axes first. Only the
# final two-bone contact pass is analytic: it never authors the swing path,
# knees, pelvis, arms, or toe/heel roll of a moving pose.
var initialized=false
var joint_ids=[]
var thigh_flags=[]
var helper_updates=[]
var helper_rest={}
var local_rest_inverse={}
var foot_rest_inverse={}
var hip_rest=Vector3.ZERO
var shoe_points=[]
var overlap_feet=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var overlap_shapes=[[],[]]
var overlap_gaps=[0.,0.]
var overlap_moves=[Vector2.ZERO,Vector2.ZERO]
var foot_lock=[false,false]
var lock_xz=[Vector2.ZERO,Vector2.ZERO]
var filtered_xz=[Vector2.ZERO,Vector2.ZERO]
var max_floor_fix=0.
var max_horizontal_fix=0.
var reach_support_y=0.
var boxes=preload("res://sole_clearance48.gd").new()
var separate=[Vector2.ZERO,Vector2.ZERO]
var last_shoe=-1
var foot_probes=[BoxShape3D.new(),BoxShape3D.new()]
var foot_query=PhysicsShapeQueryParameters3D.new()
var previous_drawn=[Vector3.ZERO,Vector3.ZERO]
var planted_marker=[Vector3.ZERO,Vector3.ZERO]
var planted_point=[Vector3.ZERO,Vector3.ZERO]
var last_lifted=-1
var last_motion_state=""
var transfer_clock=0.
var previous_trusted=[false,false]
var previous_plan=-2
const CONTACT_LIMIT=.085
const FLOOR_LIMIT=.077
const UNDER_FLOOR=.0006

func setup_room_bindings(rig):
 # The modern solver uses only the rig data from the inherited helpers.
 # Avoid decoding the historical #46 pose bank every time the room opens.
 hips=rig.find_bone("Hips")
 hip_rest=rig.get_bone_rest(hips).origin
 for side in [".L",".R"]:
  var g=[]
  for key in ["Thigh","Shin","Foot","Knee","UpperArm","LowerArm","Elbow"]:
   var id=rig.find_bone(key+side)
   g.append(id)
   rests[id]=rig.get_bone_global_rest(id).basis.orthonormalized()
  groups.append(g)
  foot_rest_inverse[g[2]]=rests[g[2]].inverse()
  for pair in [[g[1],g[3]],[g[5],g[6]]]:
   var joint:int=pair[0];var helper:int=pair[1]
   helper_rest[helper]=rig.get_bone_rest(helper).basis.orthonormalized()
   local_rest_inverse[joint]=rig.get_bone_rest(joint).basis.orthonormalized().inverse()
   helper_updates.append([joint,helper,helper_rest[helper],local_rest_inverse[joint]])
 foot_query.collision_mask=1;foot_query.collide_with_areas=false;foot_query.margin=.002
 ready=true
func settle_idle_floor(stage):
 if not ready:setup_room_bindings(stage.rig)
 super.settle_idle_floor(stage)
func initialize48(rig,w):
 if not ready:setup_room_bindings(rig)
 for name in w.bones:
  joint_ids.append(rig.find_bone(name))
  thigh_flags.append(String(name).begins_with("Thigh"))
 initialized=true
func apply(stage):
 var w=stage.living.walk
 if w.frame_pose.is_empty():return
 var rig:Skeleton3D=stage.rig
 if not initialized:initialize48(rig,w)
 var dt:float=stage.living.pose_dt
 var weight=smoothstep(0.,1.,w.weight)
 var hip0=rig.get_bone_pose_position(hips)
 var baseline=hip_rest+Vector3.UP*(.82*(stage.morphs.leg_scale-1.))
 var h:Vector3=w.frame_hip
 # Retarget body scale, not human source style. Preserve sign, phase and
 # relative bounce while keeping the retarget offset inside the body capsule.
 h.x=.045*tanh(h.x*w.stride_scale/.045);h.z=.067*tanh(h.z*w.stride_scale/.067)
 if h.y<-.028:h.y=-.028-(1.-exp((h.y+.028)/.028))*.025
 # Retarget vertical displacement, not the capture performer's height.
 # The authored capture supplies local residuals after root extraction.
 rig.set_bone_pose_position(hips,hip0.lerp(baseline+Vector3(h.x,h.y,h.z),weight))
 for i in joint_ids.size():
  var id:int=joint_ids[i]
  if id<0:continue
  var q:Quaternion=w.frame_pose[i]
  var current=rig.get_bone_pose_rotation(id)
  var armature_blend=weight
  if thigh_flags[i]:armature_blend*=lerpf(.65,1.,smoothstep(.50,1.,w.stride_scale))
  # Full recorded knee and ankle curves remain, not idealized leg waves.
  rig.set_bone_pose_rotation(id,current.slerp(q,armature_blend).normalized())
 # Skin corrective helper joints mirror the pose, not the procedural path.
 for row in helper_updates:
  var rotation=Basis(rig.get_bone_pose_rotation(row[0]))
  var delta:Basis=row[3]*rotation
  rig.set_bone_pose_rotation(row[1],(row[2]*Basis.IDENTITY.slerp(delta,.5)).get_rotation_quaternion())
 # This branch exists only while the user is sampling the Foot IK diagnostic.
 # Retargeted motion above is unchanged; neither contact nor idle compensation
 # or collision shoe sweeps are executed for this mode.
 if stage.diagnostic_no_ik50:return
 var world=Basis(Vector3.UP,stage.spin)
 var inverse=world.inverse()
 var shift:Vector3=stage.pivot.position
 var scale_y:float=stage.pivot.scale.y
 var shoe:int=stage.visible_footwear()
 if last_plan!=w.plan_serial:
  foot_lock=[false,false];filtered_xz=[Vector2.ZERO,Vector2.ZERO];last_plan=w.plan_serial
 var needed_drop=0.
 if w.ik_enabled:
  for s in 2:
   var c:float=w.contacts.x if s==0 else w.contacts.y
   if c<.75:continue
   var g=groups[s]
   var thigh=rig.get_bone_global_pose(g[0]).origin
   var shin=rig.get_bone_global_pose(g[1]).origin
   var raw=rig.get_bone_global_pose(g[2])
   var d=Vector2(thigh.x-raw.origin.x,thigh.z-raw.origin.z)
   var l=thigh.distance_to(shin)+shin.distance_to(raw.origin)-.0018
   var world_pos=world*raw.origin+shift
   var auth_rot=world*raw.basis.orthonormalized()*foot_rest_inverse[g[2]]
   var sole=SOLES.required_y(shoe,s,auth_rot,Vector2(world_pos.x,world_pos.z),scale_y,w)
   var floor_local=(sole-shift.y)/scale_y
   var reach=minf(.026,maxf(0.,thigh.y-floor_local-sqrt(maxf(.02,l*l-d.length_squared()))))
   needed_drop=maxf(needed_drop,reach*smoothstep(.72,.93,c)*weight)
 reach_support_y=lerpf(reach_support_y,needed_drop,1.-exp(-dt*(19. if needed_drop>reach_support_y else 11.)))
 if reach_support_y>.0001 and w.ik_enabled:
  rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)-Vector3.UP*reach_support_y)
 for s in 2:
  var g=groups[s]
  var t=rig.get_bone_global_pose(g[0])
  var shin=rig.get_bone_global_pose(g[1])
  var foot=rig.get_bone_global_pose(g[2])
  var local=foot.origin
  targets[s]=local
  if not w.ik_enabled:continue
  var marker=Vector3(local.x,local.y*scale_y,local.z)
  var actual=world*marker+shift
  var actual_roll=foot.basis.orthonormalized()*foot_rest_inverse[g[2]]
  var world_roll=world*actual_roll
  var floor_y=SOLES.required_y(shoe,s,world_roll,Vector2(actual.x,actual.z),scale_y,w)
  var gap=actual.y-floor_y
  var c:float=w.contacts.x if s==0 else w.contacts.y
  var stance_now=weight>.40 and c>(.32 if foot_lock[s] else .72) and gap<(.103 if foot_lock[s] else .083)
  var axes=world_roll.z
  var toe_angle=asin(clampf(-axes.y,-1.,1.))
  var ext=SOLES.pivots(shoe,s)
  var contact_axis=Vector3(0.,-SOLES.depth(shoe,s),lerpf(ext.x,ext.y,smoothstep(-.075,.075,toe_angle)))
  var yaw=atan2(axes.x,axes.z)
  var lever=(contact_axis-Basis(Vector3.RIGHT,toe_angle)*contact_axis).rotated(Vector3.UP,yaw)
  var sole=Vector2(actual.x-lever.x,actual.z-lever.z)
  if stance_now and not foot_lock[s]:lock_xz[s]=sole
  foot_lock[s]=stance_now
  var desired_xz=Vector2.ZERO
  if stance_now:
   # A plant owns this anchor until contact confidence releases it.
   # The correction is bounded without silently recapturing a slipping
   # shoe every time the original marker approaches its reach limit.
   desired_xz=(lock_xz[s]-sole).limit_length(CONTACT_LIMIT)*smoothstep(.29,.84,c)
  filtered_xz[s]=filtered_xz[s].lerp(desired_xz,1.-exp(-dt*(lerpf(29.,72.,smoothstep(.70,.93,c)) if stance_now else 23.)))
  var horiz:Vector2=filtered_xz[s]*weight
  var y=clampf(-gap,-.063,FLOOR_LIMIT)
  if y<0.:y*=smoothstep(.53,.87,c)*(1.-smoothstep(.076,.112,gap))
  # Airborne motion remains the clip, apart from preventing toe penetration.
  if gap<-UNDER_FLOOR:y=maxf(y,minf(FLOOR_LIMIT,-gap))
  var d=inverse*Vector3(horiz.x,0.,horiz.y)
  var next=local+Vector3(d.x,y/scale_y,d.z)
  var upper=t.origin.distance_to(shin.origin)
  var lower=shin.origin.distance_to(foot.origin)
  var axis=next-t.origin
  var full_len=maxf(.01,upper+lower-.00035)
  if axis.length()>full_len:
   # Preserve the measured bend plane, plus keep hard reliance on the
   # captured foot. Recenter the tiny correction on the reachable arc.
   next=t.origin+axis.limit_length(full_len)
  if next.distance_squared_to(local)<.000000006:continue
  targets[s]=next
  max_horizontal_fix=maxf(max_horizontal_fix,horiz.length())
  max_floor_fix=maxf(max_floor_fix,absf(y))
  redirect_leg(rig,g,next,foot.basis.orthonormalized())
 if w.ik_enabled:
  prevent_sole_overlap(rig,stage,w,dt,shoe,world,shift,scale_y)
  finish_contact_safety(rig,stage,w,dt,shoe,world,shift,scale_y)

func prevent_sole_overlap(rig,stage,w,dt:float,shoe:int,world:Basis,shift:Vector3,ys:float):
 if last_shoe!=shoe:
  last_shoe=shoe
  var kind=SOLES.kind(shoe)
  boxes.hull.clear();boxes.setup(SOLES,kind)
  shoe_points=SOLES.flat_points[kind]
  for s in 2:
   var half:Vector2=boxes.hull[s][1]
   foot_probes[s].size=Vector3(half.x*2.+.012,.036,half.y*2.+.014)
 for s in 2:
  var id:int=groups[s][2]
  var b=rig.get_bone_global_pose(id)
  overlap_feet[s]=b
  var point=world*b.origin+shift
  var rot=world*b.basis.orthonormalized()*foot_rest_inverse[id]
  overlap_gaps[s]=b.origin.y*ys+shift.y-SOLES.required_y(shoe,s,rot,Vector2(point.x,point.z),ys,w)
 overlap_moves[0]=Vector2.ZERO;overlap_moves[1]=Vector2.ZERO
 if maxf(overlap_gaps[0],overlap_gaps[1])<.063:
  for s in 2:overlap_shapes[s]=boxes.box(s,overlap_feet[s],rests[groups[s][2]])
  var spread=boxes.separation(overlap_shapes[0],overlap_shapes[1])
  if spread.length_squared()>.00001:
   var strength=(1.-smoothstep(.025,.063,maxf(overlap_gaps[0],overlap_gaps[1])))
   var share=clampf(.5+(w.contacts.y-w.contacts.x)*.43,.10,.90)
   overlap_moves[0]=(spread*share*strength).limit_length(.077)
   overlap_moves[1]=(-spread*(1.-share)*strength).limit_length(.077)
 for s in 2:
  separate[s]=separate[s].lerp(overlap_moves[s],1.-exp(-dt*(24. if overlap_moves[s].length_squared()>.0001 else 17.)))
  if separate[s].length_squared()<.0000005:continue
  var b:Transform3D=overlap_feet[s]
  var target=b.origin+Vector3(separate[s].x,0.,separate[s].y)
  redirect_leg(rig,groups[s],target,b.basis.orthonormalized())
  targets[s]=rig.get_bone_global_pose(groups[s][2]).origin
func finish_contact_safety(rig,stage,w,dt:float,shoe:int,world:Basis,shift:Vector3,ys:float):
 var new_launch=previous_plan!=w.plan_serial
 if last_lifted!=w.lifted or last_motion_state!=w.state_key:
  transfer_clock=.074
 last_lifted=w.lifted;last_motion_state=w.state_key
 transfer_clock=maxf(0.,transfer_clock-dt)
 var state:PhysicsDirectSpaceState3D=stage.get_world_3d().direct_space_state
 var reference_inverse=world.inverse()
 for s in 2:
  var id:int=groups[s][2]
  var b=rig.get_bone_global_pose(id)
  var rot=world*b.basis.orthonormalized()*foot_rest_inverse[id]
  var aim=world*Vector3(b.origin.x,b.origin.y*ys,b.origin.z)+shift
  var floor_y=SOLES.required_y(shoe,s,rot,Vector2(aim.x,aim.z),ys,w)
  var gy=aim.y-floor_y
  var yaw=atan2(rot.z.x,rot.z.z)
  # Preserve true rocker contact on its actual lowest profiled outsole
  # vertex. A guessed heel/toe lever drifts on rounded or thick shoes.
  var point_on_shoe=Vector3.ZERO
  var min_vertical=INF
  for v:Vector3 in SOLES.flat_candidates(SOLES.kind(shoe),s,Vector3(rot.x.y,rot.y.y,rot.z.y)):
   var vertical=(rot*v).y
   if vertical<min_vertical:min_vertical=vertical;point_on_shoe=v
  var confidence:float=w.contacts.x if s==0 else w.contacts.y
  var trusted=confidence>.84 and gy<.029
  if not new_launch:
   # Only bound exceptional retarget speeds; normal capture frames are
   # undamped. In stance, bound the *rocker point*, not ankle rotation.
   var prior:Vector3=previous_drawn[s]
   var max_v=5.28 if w.kinematic_speed>1.28 else 4.32
   if w.transition<.96 or transfer_clock>0.:max_v=minf(max_v,4.08)
   if (aim-prior).length()>max_v*dt:aim=prior+(aim-prior).limit_length(max_v*dt)
   if trusted and previous_trusted[s]:
    var offset=rot*(planted_marker[s] as Vector3)
    var prior_sole:Vector3=planted_point[s]
    var travel=Vector2(aim.x+offset.x-prior_sole.x,aim.z+offset.z-prior_sole.z)
    var limited=travel.limit_length(dt*.38)
    aim.x=prior_sole.x-offset.x+limited.x;aim.z=prior_sole.z-offset.z+limited.y
  # The actor capsule cannot by itself protect a toe reaching in front of it.
  # Sweep the profiled length and width at shoe height against actual room
  # layer 1 (same furniture/world as the pawn). Y is above the floor so
  # floor contact remains exclusively the calibrated sole solver's job.
  var center_offset=Vector3(boxes.hull[s][0].x,0.,boxes.hull[s][0].y).rotated(Vector3.UP,yaw)
  foot_query.shape=foot_probes[s]
  var shoe_y=maxf(.032,aim.y-floor_y+.030)
  var origin=Vector3(shift.x,shoe_y,shift.z)
  var endpoint=Vector3(aim.x+center_offset.x,shoe_y,aim.z+center_offset.z)
  foot_query.transform=Transform3D(Basis(Vector3.UP,yaw),origin)
  foot_query.motion=endpoint-origin
  if foot_query.motion.length_squared()>.0001:
   var safe=state.cast_motion(foot_query)
   if safe.size()==2 and safe[0]<.999:
    var correction=foot_query.motion*(safe[0]-1.)-foot_query.motion.normalized()*.006
    aim+=correction
  aim.y=maxf(aim.y,floor_y)
  var local=reference_inverse*(aim-shift)
  local.y/=ys
  if local.distance_squared_to(b.origin)>.00000006:redirect_leg(rig,groups[s],local,b.basis.orthonormalized())
  var q=rig.get_bone_global_pose(id).origin
  targets[s]=q
  previous_drawn[s]=world*Vector3(q.x,q.y*ys,q.z)+shift
  var final_offset=rot*point_on_shoe
  planted_marker[s]=point_on_shoe
  planted_point[s]=previous_drawn[s]+Vector3(final_offset.x,final_offset.y*ys,final_offset.z)
  previous_trusted[s]=trusted
 previous_plan=w.plan_serial
func redirect_leg(rig,g,next:Vector3,foot_basis:Basis):
 var t=rig.get_bone_global_pose(g[0])
 var shin=rig.get_bone_global_pose(g[1])
 var foot=rig.get_bone_global_pose(g[2])
 var upper=t.origin.distance_to(shin.origin)
 var lower=shin.origin.distance_to(foot.origin)
 next=t.origin+(next-t.origin).limit_length(maxf(.01,upper+lower-.00035))
 var dir=(next-t.origin).normalized()
 var length=maxf(absf(upper-lower)+.0001,t.origin.distance_to(next))
 var along=(upper*upper-lower*lower+length*length)/(2.*length)
 var bend=shin.origin-t.origin
 var relative=bend-dir*bend.dot(dir)
 if relative.length_squared()<.00002:relative=Vector3.BACK-dir*dir.dot(Vector3.BACK)
 var pivot=t.origin+dir*along+relative.normalized()*sqrt(maxf(.00000005,upper*upper-along*along))
 var q=Quaternion((shin.origin-t.origin).normalized(),(pivot-t.origin).normalized())
 set_world(rig,g[0],Basis(q)*t.basis)
 shin=rig.get_bone_global_pose(g[1])
 var updated=rig.get_bone_global_pose(g[2])
 q=Quaternion((updated.origin-shin.origin).normalized(),(next-shin.origin).normalized())
 set_world(rig,g[1],Basis(q)*shin.basis)
 set_world(rig,g[2],foot_basis)
 var bone:int=g[1];var helper:int=g[3]
 var ref:Basis=helper_rest[helper]
 var delta:Basis=local_rest_inverse[bone]*Basis(rig.get_bone_pose_rotation(bone))
 rig.set_bone_pose_rotation(helper,(ref*Basis.IDENTITY.slerp(delta,.5)).get_rotation_quaternion())
