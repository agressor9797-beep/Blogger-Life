import bpy,math
for ob in bpy.context.scene.objects:
 if ob.type!='MESH':continue
 mesh=ob.data
 count=len(mesh.polygons)
 degenerate=sum(p.area<1e-12 for p in mesh.polygons)
 print('MESH',ob.name,'verts',len(mesh.vertices),'faces',count,'tiny',degenerate,'UV',len(mesh.uv_layers),'invalid points',sum(not all(math.isfinite(x) for x in v.co) for v in mesh.vertices))
 assert not mesh.validate(verbose=True,clean_customdata=False)
