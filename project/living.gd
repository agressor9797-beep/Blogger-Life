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
var device=preload("res://phone.gd").new()

func window(t,start,end,fade):
 return smoothstep(start,start+fade,t)*(1.-smoothstep(end-fade,end,t))

func update(t,dt,enabled):
 activity=move_toward(activity,float(enabled),dt*1.4)
 var phase=fposmod(t,36.)
 shift=.82-1.74*window(phase,5.,16.,1.9)-1.54*window(phase,23.,33.,2.2)
 shift+=.055*sin(.91*t)
 shift=lerpf(shift,walk.sway,walk.weight)
 var blend=smoothstep(0.,1.,activity)
 tidy=blend*window(phase,6.,9.4,.95)
 phone=blend*window(phase,16.8,23.,1.22)
 attention=blend*window(phase,17.3,22.6,.85)
 smile=blend*window(phase,19.,22.4,.75)
 tap=window(phase,18.6,19.1,.22)+window(phase,20.8,21.4,.26)

# Roll the pelvis towards the unloaded leg. Solve each chain back to its
# original ankle, taking the rest bend and the editor's leg scale into account.
func support(stage):
 var rig=stage.rig
 var scale=stage.morphs.leg_scale
 var roll=Basis(Vector3.UP,walk.pelvis)*Basis(Vector3.BACK,.047*shift)
 var hips=rig.find_bone("Hips")
 var x=.053*shift
 var drop=.0015+.0044*abs(shift)+x*x/(1.64*scale)
 # Lower the pelvis enough to reach the planted ankle across a stride.
 for foot in walk.feet:
  drop=maxf(drop,.003+absf(shift)*.006+((absf(foot.x)+absf(x))**2+(absf(foot.z)+.093*absf(walk.pelvis))**2)/(1.56*scale)-foot.y)
 # Smoothly meet the leg reach limit rather than snapping to a straight knee.
 var loading=.007*walk.weight+walk.load_depth
 drop=.5*(drop+loading+sqrt((drop-loading)**2+.000028*walk.weight))
 var offset=Vector3(x,.82*(scale-1.)-drop,0)
 rig.set_bone_pose_position(hips,rig.get_bone_rest(hips).origin+offset)
 stage.apply_joint_rotation(hips,roll)
 var a=Vector3(0,-.430,.017)
 var b=Vector3(0,-.390,-.017)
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

func arm(stage,s,t,clearance,breath,move):
 var side=".L" if s==1 else ".R"
 var reach=phone if s==-1 else 0.
 var brush=tidy if s==1 else 0.
 var stroke=sin((t-6.)*2.65)
 var spread=.172+clearance+.013*breath+.026*s*shift
 spread=lerpf(spread,.065+clearance+.024*stroke,brush)
 var upper=Basis(Vector3.RIGHT,-.09-.037*move+s*walk.swing*1.14-brush*(.23+.09*stroke))*Basis(Vector3.BACK,-s*(PI/2.-spread))
 var bend=-s*(.24+.084*walk.stride*walk.weight-.42*s*walk.follow+.046*move+.044*s*shift+.19*brush)
 var elbow=Basis(Vector3(0,1,.23).normalized(),bend)
 var wrist=Basis(Vector3.BACK,-s*(.105+.026*move+.16*brush+.17*s*(walk.swing-walk.follow)))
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
 stage.apply_joint_rotation(rig.find_bone("UpperArm"+side),upper)
 stage.apply_joint_rotation(rig.find_bone("LowerArm"+side),elbow)
 stage.apply_joint_rotation(rig.find_bone("Elbow"+side),Basis.IDENTITY.slerp(elbow,.5))
 stage.apply_joint_rotation(rig.find_bone("Hand"+side),wrist)
 var curl=.144+.032*sin(1.53*t+s)-.072*brush
 for finger in ["Thumb","Index","Middle","Ring","Little"]:
  var amount=curl
  if finger=="Thumb":amount=.53*curl+reach*(.32+.23*tap)
  else:amount=lerpf(amount,.06 if finger!="Little" else .21,reach)
  for segment in 3:
   stage.pose(finger+str(segment+1)+side,Vector3.BACK,-s*amount*[.8,1.,.58][segment])
  curl+=.032
