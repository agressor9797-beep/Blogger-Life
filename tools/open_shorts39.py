"""Blender CLI, non-destructive. Cut actual leg openings in One's original authored shorts.
Example: blender -b -P tools/open_shorts39.py -- SOURCE_ONE.glb OUTPUT_ONE.glb
Only 'shorts' primitive is rewritten. Source UV islands, original cloth, named influence
weights, material and One's unchanged body/rig are preserved. No body visibility changes.
"""
import sys,struct,pathlib,numpy as np
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from sculpt_atelier38 import GLB,norm
from mathutils.bvhtree import BVHTree
src,dst=map(pathlib.Path,sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3]);g=GLB(src)
def prim(name):return g.doc['meshes'][next(n['mesh'] for n in g.doc['nodes'] if n.get('name')==name)]['primitives'][0]
b=prim('body');bp=g.acc(b['attributes']['POSITION']);bf=g.acc(b['indices']).reshape(-1,3)
surface=BVHTree.FromPolygons(bp.tolist(),bf.tolist(),all_triangles=True)
pr=prim('shorts');orig={k:g.acc(a).copy() for k,a in pr['attributes'].items()};oldF=g.acc(pr['indices']).reshape(-1,3).copy()
def signed(v):
 nearest,n,_,_=surface.find_nearest(v.tolist())
 return np.dot(np.array(n),v-np.array(nearest))
v=orig['POSITION'];dist=np.array([signed(p) for p in v])
# The 2 watertight leg caps and under-turned waistband occupied the same volume as
# the body. Trim by a conservative signed distance, never by a horizontal plane:
# the sewn leg lines are asymmetric and higher at the rear.
li=dist-.0040
# Keep only the two leg openings and waistband as cuts. A fitting low spot on
# an otherwise solid side panel is not an opening: move the cloth, don't cut a hole.
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
u,weld=np.unique(np.rint(v*1e5).astype('i4'),axis=0,return_inverse=True)
wf=weld[oldF];edges=np.concatenate([wf[:,[0,1]],wf[:,[1,2]],wf[:,[2,0]]])
sdf=np.zeros(len(u));np.minimum.at(sdf,weld,li)
neg=np.flatnonzero(sdf<0); mapping=np.full(len(u),-1);mapping[neg]=np.arange(len(neg))
ed=mapping[edges];ed=ed[(ed>=0).all(1)]
_,lab=connected_components(coo_matrix((np.ones(len(ed)),(ed[:,0],ed[:,1])),shape=(len(neg),len(neg))),directed=False)
keep=np.zeros(len(u),bool)
for side in [-1,1,0]:
 best=None
 for label in np.unique(lab):
  pts=u[neg[lab==label]]*.00001;mean=pts.mean(0)
  if side and (side*mean[0]<.045 or mean[1]>.92):continue
  if not side and (mean[1]<1.04 or abs(mean[0])>.050):continue
  if best is None or len(pts)>best[0]:best=(len(pts),label)
 if best is not None:keep[neg[lab==best[1]]]=True
uncut=(li<0)&~keep[weld]
for i in np.flatnonzero(uncut):
 near,normal,_,ds=surface.find_nearest(v[i].tolist())
 orig['POSITION'][i]+=(.0043-dist[i])*np.asarray(normal)
li[uncut]=.0003

keys=list(orig);V={k:[] for k in keys};mp={};fs=[];seams=[]
def old(i):
 key=('v',i)
 if key in mp:return mp[key]
 t=len(V['POSITION']);mp[key]=t
 for k in keys:V[k].append(orig[k][i].astype(float))
 return t
def blend(a,b,t):
 val={k:(1.-t)*orig[k][a]+t*orig[k][b] for k in keys}
 if 'JOINTS_0' in orig:
  weight={}
  for k,m in [(a,1.-t),(b,t)]:
   for j,w in zip(orig['JOINTS_0'][k],orig['WEIGHTS_0'][k]):weight[int(j)]=weight.get(int(j),0.)+w*m
  l=sorted(weight.items(),key=lambda z:-z[1])[:4];j,w=zip(*l);val['JOINTS_0']=j;val['WEIGHTS_0']=np.array(w)/sum(w)
 val['NORMAL']/=max(np.linalg.norm(val['NORMAL']),1e-9)
 if 'TANGENT' in val:
  t0=val['TANGENT'];t0[:3]-=val['NORMAL']*np.dot(t0[:3],val['NORMAL']);t0[:3]/=max(np.linalg.norm(t0[:3]),1e-9);t0[3]=1 if t0[3]>=0 else -1
 return val
def crossing(a,b):
 a,b=sorted([a,b]);k=('c',a,b)
 if k in mp:return mp[k]
 t=li[a]/(li[a]-li[b]);ids=len(V['POSITION']);mp[k]=ids
 for name,val in blend(a,b,t).items():V[name].append(val)
 return ids
for tri in oldF:
 ok=li[tri]>=0
 if ok.all():fs.append([old(i) for i in tri]);continue
 if not ok.any():continue
 ring=[];edges=[]
 for i,a in enumerate(tri):
  b=tri[(i+1)%3]
  if li[a]>=0:ring.append(old(a))
  if (li[a]>=0)!=(li[b]>=0):
   c=crossing(a,b);ring.append(c);edges.append(c)
 for i in range(1,len(ring)-1):fs.append([ring[0],ring[i],ring[i+1]])
 for i,a in enumerate(ring):
  b=ring[(i+1)%len(ring)]
  if a in edges and b in edges:seams.append((b,a))
def facing(i):
 k=('f',i)
 if k in mp:return mp[k]
 j=len(V['POSITION']);mp[k]=j
 p=np.asarray(V['POSITION'][i]);nv=np.asarray(V['NORMAL'][i]);facing_y=.0011 if p[1]<1. else -.0011
 for name in keys:
  a=np.array(V[name][i],float)
  if name=='POSITION':a=p-.00120*nv+np.array([0,facing_y,0])
  elif name=='TEXCOORD_0':a[1]+=.0009
  V[name].append(a)
 return j
for a,b in seams:
 aa,bb=facing(a),facing(b);fs.extend([[a,b,bb],[a,bb,aa]])
def add(data,old_ix):
 old=g.doc['accessors'][old_ix]
 code=old['componentType'];dt={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[code];buf=np.asarray(data,dtype=dt);off=(len(g.bin)+3)//4*4
 g.bin.extend(b'\0'*(off-len(g.bin)));g.bin.extend(buf.tobytes())
 vw=g.doc['bufferViews'][old['bufferView']].copy();vw.update(buffer=0,byteOffset=off,byteLength=buf.nbytes);vw.pop('byteStride',None)
 a={**old,'bufferView':len(g.doc['bufferViews']),'byteOffset':0,'count':len(buf)};g.doc['bufferViews'].append(vw)
 if 'min' in old or 'max' in old:a.update(min=buf.min(0).tolist(),max=buf.max(0).tolist())
 g.doc['accessors'].append(a);return len(g.doc['accessors'])-1
for k in keys:pr['attributes'][k]=add(V[k],pr['attributes'][k])
pr['indices']=add(np.array(fs).reshape(-1,1),pr['indices']);g.bin.extend(b'\0'*(-len(g.bin)%4));g.doc['buffers'][0]['byteLength']=len(g.bin);g.save(dst)
print('shorts: original',len(v),'verts',len(oldF),'triangles; revised',len(V['POSITION']),len(fs),'folded edge segments',len(seams),'worst original internal cap (mm)',round(dist.min()*1000,2))
