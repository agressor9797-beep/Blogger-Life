extends RefCounted
## Айвори is a whole outfit. Mount both pieces on One's existing Skin and
## Skeleton3D, and reuse the exact same morph binding mechanism as Aster.
## No second rig, physics sim, body alteration, or shader masking.
const SKU:="ivory"
const NAMES:=["IvoryTop","IvoryShort"]
const ASSET_PATH:="res://data/ivory96/"
var pieces:Array[MeshInstance3D]=[]
var ready:=false
# Additional shapes deform garments only; One's original blend channels,
# skeleton and motion never receive corrective writes.
var corrective:Dictionary={}
var body_shapes:Dictionary={}
var active_pose_values:Dictionary={}
var banks:Array=[]
var _turn_until:float=-1.
const POSE_LABELS:={"desk":"IvoryPoseDesk","fridge":"IvoryPoseFridge","rest":"IvoryPoseRest","bed_enter":"IvoryPoseBedIn","bed":"IvoryPoseBed","bed_exit":"IvoryPoseBedOut","pivot":"IvoryPosePivot"}

func install(app):
 var body:MeshInstance3D=app.parts.body
 var meshes:Array[ArrayMesh]=[]
 for key in NAMES:
  var source:String=ASSET_PATH+str(key)+".res"
  if not ResourceLoader.exists(source):
   push_warning("Айвори недоступен: отсутствует "+source)
   return
  var mesh=load(source)
  if not mesh is ArrayMesh or mesh.get_surface_count()==0:
   push_warning("Айвори недоступен: повреждён "+source)
   return
  meshes.append(mesh)
 for i in NAMES.size():
  var item:=MeshInstance3D.new()
  item.name=NAMES[i]
  item.mesh=meshes[i]
  body.get_parent().add_child(item)
  item.transform=body.transform
  item.skin=body.skin
  item.skeleton=body.skeleton
  item.extra_cull_margin=.52
  # Each surface already contains the approved fabric, band or hardware.
  # Do not replace those with Aster's shader or dye.
  item.visible=false
  pieces.append(item)
  for n in item.mesh.get_blend_shape_count():
   var key:=str(item.mesh.get_blend_shape_name(n))
   if app.morphs.defaults.has(key) or key in ["chestCompact","lips_min63","nose_min63"]:
    app.morphs.bindings.append([item,n,key])
   elif key.begins_with("IvoryPose") or key.begins_with("IvoryFit") or key.begins_with("ivoryShortPose_") or key.begins_with("ivoryTopPose_"):
    if not corrective.has(key):corrective[key]=[]
    corrective[key].append([item,n])
 for i in body.mesh.get_blend_shape_count():
  body_shapes[str(body.mesh.get_blend_shape_name(i))]=i
 _load_pose_bank(app,ASSET_PATH+"short_pose_bank.json")
 _load_pose_bank(app,ASSET_PATH+"top_pose_bank.json")
 ready=true

func selected(app)->bool:
 return ready and app.state.get("outfit","aster")==SKU

func dress(app):
 var show_outfit:bool=selected(app) and not app.towel_visible
 for part in pieces:part.visible=show_outfit
 if not show_outfit:
  _write_pose_values({})
  return
 _apply_fit(app)
 # Fitting-room and mirror snapshots are synchronous: recalculate corrections
 # for the current skeleton before they freeze the visible meshes.
 var action:Variant=null
 if is_instance_valid(app.roam):action=app.roam.career_actions
 update_pose(app,action)

func _write(name:String,v:float)->void:
 for binding in corrective.get(name,[]):
  var part:MeshInstance3D=binding[0]
  var index:int=binding[1]
  if absf(part.get_blend_shape_value(index)-v)>.0001:
   part.set_blend_shape_value(index,v)

func _apply_fit(app)->void:
 # Original normalized morph values are authoritative, including nonlinear
 # slider endpoints. Corrective targets are never driven by negative changes.
 var weights:Dictionary={}
 var body:MeshInstance3D=app.parts.body
 for key in ["muscle","shoulder","arms","weight","waist"]:
  weights[key]=maxf(0.,body.get_blend_shape_value(body_shapes[key])) if body_shapes.has(key) else 0.
 _write("IvoryFitAthletic",clampf(maxf(weights.muscle,maxf(weights.shoulder,weights.arms)),0.,1.))
 _write("IvoryFitFull",clampf(maxf(weights.weight,weights.waist),0.,1.))

func _load_pose_bank(app,path:String)->void:
 # Precomputed small fitting bank, not a second animation or skin. Its rows
 # may be empty (a known pose already fits the base garment). Validate once.
 var raw:Variant=null
 if ResourceLoader.exists(path,"JSON"):
  var resource=load(path)
  if resource is JSON:raw=resource.data
 elif FileAccess.file_exists(path):
  raw=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not raw is Dictionary:return
 var binds:Variant=raw.get("binds")
 var rows:Variant=raw.get("rows")
 if not binds is Array or not rows is Array or binds.is_empty() or binds.size()>12 or rows.size()>256:return
 var skin:Skin=app.parts.body.skin
 var ids:Array[int]=[]
 var bind_poses:Array[Transform3D]=[]
 for value in binds:
  if not (value is float or value is int):return
  var i:int=int(value)
  if i<0 or i>=skin.get_bind_count():return
  var b:int=skin.get_bind_bone(i)
  if skin.get_bind_name(i)!=&"":b=app.rig.find_bone(skin.get_bind_name(i))
  if b<0:return
  ids.append(b);bind_poses.append(skin.get_bind_pose(i))
 var groups:Dictionary={}
 var labels:Dictionary={"bed_enter":"bed_sequence","bed":"bed_sequence","bed_exit":"bed_sequence",
  "turn_left_walk":"pivot","turn_right_walk":"pivot","turn_left":"pivot","turn_right":"pivot","left-turn":"pivot","reverse-turn":"pivot","right-turn":"pivot","walk_turn":"pivot"}
 for row in rows:
  if not row is Dictionary or not row.get("label") is String or not row.get("name") is String:continue
  var name:String=row.name
  if not name.is_empty() and not corrective.has(name):continue
  var signature:Variant=row.get("signature")
  if not signature is Array or signature.size()!=12*ids.size():continue
  var valid:=true
  for value in signature:
   if not (value is float or value is int) or not is_finite(float(value)):valid=false;break
  if not valid:continue
  var label:String=str(labels.get(row.label,row.label))
  if not groups.has(label):groups[label]=[]
  groups[label].append([name,PackedFloat32Array(signature)])
 if not groups.is_empty():banks.append({"ids":ids,"bind_poses":bind_poses,"groups":groups,"top":path.ends_with("top_pose_bank.json")})

func _recorded_signature(app,bank:Dictionary)->PackedFloat32Array:
 # Same mesh-space skin matrices as the authoring capture. They remove
 # arbitrary world translation and camera direction from the fit selector.
 var body:MeshInstance3D=app.parts.body
 var rig:Skeleton3D=app.rig
 var rel:Transform3D=body.global_transform.affine_inverse()*rig.global_transform
 var result:=PackedFloat32Array()
 for i in bank.ids.size():
  var t:Transform3D=rel*rig.get_bone_global_pose(bank.ids[i])*bank.bind_poses[i]
  var b:=t.basis
  result.append_array(PackedFloat32Array([b.x.x,b.y.x,b.z.x,t.origin.x,b.x.y,b.y.y,b.z.y,t.origin.y,b.x.z,b.y.z,b.z.z,t.origin.z]))
 return result

func _bank_values(app,bank:Dictionary,label:String,targets:Dictionary)->void:
 var group: String="bed_sequence" if label.begins_with("bed") else label
 var rows:Array=bank.groups.get(group,[])
 if rows.is_empty():return
 var sig:=_recorded_signature(app,bank)
 var first:Array=[]
 var second:Array=[]
 var d1:=INF;var d2:=INF
 for row in rows:
  var signature:PackedFloat32Array=row[1]
  var distance:=0.
  for i in sig.size():
   var dx:=sig[i]-signature[i]
   # Translation in bind-space is also meaningful (cushion/leg position),
   # but orientation dominates the deformation.
   distance+=dx*dx*(2. if i%4==3 else 1.)
  if distance<d1:
   second=first;d2=d1;first=row;d1=distance
  elif distance<d2:
   second=row;d2=distance
 if first.is_empty():return
 var w:=1.
 if not second.is_empty() and d1>.000000001:w=d2/maxf(.000000001,d1+d2)
 # A dominant near-exact sample should not leak into distant neighbours.
 if w>.998:w=1.
 # Turn anchors are narrowly gated by actual movement *and* actual local
 # bone configuration, since a sampled left turn is not a generic walk.
 var gain:float=(1.-smoothstep(.12,.45,d1)) if group=="pivot" else 1.
 if not str(first[0]).is_empty():targets[first[0]]=w*gain
 if w<1. and not second.is_empty() and not str(second[0]).is_empty():
  targets[second[0]]=float(targets.get(second[0],0.))+(1.-w)*gain

func _write_pose_values(values:Dictionary)->void:
 # Only write changed, currently active garments. Zero channels do not
 # issue new blend-shape updates per frame.
 for name in active_pose_values:
  if not values.has(name):_write(name,0.)
 for name in values:_write(name,clampf(float(values[name]),0.,1.))
 active_pose_values=values

func update_pose(app,action:Variant=null)->void:
 if not ready:return
 if not selected(app) or app.towel_visible:
  if not active_pose_values.is_empty():_write_pose_values({})
  _turn_until=-1.
  return
 if corrective.is_empty() or app.diagnostic_no_morph_writes50:return
 var wanted:Dictionary={}
 var label:=""
 var intensity:=0.
 var gait_weight:float=app.living.walk.weight
 # Ordinary captured walk remains the approved uncorrected garment.
 var idle_weight:=1.-smoothstep(.06,.58,gait_weight)
 if action!=null:
  var desk=action.desk_motion
  var bed=action.bed_motion
  if desk.active():
   label="desk";intensity=smoothstep(.002,.25,float(desk.progress))
  elif not bed.phase.is_empty():
   label=String(bed.phase)
   if label=="bed_enter":
    intensity=smoothstep(.004,.09,float(bed.progress))
    var settled:=smoothstep(.84,1.,float(bed.progress))
    wanted["IvoryPoseBed"]=intensity*settled
    intensity*=1.-settled
   elif label=="bed":
    intensity=1.
   elif label=="bed_exit":
    var getting_up:=1.-float(bed.progress)
    intensity=smoothstep(0.,.11,getting_up)*(1.-smoothstep(.91,1.,getting_up))
    wanted["IvoryPoseBed"]=1.-smoothstep(0.,.11,getting_up)
  elif not action.wardrobe_motion.phase.is_empty():
   label=String(action.wardrobe_motion.phase);intensity=0.
  elif action.mode in ["rest","fridge"]:
   label=String(action.mode);intensity=smoothstep(.002,.35,float(action.blend))
 # Pivot is distinct from forward/reverse locomotion in the existing motor.
 if label.is_empty() and is_instance_valid(app.roam) and not app.roam.legacy_gait:
  var motor=app.roam.motion
  var turning:bool=motor.state_key=="pivot" or (absf(motor.angular_speed)>1.15 and absf(motor.intent_error)>.23)
  if turning:_turn_until=float(app.time)+.24
  if turning or (float(app.time)<_turn_until and motor.state_key not in ["idle","stop"]):
   label="pivot";intensity=1.
 elif not label.is_empty():
  _turn_until=-1.
 # The experimental mattress-specific sampled bank is retained only in
 # authoring resources. Independent runtime QA found a worse extreme at
 # interpolation; this release uses the unaltered outfit and existing One
 # bed motion rather than enabling unverified deformation.
 if label.begins_with("bed"):
  _write_pose_values({})
  return
 if label.is_empty():
  wanted["IvoryPoseIdle"]=idle_weight
 else:
  if POSE_LABELS.has(label):wanted[POSE_LABELS[label]]=intensity
  if label in ["desk","fridge","rest","bed_enter","bed_exit","closet","closet_exit"]:wanted["IvoryPoseIdle"]=idle_weight*(1.-maxf(intensity,float(wanted.get("IvoryPoseBed",0.))))
  var group:String="bed_sequence" if label.begins_with("bed") else label
  for bank in banks:
   if not bank.groups.has(group):continue
   # Top bank deltas are solved from the original mesh, even in the first
   # transition sample. Do not double them with a generic Idle/action delta.
   if bank.top:
    for name in POSE_LABELS.values():wanted.erase(name)
    wanted.erase("IvoryPoseIdle")
   _bank_values(app,bank,label,wanted)
 _write_pose_values(wanted)

