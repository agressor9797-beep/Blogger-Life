"""Read real Blender shape-key positions in glTF coordinates for the Godot regression.
blender -b blender/One-Thorax-40.blend -t 2 -P tools/export_thorax40_fixture.py -- tests/thorax40-fixture.json
"""
import bpy,sys,json,numpy as np
from pathlib import Path
ob=bpy.data.objects['One — fitted body 40'];keys=ob.data.shape_keys.key_blocks
def get(key):
 a=np.empty((len(ob.data.vertices),3),dtype='<f4');keys[key].data.foreach_get('co',a.ravel())
 return a[:,[0,2,1]]*np.array([1.,1.,-1.])
v=get('Basis');lo=get('Compact — slider 0')-v;hi=get('Full — slider 100')-v
active=np.linalg.norm(hi,axis=1)>1e-5;sel=np.concatenate([np.flatnonzero(active)[::43],np.flatnonzero(~active)[::3800]])
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(np.column_stack([v,hi,lo])[sel].round(9).tolist(),separators=(',',':')))
print('WROTE',len(sel),'actual Blender mesh/key snapshots')
