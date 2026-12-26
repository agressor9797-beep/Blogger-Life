"""blender -b One-Back-Atelier.blend -P export_back_reference.py -- ref.npz"""
import bpy,sys,numpy as np
s=bpy.data.objects['body']
keys=s.data.shape_keys.key_blocks
xyz=np.empty(3*len(s.data.vertices),np.float32)
keys[0].data.foreach_get('co',xyz)
basis=xyz.copy().reshape(-1,3)
next(k for k in keys if 'борозда' in k.name).data.foreach_get('co',xyz)
np.savez(sys.argv[sys.argv.index('--')+1],basis=basis,sculpt=xyz.reshape(-1,3))
