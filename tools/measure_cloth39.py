"""Blender CLI regression: actual skirt intersections with hand/hip triangles.
Run after dress_clearance39.gd: blender -b -P tools/measure_cloth39.py -- directory [stride].
Test counts surface crossings, not just nearby cloth and skin vertices; no body mask.
"""
import sys,pathlib,numpy as np
from mathutils.bvhtree import BVHTree
from collections import Counter
args=sys.argv[sys.argv.index('--')+1:];D=pathlib.Path(args[0])
def arr(name,typ='f4',n=3):return np.fromfile(D/name,dtype=typ).reshape(-1,n)
def data(name):
 v=arr(name+'.ref')
 f=arr(name+'.i','i4');j=arr(name+'.j','i4',4);w=arr(name+'.w','f4',4)
 return v,f,j,w
b,bf,bj,bw=data('body');s,sf,sj,sw=data('tennisdress')
def coords(v,j,w,m):
 v=np.concatenate([v,np.ones((len(v),1),dtype=np.float32)],1)
 return np.einsum('vi,vnia,vn->va',v,m[j],w,optimize=True)
def prep(ref,f,mask):
 f=f[mask]
 ids,ii=np.unique(f,return_inverse=True)
 return ids,ii.reshape(-1,3).tolist(),ref[f].mean(axis=1)
def zone(ref,f,filt):return prep(ref,f,filt(ref[f].mean(1)))
zp={}
zp['hem']=zone(s,sf,lambda c:c[:,1]<1.)
zp['hand']=zone(b,bf,lambda c:abs(c[:,0])>.5)
zp['thigh']=zone(b,bf,lambda c:(c[:,1]>.55)&(c[:,1]<1.05)&(abs(c[:,0])<.30))
def bvh(P,z):
 ids,i,ref=zp[z]
 return BVHTree.FromPolygons(P[ids].tolist(),i,all_triangles=True)
def summarize(z,a):
 if not len(a):return
 p=np.array(a);print(z,'range hit centers',np.round(p.min(0),3),np.round(p.max(0),3),'median',np.round(np.median(p,axis=0),3))
 print(z,'reference height (cm/2 bins) sorted by count:',Counter((p[:,1]*50).astype(int)).most_common(8))
for preset in [0,50,100]:
 body=arr('body-%d.v'%preset);dress=arr('tennisdress-%d.v'%preset)
 hit={z:[] for z in ['hand','thigh']};worst={};cases=list(sorted(D.glob('%s-*.t'%preset)))[::int(args[1]) if len(args)>1 else 1]
 fct=Counter()
 for case in cases:
  m=arr(case.name,'f4',12).reshape(-1,4,3);P=coords(body,bj,bw,m);S=coords(dress,sj,sw,m)
  h=bvh(S,'hem')
  for z in ['hand','thigh']:
   rec=h.overlap(bvh(P,z))
   if rec:
    ix=np.unique(np.asarray(rec)[:,0]);hit[z].extend(zp['hem'][2][ix].tolist());fct[z]+=1
    if len(ix)>worst.get(z,(0,''))[0]:worst[z]=(len(ix),case.name)
  del h
 print('PRESET',preset,'poses',len(cases),'posesWithCrossings',dict(fct),'max unique affected hem triangles per pose',worst)
 for k,v in hit.items():summarize(k,v)
