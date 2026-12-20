"""Measure exact triangle crossings on the changed anterior body region. Godot mesh,
GPU-read offsets and mocap/IK transform probes from upper_fit40.gd, not mask sampling.
Usage: blender -b -t 1 --python-exit-code 1 -P tools/upper_cross40.py -- capture-dir
"""
from pathlib import Path
import numpy as np,sys,json,collections
from mathutils.bvhtree import BVHTree
D=Path(sys.argv[sys.argv.index('--')+1]);idx=json.loads((D/'index.json').read_text())
def arr(n,d='f4',w=3):return np.fromfile(D/n,d).reshape(-1,w)
def patch(k,s,margin=0):
 t=k+'-s'+str(s);v=arr(t+'.ref');f=arr(t+'.i','i4');cc=v[f].mean(1)
 # Collide all original body triangles in both cups and the transition to the
 # cage, including the sternum. Select garments wider to avoid truncating hits.
 x,y,z=cc.T;b=k=='body'
 use=(abs(x)<(.149 if b else .205))&(y>(1.125 if b else 1.075))&(y<(1.352 if b else 1.425))&(z>(.009 if b else -.016))
 fs=f[use];u,ii=np.unique(fs,return_inverse=True)
 return (t,u,ii.reshape(-1,3).tolist(),cc[use],arr(t+'.j','i4',4)[u],arr(t+'.w','f4',4)[u])
def bvh(data,m,shape):
 t,u,ii,c,j,w=data
 v=arr(t+'-'+shape+'.v')[u];v=np.column_stack([v,np.ones(len(v),'f4')])
 P=np.einsum('vi,vnia,vn->va',v,m[j],w,optimize=True)
 return BVHTree.FromPolygons(P.tolist(),ii,all_triangles=True)
cache={k:[patch(k,s) for s in range(n)] for k,n in idx.items()};rows=[];details={};cats=collections.defaultdict(list)
for tag in sorted(D.glob('*.body.t')):
 shape,phase=tag.name[:-7].split('-',1)
 if phase not in ('idle','turn','walk','walk_b','stop','start','tidy','phone'):continue
 mats={k:arr(tag.name.replace('.body.t','.'+k+'.t'),'f4',12).reshape(-1,4,3) for k in ['body','Haze']}
 bt=bvh(cache['body'][0],mats['body'],shape)
 for k,ss in cache.items():
  if k=='body':continue
  total=0;zones=[]
  for s in ss:
   if not s[2]:continue
   b=bvh(s,mats['Haze' if k in ['Haze','Cloud','Noir','Rider'] else 'body'],shape)
   hits=b.overlap(bt)
   if hits:
    h=np.array(hits);hit=np.unique(h[:,0]);total+=len(hit)
    zones.append(s[3][hit])
  if zones:
   z=np.concatenate(zones);zones=[z.min(0).round(5).tolist(),z.max(0).round(5).tolist(),np.median(z,axis=0).round(5).tolist()]
   cats[k].extend(z.tolist())
  rows.append(dict(shape=shape,phase=phase,item=k,garment_triangles=total,location=zones))
for k,p in cats.items():details[k]=collections.Counter(tuple(z) for z in np.round(np.array(p)/.01).astype(int)).most_common(10)
(D/'cross.json').write_text(json.dumps(rows,ensure_ascii=False))
for k in sorted(idx.keys()-{'body'}):
 r=[x for x in rows if x['item']==k];bad=[x for x in r if x['garment_triangles']]
 print(k,len(bad),'/',len(r),'poses with anterior crossing; max faces:',max([x['garment_triangles'] for x in bad],default=0),' common cm cells:',details.get(k,[]),flush=True)
