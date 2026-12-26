extends RefCounted
var core85=ClassDB.instantiate("Motion85") if ClassDB.class_exists("Motion85") and not "--script85" in OS.get_cmdline_user_args() else null

# Seven guides across the back and an inner/outer pair at each temple.
# Store particles in world space so turning the model produces real inertia.
# First 11 lanes retain the authored layout. Lanes 11..17 are the loose
# outer layer. Short styles use only the original set.
const OUTER=11
const LANES=18
var active_lanes:=OUTER
var front_limit:float=1.
var back_limit:float=-1.
var sweep:=0.
var airflow:=Vector3.ZERO
var loose_hair:=false
var receivers91:Array[ShaderMaterial]=[]
var contacts91:=PackedVector4Array()
var pose91:=Transform3D.IDENTITY

func bind_shadows91(app):
 receivers91.clear()
 contacts91.resize(6)
 contacts91.fill(Vector4.ZERO)
 var body=app.mats.body[0]
 # Table generated from One's neutral body, with its original index order.
 var matches:bool=app.parts.body.mesh.surface_get_array_len(0)==21995
 body.set_shader_parameter("body_table91",matches)
 if matches:body.set_shader_parameter("wardrobe91",preload("res://data/studio/wardrobe91.res"))
 var a:=Vector4.ZERO
 var b:=Vector4.ZERO
 var slot:=0
 for key in ["shirt","Noir","Cloud","Haze","Rider","PinkCozyHoodie","Luna","shorts"]:
  var part:MeshInstance3D=app.parts.get(key)
  if part!=null and part.visible:
   if slot<4:a[slot]=1.
   else:b[slot-4]=1.
   if key!="shorts":
    for surface in part.mesh.get_surface_count():
     var mat=part.get_active_material(surface)
     if mat is ShaderMaterial and not receivers91.has(mat):receivers91.append(mat)
  slot+=1
 body.set_shader_parameter("outfit91a",a)
 body.set_shader_parameter("outfit91b",b)
 receivers91.append(body)
 receivers91.append(app.mats.body[1])
 for receiver in receivers91:receiver.set_shader_parameter("locks91",contacts91)

func shadow_point91(dst:int,index:int,pad:Vector3,radius:float):
 var p:=pose91*(rest[index]+shifts[index]+pad)
 contacts91[dst]=Vector4(p.x,p.y,p.z,radius)

func publish_shadows91():
 if not loose_hair or receivers91.is_empty():return
 for i in 2:
  var offset:=(7 if i==0 else 10)*ROWS
  shadow_point91(i*2,offset+1,Vector3.ZERO,.058)
  shadow_point91(i*2+1,offset+5,Vector3(0.,0.,-.022),.041)
 shadow_point91(4,3*ROWS+1,Vector3(0.,0.,.042),.148)
 shadow_point91(5,3*ROWS+5,Vector3(0.,0.,.047),.111)
 for receiver in receivers91:receiver.set_shader_parameter("locks91",contacts91)

var arm_bones:=PackedInt32Array()
var sleeves:=PackedVector4Array()
var sleeve_radius:=.06
var previous_axis:=Vector3.BACK
var flare:=PackedFloat32Array()
const ROWS=6
const COUNT=LANES*ROWS
const STEP=1./90.
const FRONT=7
const STIFFNESS=[77.,61.,128.,89.,245.]
var points:=PackedVector3Array()
var previous:=PackedVector3Array()
var rest:=PackedVector3Array()
var shifts:=PackedVector3Array()
# Same guide geometry and 90 Hz stepping: these factors change only when
# the selected hairstyle, fit or shape changes, not at every spring step.
var segment_lengths:=PackedFloat64Array()
var restoring_gains:=PackedFloat64Array()
var guide_radii:=PackedFloat64Array()
var retention:=PackedFloat32Array()
var frame_origin:=Vector3.ZERO
var last_origin:=Vector3.ZERO
var accumulator:=0.
var last_head:=Transform3D.IDENTITY
var last_chest:=Transform3D.IDENTITY
var ready:=false
var _diagnostic_rigid:=false
var head_index:int
var chest_index:int
var head_bind:Transform3D
var chest_bind:Transform3D
var material:ShaderMaterial
var fit:=Vector4.ZERO
# Couture hood contact, active only for the isolated Pink Cozy look.
var pink_hood_depth:=0.0
var contacts:=0
var length_scale:=1.

var style:=-1
var last_fit_input:PackedInt32Array=[]
const FIT_KEYS=["hair","length","face","volume","density","weight","chest","shoulder","arms","waist","rider","vest"]

func install(rig,mat):
 material=mat
 arm_bones.clear()
 for side in [".L",".R"]:
  arm_bones.append(rig.find_bone("UpperArm"+side))
  arm_bones.append(rig.find_bone("LowerArm"+side))
 sleeves.resize(4)
 head_index=rig.find_bone("Head")
 chest_index=rig.find_bone("Chest")
 head_bind=rig.get_bone_global_rest(head_index).affine_inverse()
 chest_bind=rig.get_bone_global_rest(chest_index).affine_inverse()
 for buffer in [points,previous,rest,shifts]:buffer.resize(COUNT)
 flare.resize(COUNT)
 retention.resize(COUNT);segment_lengths.resize(COUNT);restoring_gains.resize(COUNT);guide_radii.resize(COUNT)

func configure(state,pink_hood_active:bool=false):
 # Style, body fit and collars are the only inputs used to rebuild guides.
 # Color or another editor edit must not do the same preparation again.
 var sig=PackedInt32Array()
 for key in FIT_KEYS:sig.append(int(state.get(key,0)))
 sig.append(int(pink_hood_active))
 if sig==last_fit_input:return
 # A style/fit switch is a real boundary even between two rendered frames.
 publish_guides86()
 last_fit_input=sig
 ready=false # new guide lengths must not inherit old velocities
 var old_fit=fit
 style=state.hair
 loose_hair=style==0 or style==3
 active_lanes=LANES if style in [0,1,3] else OUTER
 material.set_shader_parameter("style",style)
 var factor=[1.,.75,.31,1.,.16][style]
 length_scale=(1.+(state.length-65)*.0046)*[1.,1.14,.46,1.08,.32][style]
 var length_delta=(65-state.length)*.002*factor
 material.set_shader_parameter("length_delta",length_delta)
 var face_width=.095*(state.face-45)/(45. if state.face<45 else 55.)
 material.set_shader_parameter("face_width",face_width)
 var volume=1.+(state.volume-40)*.0012
 var density=(state.density-48)*.002
 var weight=state.weight-38
 var bust=state.chest-50
 fit=Vector4(.115+weight*.00018,.153+weight*.0002+bust*.00062,
  .213+(state.shoulder-44)*.0004+(state.arms-50)*.00015,
  .087+weight*.00014+(state.waist-38)*.00014)
 if state.get("rider",false):fit+=Vector4(.030,.023,.024,.021)
 if state.vest==3:fit+=Vector4(.021,.022,.020,.023)
 if state.vest==4:fit+=Vector4(.074,.04,.043,.049)
 if state.vest==2:fit+=Vector4(.012,.014,.014,.012)
 # Upper-arm thickness varies independently of shoulder span.
 sleeve_radius=.058+.00018*(float(state.arms)-50.)+.00008*weight
 if state.vest==2:sleeve_radius+=.012
 if state.vest==3 or state.get("rider",false):sleeve_radius+=.015
 if state.vest==4 or pink_hood_active:sleeve_radius+=.024
 if fit!=old_fit:ready=false
 material.set_shader_parameter("garment",fit)
 pink_hood_depth=(.181+.022*clampf((float(state.weight)-38.)/62.,0.,1.)) if pink_hood_active else 0.
 # Conservative bounds of all contact surfaces, including the raised hood.
 front_limit=maxf(maxf(fit.y,.026)+.011,.067+maxf(0.,fit.z-.21))
 front_limit=maxf(front_limit,.086+.8*(pink_hood_depth-.181))+.00001
 back_limit=-maxf(maxf(maxf(fit.w,fit.x)+.014,.132),pink_hood_depth+.006)-.00001
 material.set_shader_parameter("pink_hood_depth",pink_hood_depth)
 for lane in active_lanes:
  var front=lane>=FRONT and lane<OUTER
  var side=-1. if lane<9 else 1.
  var outer=lane==7 or lane==10
  var spread=(lane%OUTER-3)/3.
  for row in ROWS:
   var u=row/5.
   var y=1.49-u*(.186 if front else .38)
   var fall=1.-smoothstep(1.13,1.56,y)
   var x=spread*(.126+.054*sin(u*PI*.82))
   var z=-.121-.033*sin(u*PI*1.25)+.045*spread*spread
   if front:
    x=side*(.097 if outer else .069)
    z=lerp(.027,.084,u)+(-.012 if outer else .016)
   # Serein: put guides inside the new fall so rest offsets do not add
   # the old straight style's collar clearance a second time.
   if style==0:
    if front:
     y=1.516-.349*u
     x=side*(.114 if outer else .085)
     z=.081+.092*smoothstep(.22,.80,u)-(.014 if outer else 0.)
    else:
     y=1.518-.478*u
     z=-.158-.023*sin(u*PI)+.028*spread*spread
   var p=Vector3(x,y,z)
   if style==2 and not front:
    p.y=1.5-.113*u
    p.z=-.131+.031*spread*spread
   if style==3:
    p.x+=.018*sin(u*13.+spread)*u
    if front:
     # Match the temple cards instead of simulating a guide inside
     # the collar, which pushes the visible lock forward a second time.
     p.y=1.493-.195*u
     p.z=.063+.094*smoothstep(.05,.96,u)
    else:
     p.z-=.024*u
   if front and style in [1,2,4]:p.y=1.48-.085*u
   p.x*=(1.+face_width*smoothstep(1.435,1.51,y))*(volume+fall*density)
   if style==0 or style==3:
    # Same length weighting as the shader. Seed the spring on the
    # free side of the garment, so static penetration is not also
    # published as a displacement on top of per-vertex contact.
    p.y+=smoothstep(0.,1.,u)*length_delta*(.47 if front else 1.)
   else:
    p.y+=fall*length_delta
   p.z*=volume
   if style==1 and not front:
    p=Vector3(.013*sin(u*6.),1.642+.058*sin(minf(PI,u*8.))-.45*pow(u,1.65),-.117-.106*sin(minf(PI*.5,u*4.4))+.019*sin(u*7.)*u)
    p.x+=spread*.025
    p.y+=u*u*length_delta
   if style==4 and not front:p=Vector3(spread*.02,1.685+.077*u,-.076-.091*u)
   var index=lane*ROWS+row
   if row>0 and (style==0 or style==3):
    p=resolve(p,front)
   rest[index]=p
   if row>0:
    segment_lengths[index]=rest[index].distance_to(rest[index-1])
    var rate=(135. if front else STIFFNESS[style])/length_scale
    # Outer locks are freer than the centre. Stable differences per bundle,
    # independent of frame rate, with shorter styles kept close to the head.
    var freedom:float=(.46 if outer else .22) if front else absf(spread)
    var flex:float=[1.,1.16,.45,.95,.12][style]
    var variation:float=sin(2.4*lane+.7)*.09
    restoring_gains[index]=rate*(1.+2.8/row)*(1.+variation-.19*freedom-.29*u*flex)
    retention[index]=clampf(.855+.065*u*flex+.018*freedom-.023*variation-(.026 if front else 0.),.82,.946)
    guide_radii[index]=(.008 if front else .014)*row*length_scale*(1.+u*flex*(.24+.26*freedom))

    if active_lanes==LANES:
     var loose:=lane>=OUTER
     var gain:float=(.22 if front else (1. if loose else .64))*smoothstep(.05,1.,u)
     # Keep roots stiff. Free ends carry angular momentum for longer.
     retention[index]=minf(.962,retention[index]+gain*(.029-.008*variation))
     restoring_gains[index]*=1.-gain*(.38+.12*variation)
     guide_radii[index]*=1.+gain*(1.55 if style!=1 else 1.18)
     flare[index]=0. if front else gain*(.79+.21*freedom)
     if loose_hair:
      # Damping ratio increases in the lower, denser layer. Keep a
      # slightly different natural period for each outer lock.
      var tip:=smoothstep(.2,1.,u)
      var drag:=.011 if loose else .024
      retention[index]-=tip*drag
      restoring_gains[index]*=1.+tip*(variation*1.35+(.03 if loose else .19))
      if not front:
       flare[index]*=(1.08 if loose else .81)
       guide_radii[index]*=1.-.12*tip
      else:
       flare[index]=.09*tip
    else:
     flare[index]=0.

 if core85!=null:
  core85.setup_hair(rest,segment_lengths,restoring_gains,guide_radii,retention,flare)

# Conservative depth envelope in the bind pose of Chest, in metres.
# The same profiles in the vertex shader catch gaps between guides.
func resolve(p:Vector3,front:bool) -> Vector3:
 var y:=p.y
 # Outside this band every collision weight is zero.
 if y<=.98 or y>=1.47:return p
 var x:=absf(p.x)
 if x>=fit.z+.046 and (pink_hood_depth<=0. or x>=.15):return p
 var width:=1.-smoothstep(fit.z-.015,fit.z+.046,x)
 var active:=width*smoothstep(.98,1.09,y)*(1.-smoothstep(1.39,1.47,y))
 var z:=p.z
 # A soft shoulder cap prevents lateral strands from entering sleeves.
 var shoulder:=0.
 if x>.085 and y>1.235 and y<1.43:
  shoulder=smoothstep(.085,.15,x)*width*smoothstep(1.235,1.34,y)*(1.-smoothstep(1.365,1.43,y))
 if front:
  var boundary:=lerpf(fit.y,.026,smoothstep(1.265,1.408,y))
  boundary*=1.-.52*smoothstep(.105,.18,absf(p.x))
  p.z=lerpf(z,maxf(z,maxf(boundary+.011,shoulder*(.067+maxf(0.,fit.z-.21)))),active)
 else:
  var depth:=lerpf(fit.w,fit.x,smoothstep(1.15,1.29,y))-.05*smoothstep(1.36,1.46,y)
  p.z=lerpf(z,minf(z,-maxf(depth+.014,shoulder*.132)),active)
 if pink_hood_depth>0.:
  if front and x>.075 and x<.15 and y>1.30 and y<1.44:
   var collar:=smoothstep(.075,.098,x)*(1.-smoothstep(.12,.15,x))*smoothstep(1.30,1.34,y)*(1.-smoothstep(1.40,1.44,y))
   p.z+=collar*maxf(0.,(.086+.8*(pink_hood_depth-.181))-p.z)
  elif not front and x<.115 and y>1.17 and y<1.40:
   var hood:= (1.-smoothstep(.065,.115,x))*smoothstep(1.17,1.22,y)*(1.-smoothstep(1.34,1.40,y))
   p.z-=hood*maxf(0.,p.z+pink_hood_depth+.006)
 if absf(p.z-z)>.00001:contacts+=1
 return p

func advance(head:Transform3D,chest:Transform3D,origin:=Vector3.ZERO) -> void:
 # Damping relative to the translating body avoids wind at constant speed.
 var travel:Vector3=origin-frame_origin
 frame_origin=origin
 # Low-pass the angular speed of the actual head including torso motion.
 # A bounded outward force rounds the arc, even through a yaw wrap.
 var axis_z:=head.basis.z
 var omega:=minf(8.,axis_z.distance_to(previous_axis)/STEP)
 previous_axis=axis_z
 sweep=lerpf(sweep,omega*omega,1.-exp(-STEP*14.))
 var outward:Vector3=head.basis*Vector3(0.,.042,-.174)*sweep
 if loose_hair:
  # Recover horizontal speed from the attenuated world-space translation.
  # Filter at the solver rate, so a change of render FPS cannot add wind.
  var wind:=(-travel/(.61*STEP)).limit_length(2.6)
  airflow=airflow.lerp(wind,1.-exp(-STEP*9.))
  var air_speed:=airflow.length()
  # Quadratic drag with a bounded vertical lift. Feed the same forces to
  # both solvers via the existing per-particle flare coefficients.
  outward+=airflow*(air_speed*1.32)+Vector3.UP*(.16*air_speed*air_speed)
 var local:=chest.affine_inverse()
 if core85!=null:
  var frame=core85.guides(points,previous,head,chest,local,travel,outward,fit,pink_hood_depth,active_lanes,-1.,shifts)
  if not frame.is_empty():
   points=frame[0];previous=frame[1];contacts+=frame[2]
   return
  core85=null
 for lane in active_lanes:
  var first:int=lane*ROWS
  var preceding_target:Vector3=head*rest[first]
  points[first]=preceding_target
  var front:bool=lane>=FRONT and lane<OUTER
  var parent:=points[first]
  for i in range(first+1,first+ROWS):
   var target:=head*rest[i]
   var p:=points[i]
   var velocity:=travel+(p-previous[i]-travel)*retention[i]
   previous[i]=p
   var parent_offset:=parent-preceding_target
   preceding_target=target
   var restoring:=(target-p+parent_offset*.27)*restoring_gains[i]
   p+=velocity+(restoring+Vector3.DOWN*1.8+outward*flare[i])*STEP*STEP
   # Limit strain during fast swipes. Keep the roots rigid.
   var offset:=p-target
   var radius:=guide_radii[i]
   var distance:=offset.length()
   if distance>radius*.78:
    var excess:=distance-radius*.78
    p=target+offset*((radius*.78+excess/(1.+excess/(radius*.22)))/distance)
   var axis:=p-parent
   if axis.length_squared()>.0000001:
    p=p.lerp(parent+axis.normalized()*segment_lengths[i],.84)
   var relative:=local*p
   if (relative.z<front_limit if front else relative.z>back_limit):
    relative=resolve(relative,front)
   var corrected:=chest*relative
   if corrected.distance_squared_to(p)>.000001:
    previous[i]=previous[i].lerp(corrected,.28)
   points[i]=corrected
   parent=corrected

var _projection_pending86:=false

# Live endpoints in the same chest space as the garment. One upload for
# both sides, including fixture poses applied after the normal animation.
func update_sleeves(rig:Skeleton3D,chest_pose:Transform3D)->void:
 if not loose_hair:return
 var local:=chest_pose.affine_inverse()
 for i in 4:
  var bone:=arm_bones[i]
  if bone<0:
   sleeves[i]=Vector4.ZERO
   continue
  var p:=local*rig.get_bone_global_pose(bone).origin
  sleeves[i]=Vector4(p.x,p.y,p.z,sleeve_radius*(.69 if i%2 else 1.))
 material.set_shader_parameter("sleeves",sleeves)

func update(rig:Skeleton3D,spin:float,dt:float,simulate:=true,defer_projection:=false) -> void:
 var head_pose:=rig.get_bone_global_pose(head_index)*head_bind
 var chest_pose:=rig.get_bone_global_pose(chest_index)*chest_bind
 pose91=head_pose
 update_sleeves(rig,chest_pose)
 if not simulate:
  publish_guides86()
  # Preserve bone attachment but submit no world-space guide behaviour.
  if not _diagnostic_rigid:
   var neutral:=PackedVector3Array()
   neutral.resize(COUNT)
   material.set_shader_parameter("guide",neutral)
   contacts91.fill(Vector4.ZERO)
   for receiver in receivers91:receiver.set_shader_parameter("locks91",contacts91)
   _diagnostic_rigid=true
  material.set_shader_parameter("head_in_chest",chest_pose.affine_inverse()*head_pose)
  material.set_shader_parameter("chest_pose",chest_pose)
  return
 if _diagnostic_rigid:
  _diagnostic_rigid=false
  ready=false # resume from this current pose rather than an old world-space spring
 var origin:Vector3=rig.global_position if rig.is_inside_tree() else Vector3.ZERO
 origin.y=0.
 var turn:=Transform3D(Basis(Vector3.UP,spin),origin*.61)
 var head:=turn*head_pose
 var chest:=turn*chest_pose
 contacts=0
 if not ready or dt>.15 or last_origin.distance_squared_to(turn.origin)>.0625:
  sweep=0.
  airflow=Vector3.ZERO
  previous_axis=head.basis.z
  frame_origin=turn.origin
  for i in COUNT:
   points[i]=head*rest[i]
   previous[i]=points[i]
  last_head=head
  last_chest=chest
  accumulator=0.
  ready=true
  advance(head,chest,turn.origin)
 else:
  accumulator+=dt
  while accumulator>=STEP:
   accumulator-=STEP
   var t:float=clampf(1.-accumulator/dt,0.,1.)
   advance(last_head.interpolate_with(head,t),last_chest.interpolate_with(chest,t),last_origin.lerp(turn.origin,t))
 last_origin=turn.origin
 last_head=head
 last_chest=chest
 # Contacts and Verlet state above still advance on every physics tick. Only
 # the predicted shader offsets may wait for the final tick before drawing.
 _projection_pending86=true
 if not defer_projection or core85!=null:publish_guides86()
 material.set_shader_parameter("head_in_chest",chest_pose.affine_inverse()*head_pose)
 material.set_shader_parameter("chest_pose",chest_pose)

func publish_guides86() -> void:
 if not _projection_pending86:return
 _projection_pending86=false
 # Predict the remainder of this render frame without advancing the
 # fixed-step state. Reproject against the current moving shirt.
 var inverse:=last_head.affine_inverse()
 var chest:=last_chest
 var local:=chest.affine_inverse()
 var interpolation:float=accumulator/STEP
 if core85!=null:
  var frame=core85.guides(points,previous,inverse,chest,local,Vector3.ZERO,Vector3.ZERO,fit,pink_hood_depth,active_lanes,interpolation,shifts)
  shifts=frame[0];contacts+=frame[1]
 else:
  for lane in active_lanes:
   var first:=lane*ROWS
   var front:=lane>=FRONT and lane<OUTER
   for i in range(first+1,first+ROWS):
    var predicted:=points[i]+(points[i]-previous[i])*interpolation
    var relative:=local*predicted
    if (relative.z<front_limit if front else relative.z>back_limit):
     relative=resolve(relative,front)
    var visible:=chest*relative
    shifts[i]=inverse*visible-rest[i]
  # Keep the sheet continuous across the back: bound shear around each
  # layer's centre before interpolation; the garment shader runs afterwards.
  if active_lanes==LANES:
   for row in range(1,ROWS):
    for layer in 2:
     var start:=layer*OUTER*ROWS+row
     var center:=shifts[start+3*ROWS]
     for lane in 7:
      if lane==3:continue
      var i:=start+lane*ROWS
      var diff:=shifts[i]-center
      shifts[i]=center+diff*.42+diff.limit_length(.006*row)*.58
 # Bound separation between corresponding layers after native or script
 # projection. Leave the solver velocities untouched. Inner locks carry
 # more mass, so the veil absorbs most of the correction.
 if loose_hair:
  for lane in FRONT:
   for row in range(2,ROWS):
    var i:=lane*ROWS+row
    var j:=i+OUTER*ROWS
    var gap:=shifts[j]-shifts[i]
    var limit:=.007*row*length_scale
    if gap.length_squared()<=limit*limit:continue
    var dist:=gap.length()
    var excess:=dist-limit
    var correction:=gap*((excess-excess/(1.+excess/(.42*limit)))/dist)
    shifts[i]+=correction*.23
    shifts[j]-=correction*.77
 material.set_shader_parameter("guide",shifts)
 publish_shadows91()

# When an apartment fixture poses the rig after the spring step, correct only
# the attachment transforms; do not advance the spring a second time.
func refresh_attachment(rig: Skeleton3D) -> void:
 if material==null or head_index<0 or chest_index<0:return
 var head_pose:Transform3D=rig.get_bone_global_pose(head_index)*head_bind
 var chest_pose:Transform3D=rig.get_bone_global_pose(chest_index)*chest_bind
 pose91=head_pose
 update_sleeves(rig,chest_pose)
 if not _diagnostic_rigid:publish_shadows91()
 material.set_shader_parameter("head_in_chest",chest_pose.affine_inverse()*head_pose)
 material.set_shader_parameter("chest_pose",chest_pose)
