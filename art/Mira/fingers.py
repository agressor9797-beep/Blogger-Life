# Cut the webs between adjacent fingers along the existing sculpt.
for mid,start,slope in [(5,482,.023),(-6,483,-.02),(-18,486,-.046)]:
 verts=[];faces=[]
 for side in (-1,1):
  offset=len(verts)
  for t,w in [(start,.15),(start+3,.6),(start+19,1.15),(534,2)]:
   d=mid+(t-start)*slope
   for x,y in [(141,d-w),(169,d-w),(169,d+w),(141,d+w)]:
    verts.append(((x*side-1)/500,-y/500,1-t/500))
  faces.extend([[offset+i for i in [3,2,1,0]],[offset+i for i in [12,13,14,15]]])
  for j in range(3):
   for i in range(4):
    a=offset+j*4+i;k=offset+j*4+(i+1)%4;faces.append([a,k,k+4,a+4])
 tmp=b.data.meshes.new('web');tmp.from_pydata(verts,[],faces);tmp.update()
 bm=bmesh.new();bm.from_mesh(tmp);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(tmp);bm.free()
 cut=b.data.objects.new('cut',tmp);s.collection.objects.link(cut)
 apply('BOOLEAN',operation='DIFFERENCE',object=cut,solver='EXACT')
 b.data.objects.remove(cut,do_unlink=True)
apply('TRIANGULATE')
apply('SMOOTH',factor=.33,iterations=2)
for f in m.polygons:f.use_smooth=True
