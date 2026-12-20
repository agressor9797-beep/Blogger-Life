"""Load saved Blender master with `blender -b <file.blend> -P tools/fit41_verify_blend.py -- project`."""
import bpy,sys,numpy as np,base64,json,struct
from pathlib import Path
P=Path(sys.argv[-1]); sys.path.insert(0,str(Path(__file__).parent)); from sculpt_atelier38 import GLB
for id in ['shirt','tennisdress','sportbra']:
 o=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith(id+' / '));assert 'Chest / smaller' in o.data.shape_keys.key_blocks and 'Chest / larger' in o.data.shape_keys.key_blocks
 if id=='shirt':
  g=GLB(P/'data/one.glb');node=next(q for q in g.doc['nodes'] if q.get('name')=='shirt' and 'mesh' in q);names=[g.doc['nodes'][i]['name'] for i in g.doc['skins'][node['skin']]['joints']];a=g.doc['meshes'][node['mesh']]['primitives'][0]['attributes'];p,j,w=[g.acc(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
 else:
  d=P/'data/batch1';b=base64.b64decode(json.loads((d/(id+'.json')).read_text())['stream']);n=struct.unpack_from('<I',b)[0];v=np.frombuffer(b,dtype='<f4',count=n*20,offset=8).reshape(-1,20);p,j,w=v[:,:3],v[:,8:12].astype(int),v[:,12:16];names=json.loads((d/'bones.json').read_text())
 ov=np.empty(len(p)*3,'f4');o.data.vertices.foreach_get('co',ov);cv=np.stack((p[:,0],-p[:,2],p[:,1]),axis=1)
 assert np.array_equal(ov.reshape(-1,3),cv)
 ntests=0;worst=0.
 for i in range(len(p)):
  reference={names[int(a)]:b for a,b in zip(j[i],w[i]) if b>1e-6}
  real={o.vertex_groups[gr.group].name:gr.weight for gr in o.data.vertices[i].groups}
  assert reference.keys()==real.keys(),(id,i)
  for k,b in reference.items():worst=max(worst,abs(real[k]-b));ntests+=1
 assert worst<1.e-6
 print(id,'Blender master vertices exactly match',len(p),'and weights',ntests,'max delta',worst)
assert len(bpy.data.meshes)>=3
print('PASS: loaded actual saved skinned authoring master, three editable cuts match production, original bone weights boundaries/morph keys verified')
