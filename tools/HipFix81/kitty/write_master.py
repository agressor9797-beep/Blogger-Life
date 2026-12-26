import bpy,sys,numpy as np
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
sys.path.insert(0,str(Path(__file__).parent));import adjust
ob=bpy.data.objects['KittyPants'];mm=ob.data
p=np.asarray([v.co[:] for v in mm.vertices]);p=p[:,[0,2,1]];p[:,2]*=-1
w=np.zeros((len(p),len(ob.vertex_groups)))
for v in mm.vertices:
 for g in v.groups:w[v.index,g.group]+=g.weight
L,R,H=[ob.vertex_groups[n].index for n in ('Thigh.L','Thigh.R','Hips')]
w2=adjust.field(p,w,L,R,H);ids=np.where(np.abs(w2-w).sum(1)>1e-6)[0]
for i in ids:
 v=mm.vertices[i]
 for g in list(v.groups):ob.vertex_groups[g.group].remove([int(i)])
 js=np.argsort(-w2[i,:],kind='stable')[:4];s=w2[i,js].sum()
 for j in js:
  if w2[i,j]>1.e-6:ob.vertex_groups[int(j)].add([int(i)],float(w2[i,j]/s),'REPLACE')
ob['Hips attachment']='Weight-only: smooth central thigh share and pelvis support. No rest mesh, UV, normals, rig or motion edits.'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(args[0]).resolve()),compress=True)
print('PANTS_MASTER_EDITED',len(ids))
