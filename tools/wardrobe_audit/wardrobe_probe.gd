extends SceneTree
# Run inside imported project with a real GL compatibility renderer. Writes outside res://.
var s
var folder:String=OS.get_environment("AUDIT_DIR")
var meta={}
var captures=[]
var labels={}
var issues=[]
var snapshots={}
var meshes={}
var layer_summary={}
var body_id=0
var setup_state={}
const sets=[
 ["haze-muse",["Haze","Muse","Stride","chain","cuff"]],
 ["cloud-jeans",["Cloud","Jeans","Court","Jade"]],
 ["noir-riviera",["Noir","Riviera","Ivory","Rider"]],
 ["shirt-shorts",["shirt","shorts","sneakers","Rider"]],
 ["court-dress",["tennisdress","sunvisor","Court"]],
 ["court-sport",["sportbra","Contour","Stride"]],
 ["base-underwear",["Luna","Iris","tights"]],
 ["satin-underwear",["bra","thong","stockings"]]]
const shapes=["min","mid","max"]
func _initialize():call_deferred("run")
func base_ids(id):
 if id=="Ivory" or id=="sneakers":return ["sneakers"]
 if id=="Court":return ["sneakers","Court"]
 if id=="chain" or id=="cuff":
  var attachment=s.necklace if id=="chain" else s.bracelet
  var result=[]
  for i in attachment.get_child_count():result.append(id+"_"+str(i))
  return result
 if id=="tights" or id=="stockings":return ["body","bare_foot"]
 if id=="bra" or id=="thong":
  # Prefer independent cut/sewn mesh names when revised.
  if s.has_method("underwear_audit_parts"):return s.underwear_audit_parts(id)
  var choices=["SatinBra","Satin_Bra","SatinTop","SatinBra39"] if id=="bra" else ["SatinThong","Satin_Thong","SatinBottom","SatinThong39"]
  for name in choices:
   if s.parts.has(name):return [name]
  return ["Satin"]
 return [id]
func node_for(k):
 if k.begins_with("chain_"):return s.necklace.get_child(int(k.get_slice("_",1)))
 if k.begins_with("cuff_"):return s.bracelet.get_child(int(k.get_slice("_",1)))
 if k=="bare_foot":return s.morphs.feet.bare
 if k=="covered_foot":return s.morphs.feet.covered
 if k=="portrait_src":return s.morphs.head
 return s.parts.get(k)
func mat(t:Transform3D):
 return [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]
func packed(f,arr):
 if arr==null:f.store_32(0);return
 var buffer=arr.to_byte_array()
 f.store_32(buffer.size());f.store_buffer(buffer)
func export_mesh(k):
 if not meshes.has(k):
  var n=node_for(k)
  if not n or not n.mesh:
   issues.append("Missing mesh "+k);return
  var m=n.mesh
  var bind=[];var names=[]
  if n.skin:
   for b in n.skin.get_bind_count():
    var name=str(n.skin.get_bind_name(b))
    if name=="":name=str(s.rig.get_bone_name(n.skin.get_bind_bone(b)))
    names.append(name)
    bind.append(mat(n.skin.get_bind_pose(b)))
  meshes[k]={"bones":names,"inv":bind,"surfaces":m.get_surface_count(),"morphs":m.get_blend_shape_count()}
 if not meshes.has(k):return
 var token=k+"@"+str(body_id)
 if snapshots.has(token):return
 snapshots[token]=true
 var n=node_for(k);var m=n.mesh
 var f=FileAccess.open(folder+"/"+token+".bin",FileAccess.WRITE)
 for i in m.get_surface_count():
  var ar=m.surface_get_arrays(i);var orig:PackedVector3Array=ar[0];var morph:PackedVector3Array=orig.duplicate()
  if m.get_blend_shape_count()>0:
   var targets=m.surface_get_blend_shape_arrays(i)
   if targets.size()!=m.get_blend_shape_count():
    issues.append("GPU blend targets not available: "+k);return
   for j in targets.size():
    var wt=n.get_blend_shape_value(j)
    if absf(wt)<.000001:continue
    var v:PackedVector3Array=targets[j][0]
    for u in v.size():morph[u]+=(v[u]-orig[u])*wt
  for block in [orig,morph,ar[1],ar[Mesh.ARRAY_TEX_UV],ar[Mesh.ARRAY_BONES],ar[Mesh.ARRAY_WEIGHTS],ar[Mesh.ARRAY_INDEX]]:packed(f,block)
func capture(setname,ids,phase):
 s.rig.force_update_all_bone_transforms()
 var b={}
 for i in s.rig.get_bone_count():b[str(s.rig.get_bone_name(i))]=mat(s.rig.get_bone_global_pose(i))
 var att={}
 var applied={}
 for id in ids:
  var flags=[]
  for k in base_ids(id):
   export_mesh(k)
   var n=node_for(k)
   if n==null:continue
   if not n.is_visible_in_tree():issues.append("not visible: "+id+" mesh "+k)
   if not n.skin:
    # Sample attachment from current posed skeleton rather than a deferred tree
    # update: capture runs many simulation ticks within one render frame.
    var jewelry=n.get_parent();var anchor=jewelry.get_parent()
    if anchor is BoneAttachment3D:
     att[k]=mat(s.rig.get_bone_global_pose(s.rig.find_bone(anchor.bone_name))*jewelry.transform*n.transform)
    else:att[k]=mat(s.rig.global_transform.affine_inverse()*n.global_transform)
   flags.append(k)
  applied[id]=flags
 export_mesh("body");export_mesh("covered_foot");export_mesh("portrait_src")
 captures.append({"body":body_id,"set":setname,"phase":phase,"items":applied,"bones":b,"attach":att,"body_shader":{"base_upper":bool(s.mats.body[0].get_shader_parameter("base_upper")),"base_lower":bool(s.mats.body[0].get_shader_parameter("base_lower")),"long_jeans":bool(s.mats.body[0].get_shader_parameter("long_jeans")),"denim":bool(s.mats.body[0].get_shader_parameter("denim")),"chunky":bool(s.mats.body[0].get_shader_parameter("chunky"))},"hem":str(s.skirt_materials[0].get_shader_parameter("hem_motion")),"sewn":s.parts.Satin.mesh.get_surface_count()>0 and s.parts.Satin.mesh!=s.parts.body.mesh})
func wear(ids):
 var st=s.state
 for k in setup_state:st[k]=setup_state[k]
 for group in ["Фигура","Пропорции"]:
  for k in s.morphs.GROUPS[group]:st[k]=50*body_id
 for id in ids:
  if s.panel.lookbook.items.has(id):s.panel.lookbook.apply_item(st,s.panel.lookbook.items[id])
  elif id=="Luna":st.vest=0;st.satin_top=false
  elif id=="Iris":st.denims=0;st.satin_bottom=false
  elif id=="bra":st.vest=0;st.satin_top=true
  elif id=="thong":st.denims=0;st.satin_bottom=true
  elif id=="tights" or id=="stockings":st.hosiery=1 if id=="tights" else 2
 s.apply()
func fixture(p):
 var angle=.98 if p=="rig_seated" else .62
 var knee=1.47 if p=="rig_seated" else 1.15
 for side in [".L",".R"]:
  s.pose("Thigh"+side,Vector3.RIGHT,-angle)
  s.pose("Shin"+side,Vector3.RIGHT,knee)
  s.pose("Knee"+side,Vector3.RIGHT,knee*.5)
  s.pose("Foot"+side,Vector3.RIGHT,-knee+angle)
 var hips=s.rig.find_bone("Hips")
 var hh=s.rig.get_bone_pose_position(hips)
 s.rig.set_bone_pose_position(hips,Vector3(hh.x,hh.y-.20,hh.z))
func flush():
 var f=FileAccess.open(folder+"/capture.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"meshes":meshes,"captures":captures,"validation_issues":issues,"sets":sets,"catalog":labels,"layers":layer_summary}))
func run():
 if folder=="":quit(2);return
 DirAccess.make_dir_recursive_absolute(folder)
 s=load("res://studio.tscn").instantiate();root.add_child(s);s.set_process(false)
 s.panel.underwear();setup_state=s.state.duplicate(true)
 for id in s.panel.lookbook.items:labels[id]=s.panel.lookbook.items[id].name
 for row in [["Luna","Базовый бюстгальтер Luna"],["Iris","Базовые трусы Iris"],["bra","Альтернативный бюстгальтер"],["thong","Стринги с высокой талией"],["tights","Колготки"],["stockings","Чулки"]]:labels[row[0]]=row[1]
 # Enumerate the actual main-layer choices and underlying cut-selection flags,
 # including how the original project handled hidden/replaced undergarments.
 var combos=0;var retained=0;var options={};var dye_checks=0;var hose_checks=0
 var compat=[]
 for upper in ["Luna","Haze","Cloud","Noir","shirt","Rider","sportbra","tennisdress"]:
  for lower in ["Iris","Contour","Muse","Jeans","Riviera","shorts"]:
   if upper=="tennisdress" and lower!="Iris":continue
   for alt_top in [false,true]:
    for alt_bottom in [false,true]:
     wear([lower,upper])
     s.state.satin_top=alt_top;s.state.satin_bottom=alt_bottom;s.apply()
     var g=s.parts.Satin
     var expected_bra=alt_top and upper!="sportbra"
     var actual_bra=g.visible and g.material_override.get_shader_parameter("bra")
     var actual_bot=g.visible and g.material_override.get_shader_parameter("high_cut")
     var ok=(expected_bra==actual_bra) and (alt_bottom==actual_bot)
     retained+=int(ok);combos+=1
     compat.append([upper,lower,alt_top,alt_bottom,actual_bra,actual_bot])
 for id in labels:
  var k=""
  if s.panel.lookbook.items.has(id):
   var def=s.panel.lookbook.items[id];s.panel.lookbook.trim=false;k=s.panel.lookbook.color_key(def)
  elif id in ["Luna","Iris","bra","thong"]:k="linen"
  elif id in ["tights","stockings"]:k="hosiery_color"
  options[id]=[k]
  if k=="":continue
  wear([id])
  for detail in (2 if k.begins_with("batch_") else 1):
   var channel=k if detail==0 else k.replace("_primary","_detail")
   if detail==1:options[id].append(channel)
   for c in (s.HOSIERY_COLORS.size() if k=="hosiery_color" else s.colors.size()):
    s.state[channel]=c;s.apply()
    if s.state[channel]!=c:issues.append("color lost "+id)
    if k=="hosiery_color":
     if s.mats.body[0].get_shader_parameter("hosiery_dye")!=Color(s.HOSIERY_COLORS[c]):issues.append("wrong hosiery dye")
     hose_checks+=1
    dye_checks+=1
 layer_summary={"combo_count":combos,"matching":retained,"combo_rows":compat,"dye_steps":dye_checks,"hose_dye_shader_checks":hose_checks,"color_channels":options}
 var pairs=[]
 var keys=s.panel.lookbook.items.keys()
 for i in keys.size():
  for j in range(i+1,keys.size()):
   var first=keys[i];var second=keys[j];wear([first,second])
   var v1=s.panel.lookbook.items[first];var v2=s.panel.lookbook.items[second]
   var on1=s.state[v1.slot]==v1.value;var on2=s.state[v2.slot]==v2.value
   if not on2:issues.append("last selection not equipped "+second)
   pairs.append([first,second,on1,on2])
 layer_summary.pairs=pairs
 for shape in 3:
  body_id=shape
  for outfit in sets:
   var setname=outfit[0];var ids=outfit[1]
   wear(ids);s.panel.enter_home();var h=s.panel.apartment;h.set_process(false)
   var w=s.living.walk
   for i in 12:s.animate(1./60.)
   capture(setname,ids,"idle")
   for t in [[7.7,"tidy"],[19.1,"phone"]]:
    s.time=t[0];s.living.activity=1.;s.animate(1./60.);capture(setname,ids,t[1])
   for p in ["rig_seated","rig_squat"]:
    s.animate(1./60.);fixture(p);capture(setname,ids,p)
   var seen={}
   for goal in [2,3,4]:
    h.go(goal)
    for i in 900:
     s.animate(1./60.)
     if i==4 and not seen.has("start"):
      capture(setname,ids,"start");seen.start=true
     if absf(w.turn_gain)>.49 and not seen.has("turn"):capture(setname,ids,"turn");seen.turn=true
     if w.route_gain>.73 and absf(w.turn_gain)<.17 and not seen.has("walk"):
      capture(setname,ids,"walk");seen.walk=true
      for k in 15:s.animate(1./60.)
      capture(setname,ids,"walk_b")
     if not w.active:break
    if w.active or w.node!=goal:issues.append("unreached "+setname+str(goal))
    capture(setname,ids,"at_"+["rug","bed","desk","kitchen","bath"][goal])
   if not seen.has("turn") or not seen.has("walk"):issues.append("missing motion "+setname)
   h.exit_room()
  print("AUDIT body=",shape," samples=",captures.size()," meshes=",meshes.size()," issues=",issues.slice(0,8));flush()
 print("AUDIT_END records=",captures.size()," sets=",sets.size()," labels=",labels.size()," issues=",issues)
 quit(0 if issues.is_empty() else 1)
