extends RefCounted

# Times in seconds. Holds are separated by eased changes of support.
var walk=preload("res://walk.gd").new()
var shift=0.
var phone=0.
var tidy=0.
var smile=0.
var tap=0.
var attention=0.
var activity=0.
var pose_dt=1./60.
var hip_drop=0.
var gait_pose=false
var device=preload("res://phone.gd").new()

func window(t,start,end,fade):
 return smoothstep(start,start+fade,t)*(1.-smoothstep(end-fade,end,t))

var shoulder_breath:=0.
var counterbalance:=0.
var gesture_time:=0.

func breathe(t:float,dt:float)->float:
 # A shorter inhale, a quiet rest and a slower, delayed clavicle response.
 var phase:=fposmod(t*1.49+.26*sin(.62*t)+.34*sin(.33*t),TAU)/TAU
 var depth:=.89+.11*sin(.49*t+.3)
 var breath:=depth*(2.*smoothstep(0.,.39,phase)*(1.-smoothstep(.39,.94,phase))-1.)
 shoulder_breath=lerpf(shoulder_breath,breath,1.-exp(-dt*7.5))
 return breath

func update(t,dt,enabled):
 pose_dt=dt
 activity=move_toward(activity,float(enabled),dt*1.4)
 # Independent clocks keep weight changes out of lockstep with the phone.
 # Both clocks advance monotonically; their argument is the stage timeline.
 gesture_time=t+1.6*sin(.119*t)
 var phase=fposmod(gesture_time,36.)
 var support_phase=fposmod(t+1.35*sin(.253*t)+.84*sin(.41*t),15.8)
 var transfer=window(support_phase,3.8,13.2,2.1)
 var strength=.77+.13*sin(.57*t+.6)
 var release=.19*window(support_phase,7.,10.5,1.45)
 var standing=strength*(1.-2.*transfer)+release+.038*sin(.91*t)
 shift=lerpf(standing,walk.sway,walk.weight)
 # Follow the pelvis with a slight delay, but hand gait straight to mocap.
 counterbalance=lerpf(counterbalance,shift,1.-exp(-dt*6.))
 var blend=smoothstep(0.,1.,activity)
 tidy=blend*window(phase,6.,9.4,.95)
 phone=blend*window(phase,16.8,23.,1.22)
 attention=blend*window(phase,17.3,22.6,.85)
 smile=blend*window(phase,19.,22.4,.75)
 tap=window(phase,18.6,19.1,.22)+window(phase,20.8,21.4,.26)

# Compact C2 envelope: exact max for well-separated values and a
# small continuous safe margin where competing reach limits exchange.
func rounded_max(a:float,b:float,width:float)->float:
 var d=a-b
 if absf(d)>=width:return maxf(a,b)
 var q=d/width
 var q2=q*q
 var smooth_abs=width*(.375+.75*q2-.125*q2*q2)
 return .5*(a+b+smooth_abs)

# Roll the pelvis towards the unloaded leg. Solve each chain back to its
# original ankle, taking the rest bend and the editor's leg scale into account.
func support(stage):
 var rig=stage.rig
 var scale=stage.morphs.leg_scale
 var roll=Basis(Vector3.UP,walk.pelvis)*Basis(Vector3.BACK,.047*shift)
 var hips=rig.find_bone("Hips")
 var x=.053*shift
 var drop=.0015+.0044*abs(shift)+x*x/(1.64*scale)
 var z=walk.hip_ahead*walk.weight
 var a=Vector3(0,-.430,.017)
 var b=Vector3(0,-.390,-.017)
 var rest_height=.82*(scale-1.)
 if walk.weight>0.:
  # Use the exact two-link reach, not an approximate max of absolute
  # distances. This avoids a hard hand-off and the acos singularity.
  # Only the hips move; the ankle targets never undergo temporal lerp.
  var limits=Vector2.ZERO
  for i in 2:
   var bone=rig.find_bone("Thigh"+(".L" if i==0 else ".R"))
   var anchor=rig.get_bone_global_rest(bone).origin-rig.get_bone_global_rest(hips).origin
   var foot=walk.feet[i]+anchor-roll*anchor
   var reach2=(a.length_squared()+b.length_squared()+2.*a.length()*b.length()*cos(walk.knee_floor[i]*walk.weight))*scale*scale
   var vertical=sqrt(maxf(.025,reach2-(foot.x-x)**2-(foot.z-z)**2))
   limits[i]=.82+rest_height-foot.y-vertical
  var width=.004+.020*walk.weight
  var loading=drop+.005*walk.weight+walk.load_depth
  var reach=rounded_max(limits.x,limits.y,width)
  var desired=rounded_max(reach,loading,width)
  if not gait_pose:
   hip_drop=drop
   gait_pose=true
  # Retain smooth pelvis support as the rising swing foot relinquishes
  # the reach limit. Lowering to keep a leg reachable is safety-critical,
  # so the exact limit is still enforced after the filter.
  var follow_rate=18. if desired>hip_drop else 7.4
  hip_drop=lerpf(hip_drop,desired,1.-exp(-pose_dt*follow_rate))
  var tracked=lerpf(drop,hip_drop,smoothstep(0.,.45,walk.weight))
  drop=rounded_max(reach,tracked,width)
 else:
  # Preserve the original standing pose outside gait.
  drop=maxf(drop,.003+absf(shift)*.006+x*x/(1.56*scale))
  hip_drop=drop
  gait_pose=false
 var offset=Vector3(x,rest_height-drop,z)
 rig.set_bone_pose_position(hips,rig.get_bone_rest(hips).origin+offset)
 stage.apply_joint_rotation(hips,roll)
 for side in [".L",".R"]:
  var thigh=rig.find_bone("Thigh"+side)
  var anchor=rig.get_bone_global_rest(thigh).origin-rig.get_bone_global_rest(hips).origin
  var leg=0 if side==".L" else 1
  var goal=(a+b+walk.feet[leg]-offset+anchor-roll*anchor)/scale
  var cosine=(goal.length_squared()-a.length_squared()-b.length_squared())/(2.*a.length()*b.length())
  var flex=acos(clampf(cosine,-1.,1.))-a.angle_to(b)
  var shin=Basis(Vector3.RIGHT,flex)
  var thigh_world=Basis(Quaternion((a+shin*b).normalized(),goal.normalized()))
  # Direct the kneecap partway towards the planted toe on turns.
  thigh_world=Basis(goal.normalized(),-.52*walk.twist[leg])*thigh_world
  stage.apply_joint_rotation(thigh,roll.inverse()*thigh_world)
  stage.pose("Shin"+side,Vector3.RIGHT,flex)
  stage.pose("Knee"+side,Vector3.RIGHT,.5*flex)
  stage.apply_joint_rotation(rig.find_bone("Foot"+side),(thigh_world*shin).inverse()*Basis(Vector3.UP,walk.twist[leg])*Basis(Vector3.RIGHT,walk.pitch[leg]))

const FINGER_NAMES=["Thumb","Index","Middle","Ring","Little"]
const FLEX=[.84,1.14,.62]
const THUMB_FLEX=[.65,.88,.52]
# Per-rig bindings, in the same L/R, digit, segment order as the model.
var finger_ids:=PackedInt32Array()
var finger_axes:=PackedVector3Array()
var finger_rest:Array[Quaternion]=[]
var arm_ids:=PackedInt32Array()
var bound_rig_id:=0

func arm(stage,s,t,clearance,breath,move):
 if stage.rig.get_instance_id()!=bound_rig_id:
  bound_rig_id=stage.rig.get_instance_id()
  arm_ids.clear();finger_ids.clear();finger_axes.clear();finger_rest.clear()
  for suffix in [".L",".R"]:
   for bone in ["UpperArm","LowerArm","Elbow","Hand"]:
    arm_ids.append(stage.rig.find_bone(bone+suffix))
   for digit in FINGER_NAMES:
    for joint in 3:
     var id:int=stage.rig.find_bone(digit+str(joint+1)+suffix)
     finger_ids.append(id)
     finger_axes.append((stage.rig.get_bone_global_rest(id).basis.inverse()*Vector3.BACK).normalized())
     finger_rest.append(stage.rig.get_bone_rest(id).basis.get_rotation_quaternion())
 var finger_index:=0 if s==1 else 15
 var arm_base:=0 if s==1 else 4
 var reach=phone if s==-1 else 0.
 var brush=tidy if s==1 else 0.
 var stroke=sin((gesture_time-6.)*2.65)
 var spread=.172+clearance+.021*(1.-maxf(brush,reach))+.013*breath+.026*s*shift
 spread=lerpf(spread,.065+clearance+.024*stroke,brush)
 var free=(1.-maxf(brush,reach))*(1.-walk.weight)
 var settle=sin(.87*t+1.4*s+.24*sin(.57*t))
 var idle_move=move*(1.-.83*walk.weight)+free*(.72*settle-.47*s*shift)
 spread+=free*(.012*settle+.012*s*shift)
 var side_gain=1.0 if s==-1 else .92
 var upper=Basis(Vector3.RIGHT,-.09-.037*idle_move+s*walk.swing*side_gain-brush*(.23+.09*stroke))*Basis(Vector3.BACK,-s*(PI/2.-spread))
 var bend=-s*(.24+.066*walk.stride*walk.weight-.52*s*walk.follow+.046*idle_move+.044*s*shift+.19*brush+.054*free*sin(.87*t+1.4*s-.33))
 var elbow=Basis(Vector3(0,1,.23).normalized(),bend)
 var wrist=Basis(Vector3.RIGHT,s*walk.follow*.16)*Basis(Vector3.BACK,-s*(.105+.026*idle_move+.16*brush+.17*s*(walk.swing-walk.follow)))
 if reach>0.:
  var raised=Basis(Vector3.RIGHT,-.69-.025*breath)*Basis(Vector3.BACK,1.54)
  var fore=Basis(Vector3(-.43,-.62,-.66).normalized(),Vector3.BACK,Vector3.ZERO)
  fore.z=fore.x.cross(fore.y).normalized()
  fore.y=fore.z.cross(fore.x)
  var grip=Basis(Vector3.RIGHT,.32+.06*tap)*Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT)
  upper=upper.slerp(raised,reach)
  elbow=elbow.slerp(raised.inverse()*fore,reach)
  wrist=wrist.slerp(fore.inverse()*grip,reach)
 var rig=stage.rig
 stage.apply_joint_rotation(arm_ids[arm_base+0],upper)
 stage.apply_joint_rotation(arm_ids[arm_base+1],elbow)
 stage.apply_joint_rotation(arm_ids[arm_base+2],Basis.IDENTITY.slerp(elbow,.5))
 stage.apply_joint_rotation(arm_ids[arm_base+3],wrist)
 var curl=.143+.022*sin(1.53*t+s)-.065*brush
 for finger in FINGER_NAMES:
  var amount:float
  if finger=="Thumb":amount=.39*curl+reach*(.32+.23*tap)
  else:amount=lerpf(curl+free*.027*sin(t*1.12+s+curl*12.),.06 if finger!="Little" else .21,reach)
  var flex=FLEX if finger!="Thumb" else THUMB_FLEX
  for segment in 3:
   rig.set_bone_pose_rotation(finger_ids[finger_index],finger_rest[finger_index]*Quaternion(finger_axes[finger_index],-s*amount*flex[segment]))
   finger_index+=1
  curl+=.036
