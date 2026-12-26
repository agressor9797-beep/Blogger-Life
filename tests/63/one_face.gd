extends SceneTree
# Engine test on actual game nodes. Use a disposable XDG_DATA_HOME and a real
# OpenGL display with -- --legacy55; Godot headless/dummy does not expose shape arrays.
var fails=[]
var checks=0
func ck(t,label):
 checks+=1
 if not t:fails.append(label);printerr("FAIL ",label)
func _initialize():call_deferred("go")
func focused(p:Vector3,key:String)->bool:
 return p.z>.065 and absf(p.x)<(.027 if key=="nose" else .040) and absf(p.y-(1.507 if key=="nose" else 1.477))<(.016 if key=="nose" else .011)
func go():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var st=load("res://studio.tscn").instantiate();root.add_child(st)
 st.set_process(false)
 var head=st.morphs.head;var mouth=st.parts.mouth
 var orig=load("res://data/one.glb").instantiate()
 var old=orig.find_child("body",true,false).mesh.surface_get_arrays(1)
 var neutral=head.mesh.surface_get_arrays(0);var shapes=head.mesh.surface_get_blend_shape_arrays(0)
 var verts:PackedVector3Array=neutral[Mesh.ARRAY_VERTEX];var osrc:PackedVector3Array=old[Mesh.ARRAY_VERTEX]
 ck(verts==osrc,"all neutral positions bitwise equal")
 ck(old[Mesh.ARRAY_BONES]==neutral[Mesh.ARRAY_BONES] and old[Mesh.ARRAY_WEIGHTS]==neutral[Mesh.ARRAY_WEIGHTS],"same facial skinning")
 ck(old[Mesh.ARRAY_INDEX]==neutral[Mesh.ARRAY_INDEX] and old[Mesh.ARRAY_TEX_UV]==neutral[Mesh.ARRAY_TEX_UV],"same topology/UV")
 ck(head.get_blend_shape_count()==23 and mouth.get_blend_shape_count()==23,"21 original + two interior negative endpoints")
 var raw_nt:PackedVector3Array=old[Mesh.ARRAY_NORMAL];var nt:PackedVector3Array=neutral[Mesh.ARRAY_NORMAL]
 var max_neutral_n=0.
 for i in nt.size():max_neutral_n=maxf(max_neutral_n,rad_to_deg(nt[i].angle_to(raw_nt[i])))
 ck(max_neutral_n<.035,"unchanged neutral TBN (GPU encode bound): "+str(max_neutral_n))
 if shapes.size()!=23:
  ck(false,"renderer did not expose targets");print(fails);quit(1);return
 var rows=[]
 for key in ["lips","nose"]:
  var ai=head.find_blend_shape_by_name(key);var bi=head.find_blend_shape_by_name(key+"_min63")
  for slider in [0,50,100]:
   st.state[key]=slider;st.morphs.apply(st.state,st.rig)
   var up=head.get_blend_shape_value(ai);var down=head.get_blend_shape_value(bi)
   var delta=slider-st.morphs.defaults[key]
   var w=delta/(100.-st.morphs.defaults[key] if delta>0 else float(st.morphs.defaults[key]))
   if w<-.9:w=-.9+(w+.9)*.8
   ck(abs(up-down-w)<.00001 and up*down==0.,"signed channel "+key+str(slider))
   ck(is_equal_approx(mouth.get_blend_shape_value(ai),up) and is_equal_approx(mouth.get_blend_shape_value(bi),down),"mouth follows "+key+str(slider))
   var pos_err=0.;var normdeg=[];var ortherr=0.
   var j=bi if w<0 else ai;var point=shapes[j][Mesh.ARRAY_VERTEX];var nrm=shapes[j][Mesh.ARRAY_NORMAL];var tan=shapes[j][Mesh.ARRAY_TANGENT]
   for i in verts.size():
    var p=verts[i]
    var expected=p+st.morphs.face_offsets(p*1000.)[st.morphs.face_keys.find(key)]*.001*w
    var actual=p.lerp(point[i],absf(w))
    pos_err=maxf(pos_err,actual.distance_to(expected))
    if not focused(p,key):continue
    var n=nt[i].lerp(nrm[i],absf(w)).normalized()
    normdeg.append(rad_to_deg(nt[i].angle_to(n)))
    ortherr=maxf(ortherr,absf(nrm[i].dot(Vector3(tan[4*i],tan[4*i+1],tan[4*i+2]))))
   normdeg.sort()
   var p95=normdeg[floori(.95*(normdeg.size()-1))]
   rows.append({"key":key,"slider":slider,"signed_weight":w,"focus_vertices":normdeg.size(),"max_position_error_mm":pos_err*1000.,"p95_normal_change_deg":p95,"max_endpoint_frame_dot":ortherr})
   ck(pos_err<.000015,key+str(slider)+" unchanged shape")
   ck(ortherr<.0005,key+str(slider)+" tangent orthogonality")
   if absf(w)>.9:ck(p95>1.,key+str(slider)+" normals follow shape")
  st.state[key]=st.morphs.defaults[key]
 print("ONE63 rows=",JSON.stringify(rows));print("ONE63 checks=",checks," errors=",fails)
 orig.free();st.queue_free()
 for i in 4:await process_frame
 quit(0 if fails.is_empty() else 1)
