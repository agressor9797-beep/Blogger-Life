extends RefCounted
# Captured body motion, baked to the actual One bind skeleton. Map measured
# stride/contact to clear apartment footprints; IK corrects the two legs only.
const CLIP=preload("res://data/one_walk_accad.json")
const SOLES=preload("res://sole_profiles.gd")
var ready=false
var ids=[]
var clips=[]
var variants={}
var rests={}
var groups=[]
var hips=-1
var targets=[Vector3.ZERO,Vector3.ZERO]
var support_progress=0.
var moving_lift=0.
var pelvis_height=0.
var tracked_height=false
# On redirection the route planner hands a finished step to a new plan.
# Bridge the measured poses in local bone space BEFORE the floor solver:
# retain the outgoing pose/short tangent, rather than switching B02 to B01 instantly.
var last_plan=-1
var history=[]
var preceding=[]
var bridge=[]
var tangent=[]
var bridge_time=1.
var previous_dt=.01666667
const HANDOFF=.26

func setup(rig):
 var raw=CLIP.data
 for key in raw.bones:
  var id=rig.find_bone(key)
  assert(id>=0)
  ids.append(id)
  rests[id]=rig.get_bone_global_rest(id).basis.orthonormalized()
 clips=decode(raw.rot)
 for key in raw.variants:variants[key]=decode(raw.variants[key].rot)
 hips=rig.find_bone("Hips")
 for s in [".L",".R"]:
  var g=[]
  for nm in ["Thigh","Shin","Foot","Knee","UpperArm","LowerArm","Elbow"]:
   var id=rig.find_bone(nm+s)
   g.append(id)
   rests[id]=rig.get_bone_global_rest(id).basis.orthonormalized()
  groups.append(g)
 ready=true

func decode(frames):
 var cooked=[]
 for frame in frames:
  var row=[]
  for v in frame:row.append(Quaternion(v[0],v[1],v[2],v[3]).normalized())
  cooked.append(row)
 return cooked

func variant(key,t,k):
 var rows=variants[key]
 var f=clampf(t,0.,1.)*(rows.size()-1)
 var n=floori(f)
 return rows[n][k].slerp(rows[mini(n+1,rows.size()-1)][k],f-n)

# Compress only the high end of the measured knee curve, continuously
# with a unit first derivative at the onset of correction. Angles near
# extension stay unchanged; no artificial straight locked-leg pose.
func relax_flex(angle,onset,range_rad):
 var excess=maxf(0.,angle-onset)
 return minf(angle,onset)+range_rad*(1.-exp(-excess/range_rad))

func vec(v):return Vector3(v[0],v[1],v[2])
func smoothmax(a,b,width):
 var h=maxf(width-absf(a-b),0.)/width
 return maxf(a,b)+h*h*width*.25

# Bone transform in the skeleton's rest coordinate space, with pose scale
# preserved. Godot's global pose setter also writes scale; don't use it here.
func set_world(rig,id,b):
 var par=rig.get_bone_parent(id)
 var p=rig.get_bone_global_pose(par).basis.orthonormalized() if par>=0 else Basis.IDENTITY
 rig.set_bone_pose_rotation(id,(p.inverse()*b.orthonormalized()).get_rotation_quaternion().normalized())

func settle_idle_floor(stage):
 # Both ankle poses stay exactly as the existing Idle authored them.
 # Correct a common pivot offset if the rotated sole is thicker than
 # its flat calibration. The room support height is never fed back
 # into the navigation path.
 var rig=stage.rig
 if not ready:setup(rig)
 var w=stage.living.walk
 last_plan=-1
 bridge_time=1.
 var shoe=stage.visible_footwear()
 var root_floor=SOLES.rest_pivot_y(shoe)*stage.pivot.scale.y+w.floor_at(Vector2(stage.pivot.position.x,stage.pivot.position.z))
 var correction=0.
 for s in 2:
  var bone=groups[s][2]
  var f=rig.get_bone_global_pose(bone)
  var world=Basis(Vector3.UP,stage.spin)
  var at=world*f.origin+Vector3(stage.pivot.position.x,0.,stage.pivot.position.z)
  var delta=world*f.basis.orthonormalized()*rests[bone].inverse()
  var floor_y=SOLES.required_y(shoe,s,delta,Vector2(at.x,at.z),stage.pivot.scale.y,w)
  correction=maxf(correction,floor_y-(f.origin.y*stage.pivot.scale.y+root_floor))
 stage.pivot.position.y=root_floor+correction

func apply(stage):
 var rig=stage.rig
 if not ready:setup(rig)
 var w=stage.living.walk
 var live=w.has_method("free_flat_surface")
 var raw=CLIP.data
 var split=int(raw.half)
 var total=clips.size()
 var lo=0 if w.lifted==1 else split
 var hi=split if w.lifted==1 else total
 var p=lerpf(float(lo),float(hi),w.sample_u)
 var i=int(floor(p))%total
 var j=(i+1)%total
 var u=fposmod(p,1.)
 var mix=smoothstep(0.,1.,w.weight)
 # The game keeps the original idle face, finger motions and hair springs.
 var old_hip=rig.get_bone_pose_position(hips)
 var idle_ankles=[]
 var idle_feet=[]
 for g in groups:
  var f=rig.get_bone_global_pose(g[2])
  idle_ankles.append(f.origin)
  idle_feet.append(f.basis.orthonormalized())
 var direction="left" if w.turn_gain>0. else "right"
 var vt=raw.variants[direction]
 var vp=lerpf(0.,float(vt.half),w.sample_u) if w.lifted==1 else lerpf(float(vt.half),float(variants[direction].size()-1),w.sample_u)
 vp/=variants[direction].size()-1
 var turn_w=smoothstep(.045,.86,absf(w.turn_gain))*.92
 var start_w=1.-smoothstep(.55,1.,w.sample_u) if w.step==0 else 0.
 var stop_w=smoothstep(0.,.62,w.sample_u) if w.step+3==w.landings.size() else 0.
 if live:
  # Strong captured pivot variants are for bigger scripted turns; small
  # player corrections should retain shoulder swing through the turn.
  turn_w*=.69*(1.-w.route_gain*.36)
  start_w=.92*(1.-smoothstep(.24,.90,w.sample_u)) if w.step==0 else 0.
  stop_w=smoothstep(.22,.93,w.sample_u)*(.72 if w.planted_recovery else .18*w.stop_blend)
 var dt=stage.living.pose_dt
 if w.plan_serial!=last_plan:
  var active_handoff=last_plan!=-1 and history.size()==ids.size() and w.weight>.96
  bridge_time=0. if active_handoff else 1.
  if active_handoff:
   bridge=history.duplicate()
   tangent.clear()
   for k in ids.size():
    var dq:Quaternion=(preceding[k].inverse()*history[k]).normalized()
    if dq.w<0.:dq=-dq
    tangent.append(dq)
  last_plan=w.plan_serial
 if history.size()!=ids.size():
  history.resize(ids.size());preceding.resize(ids.size())
 var blend_clock=clampf(bridge_time/HANDOFF,0.,1.)
 var blend_weight=1.-blend_clock*blend_clock*(3.-2.*blend_clock)
 for k in ids.size():
  var q=clips[i][k].slerp(clips[j][k],u)
  if turn_w>.0001:q=q.slerp(variant(direction,vp,k),turn_w)
  if start_w>.0001:q=q.slerp(variant("startL" if w.lifted==0 else "startR",w.sample_u,k),start_w)
  if stop_w>.0001:q=q.slerp(variant("stopL" if w.lifted==0 else "stopR",w.sample_u,k),stop_w)
  if blend_weight>0.:
   # Extrapolate the last measured tangent only for a few milliseconds;
   # the remaining interval eases to the actual incoming captured clip.
   var extrap=.037*(1.-exp(-bridge_time/.037))/maxf(previous_dt,.001)
   var outgoing=(bridge[k]*Quaternion.IDENTITY.slerp(tangent[k],extrap)).normalized()
   q=q.slerp(outgoing,blend_weight)
  preceding[k]=q if history[k]==null else history[k]
  history[k]=q
  var id=ids[k]
  var idle_rotation=rig.get_bone_pose_rotation(id)
  if live:
   # Preserve the measured phase. Give breathing and existing idle pose
   # some weight in the arms/neck; avoid pinning elbows at tiny stick speeds.
   var key:String=raw.bones[k]
   var factor=1.
   if key.begins_with("UpperArm") or key.begins_with("LowerArm"):
    factor=lerpf(.52,1.,w.route_gain)
   if key=="Head" or key=="Neck":factor=.70
   rig.set_bone_pose_rotation(id,idle_rotation.slerp(q,mix*factor))
  else:
   rig.set_bone_pose_rotation(id,idle_rotation.slerp(q,mix))
 bridge_time+=dt
 previous_dt=dt
 var move_end=int(floor(p))>=hi-1
 var c0=raw.contact[i]
 var c1=raw.contact[j]
 var finished=p>=hi-.000001
 support_progress=1. if finished else lerpf(c0[0],1. if move_end else c1[0],u)
 moving_lift=0. if finished else lerpf(c0[1],0. if move_end else c1[1],u)
 var initiating=w.step==0 and Vector2(w.landings[2].x-w.landings[0].x,w.landings[2].z-w.landings[0].z).length()>.14
 if initiating:
  var begin=raw.init_contact
  var start_frame=w.sample_u*(begin.size()-1)
  var ka=floori(start_frame)
  var kb=mini(ka+1,begin.size()-1)
  support_progress=lerpf(begin[ka][0],begin[kb][0],start_frame-ka)
  moving_lift=lerpf(begin[ka][1],begin[kb][1],start_frame-ka)
 var h=vec(raw.hip[i]).lerp(vec(raw.hip[j]),u)
 var stride_gain=lerpf(.44,1.,w.route_gain)
 var foot_rot=[]
 var recorded_flex=[]
 var leg_lengths=[]
 var pole=[]
 var floorlimit=[]
 var rest_hip=rig.get_bone_rest(hips).origin
 var root_h=(stage.morphs.leg_scale-1.)*.82
 # The BVH's application-space retarget previously subtracted 45 mm
 # unconditionally, including the anticipation and finishing steps.
 # Preserve the recorded *variation* about One's own standing pelvis.
 var transition=maxf(start_w,stop_w)
 var short_step=1.-smoothstep(.10,.72,w.route_gain)
 var vertical_motion=(h.y+.045)*lerpf(.74,.28,maxf(transition,short_step*.7))
 var locomotion_y=root_h-.015*mix+vertical_motion
 if live:
  # Center the capture on One's standing height, not on the captured
  # performer's fixed downward translation. Relax the deep anticipatory
  # crouch without removing the natural transfer on the loaded leg.
  vertical_motion=(h.y+.045)*lerpf(.55,.18,maxf(transition,short_step*.78))
  locomotion_y=root_h-.006*mix+vertical_motion
 var provisional=rest_hip+Vector3(h.x*.77*stride_gain,locomotion_y,h.z*.65*stride_gain)
 var desired_hip=old_hip.lerp(provisional,mix)
 rig.set_bone_pose_position(hips,desired_hip)
 var reachable_y=[INF,INF]
 var comfortable_y=[INF,INF]
 var visible_shoe:int=stage.visible_footwear()
 for s in 2:
  var g=groups[s]
  var thigh=rig.get_bone_global_pose(g[0])
  var shin=rig.get_bone_global_pose(g[1])
  var ankle=rig.get_bone_global_pose(g[2])
  var ab=shin.origin-thigh.origin
  var bc=ankle.origin-shin.origin
  recorded_flex.append(ab.angle_to(bc))
  leg_lengths.append(Vector2(ab.length(),bc.length()))
  var knee_plane=ab-(ankle.origin-thigh.origin).normalized()*ab.dot((ankle.origin-thigh.origin).normalized())
  pole.append(knee_plane)
  var foot=(ankle.basis.orthonormalized()*rests[g[2]].inverse()).orthonormalized()
  var angles=foot.get_euler()
  var moving=w.lifted==s
  var solo_phase=smoothstep(.11,.34,w.sample_u)*(1.-smoothstep(.59,.92,w.sample_u)) if moving else 0.
  var li=w.step if moving else w.step+1
  var lj=w.step+2 if moving else w.step+1
  var a=w.landings[li]
  var b=w.landings[lj]
  var progress=support_progress if moving else 0.
  var place=a.lerp(b,progress)
  var side=1. if s==0 else -1.
  var width=lerpf(w.widths[li],w.widths[lj],progress)
  # Maintain the captured slope, with mild compression of toe-down angles
  # above 32 degrees. Preserve the captured heel-first touchdown.
  var pitch=angles.x*lerpf(.48,1.,w.route_gain)
  if pitch>.56:pitch=relax_flex(pitch,.56,.29)
  if live:
   # Tame the swing's toe-down extension (keeps a heel-first strike),
   # and avoid repeatedly rocking on the toes while pivoting in place.
   if pitch>.22:pitch=relax_flex(pitch,.22,.21)
   pitch*=lerpf(.62,1.,w.route_gain)
   if moving:pitch*=1.-.24*solo_phase
   pitch*=1.-.34*w.stop_blend
  var yaw=angle_difference(stage.spin,place.y)+angles.y*.55*solo_phase
  var roll=angles.z*.20
  foot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)
  foot_rot.append(foot)
  var extents=SOLES.pivots(visible_shoe,s)
  var rocker=Vector3(0.,-SOLES.depth(visible_shoe,s),lerpf(extents.x,extents.y,smoothstep(-.045,.045,pitch)))
  var local=rocker-(Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll))*rocker
  local=local.rotated(Vector3.UP,stage.spin+yaw)
  var anchor=Vector3(place.x,0.,place.z)+Vector3(side*width,0.,0.).rotated(Vector3.UP,place.y)
  var planar=Vector3(anchor.x+local.x,0.,anchor.z+local.z)
  var raise=(moving_lift*lerpf(.58,1.,w.route_gain) if moving else 0.)
  var target=Vector3(planar.x-stage.pivot.position.x,0.,planar.z-stage.pivot.position.z).rotated(Vector3.UP,-stage.spin)
  var neutral=idle_ankles[s]
  if (initiating or (live and w.step==0)) and mix<1.:
   # A blend from a neutral ankle in BODY coordinates slides as the
   # character translates. Anchor the outgoing idle pose to the room.
   var a0=w.landings[0]
   var at_start=Vector3(a0.x,0.,a0.z)+Vector3(neutral.x,0.,neutral.z).rotated(Vector3.UP,a0.y)
   var base=(at_start-Vector3(stage.pivot.position.x,0.,stage.pivot.position.z)).rotated(Vector3.UP,-stage.spin)
   neutral.x=base.x
   neutral.z=base.z
  targets[s]=neutral.lerp(target,mix)
  var actual_xz=(targets[s] as Vector3).rotated(Vector3.UP,stage.spin)+stage.pivot.position
  var desired_basis=foot_rot[s]*rests[g[2]]
  var clean_basis=idle_feet[s].slerp(desired_basis,mix)
  var world_delta=Basis(Vector3.UP,stage.spin)*clean_basis*rests[g[2]].inverse()
  var surface=SOLES.required_y(visible_shoe,s,world_delta,Vector2(actual_xz.x,actual_xz.z),stage.pivot.scale.y,w)
  var min_y=(surface-stage.pivot.position.y)/stage.pivot.scale.y
  targets[s].y=min_y+raise*mix
  floorlimit.append(min_y)
  var planar2=Vector2(thigh.origin.x-targets[s].x,thigh.origin.z-targets[s].z).length_squared()
  var desired_len=ab.length()+bc.length()-(.0041 if live else .0018)
  var free_y=targets[s].y+sqrt(maxf(.02,desired_len*desired_len-planar2))-thigh.origin.y
  if moving:
   # Spare a small amount of true aerial clearance while the foot crosses
   # a ridge, rather than forcing the pelvis away from its support leg.
   # Zero in contact phases; an intentional shared floor contact is stable.
   var air_reserve=clampf(-free_y,0.,.023)*solo_phase*.8
   targets[s].y+=air_reserve
   free_y+=air_reserve
  reachable_y[s]=desired_hip.y+free_y
  # Support-knee weight comes from the real take, but its deep capture
  # bend should not pull the whole skeleton down on tiny pivot steps.
  var captured=relax_flex(recorded_flex[s],deg_to_rad(14.),deg_to_rad(13.))
  var comfortable_len=ab.length_squared()+bc.length_squared()+2.*ab.length()*bc.length()*cos(captured)
  comfortable_y[s]=desired_hip.y+targets[s].y+sqrt(maxf(.02,comfortable_len-planar2))-thigh.origin.y
 # Bias to the support leg, then cross-fade through shared support so
 # swapping the leading foot cannot jump the hip height in one frame.
 var shared=1.-smoothstep(0.,.16,w.sample_u)*(1.-smoothstep(.81,1.,w.sample_u))
 var stance=lerpf(comfortable_y[1-w.lifted],(comfortable_y[0]+comfortable_y[1])*.5,shared*.72)
 var wanted=desired_hip.y+clampf(stance-desired_hip.y,-.044,.020)*lerpf(.52,.23,transition)
 if live:
  wanted=desired_hip.y+clampf(stance-desired_hip.y,-.028,.018)*lerpf(.40,.16,transition)
 if not tracked_height or w.weight<.08:pelvis_height=old_hip.y
 tracked_height=true
 pelvis_height=lerpf(pelvis_height,wanted,1.-exp(-stage.living.pose_dt*14.))
 # Reach has priority over pelvis styling; foot targets are never
 # translated to fake a comfortable pose. Blend the bound smoothly.
 var ceiling=minf(reachable_y[0],reachable_y[1])
 var allowed=pelvis_height-smoothmax(0.,pelvis_height-ceiling,.011)
 if live:
  # Do not let the tracked hips build up a latent upward correction
  # under a planted-leg reach limit. When the rear foot leaves, release
  # from the real rendered height rather than popping to the old target.
  pelvis_height=minf(pelvis_height,allowed+.0045)
 rig.set_bone_pose_position(hips,Vector3(desired_hip.x,allowed,desired_hip.z))
 for s in 2:
  var g=groups[s]
  var t=rig.get_bone_global_pose(g[0])
  var k=rig.get_bone_global_pose(g[1])
  var foot=rig.get_bone_global_pose(g[2])
  var dir=(targets[s]-t.origin).normalized()
  var l=leg_lengths[s]
  if s==w.lifted:
   # Preserve measured aerial knee extension when the shorter apartment
   # stride would otherwise pull the knee nearly straight mid-swing.
   var flex=relax_flex(recorded_flex[s],deg_to_rad(lerpf(36.,27.,maxf(transition,short_step))),deg_to_rad(lerpf(24.,17.,maxf(transition,short_step))))
   if live:
    # Preserve the characteristic measured swing flex, just cap its
    # non-linear amplification on short recovery steps and sharp turns.
    flex=relax_flex(recorded_flex[s],deg_to_rad(lerpf(31.,23.,short_step)),deg_to_rad(lerpf(22.,16.,short_step)))
   var c=l.x*l.x+l.y*l.y+2.*l.x*l.y*cos(flex)
   var lateral=Vector2(t.origin.x-targets[s].x,t.origin.z-targets[s].z).length_squared()
   var ideal=t.origin.y-sqrt(maxf(.02,c-lateral))
   var gate=smoothstep(.04,.30,w.sample_u)*(1.-smoothstep(.73,.98,w.sample_u))
   var corrected=lerpf(targets[s].y,ideal,.93*gate*mix)
   # Do not extend the knee into a V-shaped constraint while the toe
   # is still airborne. Leave part of the recorded clearance on a short
   # pivot and round the two competing envelopes before heel contact.
   var flight=smoothstep(.03,.20,w.sample_u)*(1.-smoothstep(.78,.965,w.sample_u))*mix
   var falling=smoothstep(.46,.68,w.sample_u)
   var cushion=moving_lift*lerpf(.32,.68,short_step)*flight*falling
   targets[s].y=smoothmax(floorlimit[s]+cushion,corrected,.002+.011*flight*falling)
   dir=(targets[s]-t.origin).normalized()
  var d=clampf(t.origin.distance_to(targets[s]),absf(l.x-l.y)+.001,l.x+l.y-.0003)
  var along=(l.x*l.x-l.y*l.y+d*d)/(2.*d)
  # A consistent anterior pole guards against knee flips at near-extension;
  # preserve captured out-of-plane knee tracking at all other times.
  var out=Vector3.BACK.rotated(Vector3.UP,(foot_rot[s] as Basis).get_euler().y*.5)
  var base=(out-dir*dir.dot(out)).normalized()
  var captured=pole[s]-dir*pole[s].dot(dir)
  var blend=.63*smoothstep(.015,.065,captured.length()) if base.dot(captured)>0 else 0.
  var side=base.lerp(captured.normalized(),blend).normalized()
  var knee=t.origin+dir*along+side*sqrt(maxf(.000001,l.x*l.x-along*along))
  var q=Quaternion((k.origin-t.origin).normalized(),(knee-t.origin).normalized())
  set_world(rig,g[0],Basis(q)*t.basis)
  k=rig.get_bone_global_pose(g[1])
  foot=rig.get_bone_global_pose(g[2])
  q=Quaternion((foot.origin-k.origin).normalized(),(targets[s]-k.origin).normalized())
  set_world(rig,g[1],Basis(q)*k.basis)
  var desired_basis=foot_rot[s]*rests[g[2]]
  set_world(rig,g[2],idle_feet[s].slerp(desired_basis,mix))
  # Corrective skin helpers are parallel to the primary shin/forearm bones.
  for pair in [[g[1],g[3]],[g[5],g[6]]]:
   var bone=pair[0]
   var helper=pair[1]
   var delta=rig.get_bone_rest(bone).basis.orthonormalized().inverse()*Basis(rig.get_bone_pose_rotation(bone))
   rig.set_bone_pose_rotation(helper,(rig.get_bone_rest(helper).basis.orthonormalized()*Basis.IDENTITY.slerp(delta,.5)).get_rotation_quaternion())
