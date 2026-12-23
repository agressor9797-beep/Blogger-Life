import bpy as b, numpy as np
s=b.context.scene;body=b.data.objects['body']
print('Rig',len(body.parent.pose.bones))
for key in body.data.shape_keys.key_blocks:
 a=np.array([v.co[:] for v in key.data])
 print(key.name,np.linalg.norm(a-base,axis=1).max() if key.name!='Basis' else 0)
 if key.name=='Basis':base=a
for f in [1,16,31,46,61]:
 s.frame_set(f)
 ev=body.evaluated_get(b.context.evaluated_depsgraph_get());a=np.empty(3*len(ev.data.vertices),'f');ev.data.vertices.foreach_get('co',a);a=a.reshape(-1,3)
 print(f,a.min(0),a.max(0),np.isfinite(a).all())
