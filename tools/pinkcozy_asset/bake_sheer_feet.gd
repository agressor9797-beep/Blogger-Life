extends SceneTree
# Offline-only compiler for an opaque, one-surface fabric last. No nail geometry,
# no duplicate draw, no runtime retargeting work when changing outfits.
func _initialize():
 call_deferred("go")
func go():
 var st=load("res://studio.tscn").instantiate()
 root.add_child(st)
 await process_frame
 st.set_process(false)
 var ft=st.morphs.feet
 var bare:MeshInstance3D=ft.bare
 var aa:Array=bare.mesh.surface_get_arrays(0)
 var oldp:PackedVector3Array=aa[Mesh.ARRAY_VERTEX]
 var bind={}
 for i in bare.skin.get_bind_count():
  bind[str(bare.skin.get_bind_name(i))]=i
 var ankles={}
 for i in oldp.size():
  if oldp[i].y>=.121:ankles[oldp[i].snapped(Vector3.ONE*.00001)]=i
 var data=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("PINK_FOOT_SOURCE")))
 var a=[];a.resize(Mesh.ARRAY_MAX)
 var pp:=PackedVector3Array();var nn:=PackedVector3Array();var uv:=PackedVector2Array()
 var uv2:=PackedVector2Array();var bones:=PackedInt32Array();var weights:=PackedFloat32Array();var faces:=PackedInt32Array()
 var max_error:=0.;var pinned:=0;var floor_y:=1.
 for s in data:
  var bid:int=bind["Foot.L" if s[0]>0 else "Foot.R"]
  var start:=pp.size()
  for v in s[2]:
   var p:=Vector3(v[0],v[1],v[2])*.001
   var normal:=Vector3(v[3],v[4],v[5])
   if p.y>=.121:
    var j:int=ankles.get(p.snapped(Vector3.ONE*.00001),-1)
    if j<0:
     var d:=.00000004
     for i in ankles.values():
      var dt:=p.distance_squared_to(oldp[i])
      if dt<d:d=dt;j=i
    assert(j>=0,"Ankle missing")
    max_error=maxf(max_error,p.distance_to(oldp[j]));p=oldp[j];normal=aa[Mesh.ARRAY_NORMAL][j];pinned+=1
    for k in 4:
     bones.append(aa[Mesh.ARRAY_BONES][4*j+k]);weights.append(aa[Mesh.ARRAY_WEIGHTS][4*j+k])
   else:
    bones.append_array(PackedInt32Array([bid,0,0,0]));weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
   pp.append(p);nn.append(normal);uv.append(Vector2(0.,p.y));uv2.append(Vector2(absf(p.x),p.z));floor_y=minf(floor_y,p.y)
  for ix in s[3]:faces.append(start+int(ix))
 a[Mesh.ARRAY_VERTEX]=pp;a[Mesh.ARRAY_NORMAL]=nn;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_TEX_UV2]=uv2
 a[Mesh.ARRAY_BONES]=bones;a[Mesh.ARRAY_WEIGHTS]=weights;a[Mesh.ARRAY_INDEX]=faces
 var mesh:=ArrayMesh.new();mesh.resource_name="Pink Cozy / cotton gusset nylon toe"
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 mesh.add_blend_shape("ToeFlex.L");mesh.add_blend_shape("ToeFlex.R")
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,ft.toe_shapes(a))
 var err=ResourceSaver.save(mesh,OS.get_environment("PINK_FOOT_MESH"),ResourceSaver.FLAG_COMPRESS)
 print("SHEER_TOE_BAKE vertices=",pp.size()," triangles=",faces.size()/3," ankle_vertices=",pinned," pin_error_m=",max_error," sole_m=",floor_y," draw_surfaces=",mesh.get_surface_count()," baked=",err)
 assert(err==OK and pinned>30 and floor_y>=.000499 and floor_y<=.000501 and max_error<.0002)
 st.free();quit()
