"""Generate pose-space apparel corrections on actual #96 Godot matrices, never edit body or gait.
Exact runtime avatar morphs + LBS, posed-space collision clearance, smooth garment-local field,
inverse LBS to rest-space additive morph. Preserve paired UV-seam positions.
"""
import json,sys,numpy as np,math,time,os
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE=Path(__file__).parent.resolve()
r=HERE.parent/'video/runtime';art=HERE.parent/'art/ivory96'
def loadm(i):
 f=open(r/(str(i)+'.bin'),'rb')
 n=int.from_bytes(f.read(4),'little');c=int.from_bytes(f.read(4),'little');assert n==1 and c==13,(n,c)
 def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
 P=arr('f').reshape(-1,3);T=arr('i').reshape(-1,3)[:,::-1];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);f.close()
 key='body' if i==0 else 'IvoryShort'
 filename=r/'body-targets.bin' if i==0 else art/(key+'-targets.bin')
 h=np.fromfile(filename,count=2,dtype=np.uint32);assert int(h[0])==len(P) and h[1]==13
 tg=np.fromfile(filename,offset=8,dtype=np.float32).reshape(13,len(P),3)-P[None,:,:]
 print('QA MESH',key,len(P),len(T),'morphs',tg.shape,flush=True)
 return key,P,T.tolist(),T,B,W,tg
body=loadm(0);sh=loadm(2)
raw=json.load(open(r/'runtime_poses.json'));frames=raw['frames']
qa=json.load(open(HERE.parent/'qa/runtime_mesh/actual-motion-actions.json'))
for row in qa:
 if row['label'].startswith('left-turn-'):
  k=int(row['label'].rsplit('-',1)[1]);v=[0.]*13;v[11]=.47;v[9]=row['lifts']['chestLift'];v[12]=row['lifts']['seatLift']
  frames.append({'label':'walk_turn','k':k,'pose':row['palette'],'weights':[v,v,v],'visible':row.get('visible',[True,True])})

fn=art/'IvoryShort.bin'
h=np.fromfile(fn,dtype='uint32',count=2)
a=np.fromfile(fn,offset=8,count=29*h[0],dtype=np.float32).reshape(h[0],29)
assert np.max(abs(a[:,:3]-sh[1]))<1e-6
# UV split vertices share geometric bind positions and same weights.
uniq,first,inv=np.unique(np.round(sh[1],6),axis=0,return_index=True,return_inverse=True)
nu=len(uniq);count=np.bincount(inv)
T=inv[sh[3]]
E=np.unique(np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),axis=1),axis=0);E=E[E[:,0]!=E[:,1]]
ea,eb=np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]]
degree=np.maximum(1,np.bincount(ea,minlength=nu))[:,None]
def avg(v):
 ans=np.zeros((nu,3),float);np.add.at(ans,ea,v[eb]);return ans/degree
# art reference surface nearest-triangle barycentric, used only to identify correct local fabric patch.
refs=a[:,22:25].astype(int);bary=a[:,25:28].astype(float)
def evalm(model,M,values):
 name,P,T,tri,B,W,tg=model
 p=P+np.einsum('m,mni->ni',values,tg,optimize=True)
 A=(M[B]*W[:,:,None,None]).sum(1)/np.maximum(.00001,W.sum(1))[:,None,None]
 q=np.einsum('nij,nj->ni',A,np.c_[p,np.ones(len(p))])[:,:3]
 return q,A
def collapse(a):
 out=np.zeros((nu,3));np.add.at(out,inv,a);return out/count[:,None]
def sdf(tree,q):
 pos=[];norm=[];sd=[]
 for v in q:
  p=Vector(v);hit,n,_,_=tree.find_nearest(p);pos.append(tuple(hit));norm.append(tuple(n));sd.append((p-hit).dot(n))
 return np.asarray(sd),np.asarray(pos),np.asarray(norm)
def check(tree,vs):
 tr=BVHTree.FromPolygons(vs.tolist(),sh[2],all_triangles=True);ht=sorted({x for x,y in tr.overlap(tree)})
 ids=np.unique(sh[3][ht].ravel()) if ht else np.zeros(0,int)
 if len(ids):
  s,_,_=sdf(tree,vs[ids]);d=max(0.,-s.min())*1000
 else:d=0.
 return len(ht),d,ids
# Keep the initial correction field bounded by available body penetration. Set 2.8 mm
# actual neutral garment clearance plus 1.5 mm sampling tolerance for interpolated poses.
margin=float(os.environ.get('IVORY_SHORT_MARGIN','.0043'))
def solve(frame,n):
 M=np.asarray(frame['pose']).reshape(-1,4,4)
 b,BA=evalm(body,M,frame['weights'][0])
 q,A=evalm(sh,M,frame['weights'][2])
 tree=BVHTree.FromPolygons(b.tolist(),body[2],all_triangles=True)
 n0,d0,h0=check(tree,q)
 if n0==0:
  return np.zeros_like(q), (0,0,0,0),0
 pu=collapse(q)
 s,h,norm=sdf(tree,pu)
 active=s<margin
 # activate neighborhood of genuine impact rather than unrelated inside tests of open surfaces.
 genuine=np.zeros(nu,dtype=bool);genuine[inv[h0]]=True
 for _ in range(4):genuine|=(avg(np.repeat(genuine[:,None],3,1))[:,0]>.001)
 active&=genuine
 d=np.zeros_like(pu)
 d[active]=(margin-s[active,None])*norm[active]
 # Smooth displacement and project against body locally. Iterate only around active patch.
 for k in range(18):
  old=d.copy()
  smooth=avg(old)
  d=(.25*old+.75*smooth)*(1. if k<=12 else .999)
  d[~genuine]=0
  ids=np.flatnonzero(genuine)
  s1,h1,ns1=sdf(tree,pu[ids]+d[ids])
  pen=margin-s1
  sel=pen>0.
  d[ids[sel]]+=ns1[sel]*pen[sel,None]*.85
  if k in (7,15,17):
   delta=d[inv]
   corr=q+delta
   nh,mh,ids0=check(tree,corr)
   if nh==0 and k>=15:break
   if len(ids0):
    ext=np.zeros(nu,dtype=bool);ext[inv[ids0]]=True
    # Touching unsampled triangle interiors: a narrow clearance bump and fresh 1-ring support.
    genuine|=ext|(avg(np.repeat(ext[:,None],3,1))[:,0]>.001)
    ss,_,nn=sdf(tree,pu[ext]+d[ext]);d[ext]+=nn*np.maximum(0.,margin+.0015-ss)[:,None]
 # Inverse linear part of LBS. Same bind deltas across UV split vertices.
 delta=np.linalg.solve(A[:,:3,:3],d[inv][...,None])[...,0]
 delta=collapse(delta)[inv]
 # Evaluate *actual* posed corrected geometry after averaging bind deltas.
 qc=q+np.einsum('nij,nj->ni',A[:,:3,:3],delta)
 nh,mh,ids0=check(tree,qc)
 # Local finishing on inverse field mirrors pose solve, avoids one residual seam duplicate.
 if nh:
  for k in range(5):
   c=collapse(q+np.einsum('nij,nj->ni',A[:,:3,:3],delta));ss,_,nn=sdf(tree,c[np.flatnonzero(genuine)])
   ids=np.flatnonzero(genuine);dv=nn*np.maximum(0.,margin+.0016-ss)[:,None]
   extra=np.zeros_like(pu);extra[ids]=dv
   extra=.66*extra+.34*avg(extra)
   delta+=collapse(np.linalg.solve(A[:,:3,:3],extra[inv][...,None])[...,0])[inv]
   qc=q+np.einsum('nij,nj->ni',A[:,:3,:3],delta)
   nh,mh,ids0=check(tree,qc)
   if not nh:break
 # Retain only finite bounded correction, and pick a checked scale/cap yielding 
 # best real clearance without an outsized silhouette change. Report any limitations.
 cap=.024 if frame['label']=='walk_turn' else .032 if frame['label']=='desk' else .037
 normd=np.linalg.norm(delta,axis=1)
 bounded=delta*np.minimum(1,cap/np.maximum(normd,1e-10))[:,None]
 best=(n0+d0*40,np.zeros_like(delta),n0,d0)
 for t in (1.,.86,.68,.45):
  dd=bounded*t;qq=q+np.einsum('nij,nj->ni',A[:,:3,:3],dd);nt,mt,_=check(tree,qq)
  score=nt+mt*40
  if score<best[0] and mt<=d0+.08:best=(score,dd,nt,mt)
 _,delta,nh,mh=best
 print(n,frame['label'],frame['k'],'before',n0,round(d0,3),'after',nh,round(mh,3),'active',int(genuine.sum()),'delta max mm',round(np.linalg.norm(delta,axis=1).max()*1000,3),flush=True)
 return delta.astype('<f4'),(n0,d0,nh,mh),float(np.linalg.norm(delta,axis=1).max())
sel=['desk','walk_turn','bed_enter','bed','bed_exit']
manifest=[];results=[]
# 42 samples, including zero transition endpoints; no neutral walk changes. Runtime blend shape
# can gate on the label, and nearest phase or skin matrix signature. 
for n,f in enumerate(frames):
 if f['label'] not in sel:continue
 if f['label']=='desk' and f['k'] not in (0,12,24,72,84,144):continue
 if f['label']=='walk_turn' and f['k'] not in (0,2,4,6,8,10,12,14,16,18,20,24,28):continue
 if f['label']=='bed_enter' and f['k'] not in (0,24,36,48,84,120,144,156,168,180,216):continue
 if f['label']=='bed_exit' and f['k'] not in (0,24,48,72,84,96,108,120,156,180,204,216):continue

 if os.environ.get('IVORY_SHORT_SAMPLE') and n not in [int(t) for t in os.environ['IVORY_SHORT_SAMPLE'].split(',')]:continue
 t0=time.time();delta,nums,maxd=solve(f,n)
 name='ivoryShortPose_%s_%03d'%(f['label'],f['k'])
 filename=name+'.bin'
 # zero pose correction need not consume a shape slot; keep row with null file for runtime interpolation.
 # Stage builder treats every row as actual target; supply a zero delta only for endpoints.
 if nums[0]>0 and maxd>.0001:delta.tofile(HERE/filename)
 else: filename=None
 # Signature is exact body skin palette transforms (Hips, both thigh & knee) flattened in Godot
 # column-independent row-major; same as original runtime capture. Include translation.
 ids=[0,13,14,16,17]
 M=np.asarray(f['pose']).reshape(-1,4,4)
 signature=M[ids,:3,:4].reshape(-1).tolist()
 row={'name':name if filename else '', 'label':f['label'],'k':f['k'],'file':filename,'signature':signature,'frame':n}
 results.append({**row,'before':int(nums[0]),'before_mm':float(nums[1]),'after':int(nums[2]),'after_mm':float(nums[3]),'delta_max_mm':1000*maxd,'seconds':time.time()-t0})
 manifest.append(row)
 (HERE/'shorts-safe-samples.json').write_text(json.dumps(manifest,indent=2))
 (HERE/'fit-safe-results.json').write_text(json.dumps(results,indent=2))
print('DONE frames',len(results),'before',sum(x['before'] for x in results),'after',sum(x['after'] for x in results),'worst',max((x['after_mm'] for x in results),default=0),flush=True)
