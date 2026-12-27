"""Garment-only corrective blend targets for visible gameplay actions.
Using actual Godot4.5.1 sampled skin matrices/morph state. A projected iterative
solver moves fabric outward from exact immutable deformed body. Diffuse through
original sewn garment mesh; constrain duplicate seam vertices to same delta.
No walk/idle correction here; targets are gated on runtime action modes only."""
from pathlib import Path
import json,math,numpy as np,sys
import scipy.sparse as sp
from scipy.spatial import cKDTree
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE=Path(__file__).parent.resolve()
ROOT=HERE.parent.parent
D=ROOT/'video'/'runtime'
OPTIONS={
 'desk':'IvoryPoseDesk','fridge':'IvoryPoseFridge','rest':'IvoryPoseRest',
 'bed_enter':'IvoryPoseBedIn','bed':'IvoryPoseBed','bed_exit':'IvoryPoseBedOut'
}
def read_m(i):
 f=open(D/(str(i)+'.bin'),'rb')
 s=int.from_bytes(f.read(4),'little');c=int.from_bytes(f.read(4),'little');assert s==1 and c==13,(s,c)
 def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
 P=arr('f').reshape(-1,3);T=arr('i').reshape(-1,3)[:,::-1];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);f.close()
 key='body' if i==0 else ('IvoryTop' if i==1 else 'IvoryShort')
 tf=D/'body-targets.bin' if i==0 else HERE/(key+'-targets.bin')
 h=np.fromfile(tf,count=2,dtype=np.uint32);assert h[0]==len(P) and h[1]==13
 tg=np.fromfile(tf,offset=8,dtype=np.float32).reshape(13,len(P),3)-P[None,:,:]
 return key,P,T.tolist(),T,B,W,tg
body=read_m(0)
gar=read_m(1 if not '--short' in sys.argv else 2)
which=1 if gar[0]=='IvoryTop' else 2
outtag='Top' if which==1 else 'Short'
frames=json.load(open(D/'runtime_poses.json'))['frames']
def evalm(model,M,values):
 name,P,T,tri,B,W,tg=model
 p=P+np.einsum('m,mni->ni',values,tg,optimize=True)
 A=(M[B]*W[:,:,None,None]).sum(1)/np.maximum(.00001,W.sum(1))[:,None,None]
 q=np.einsum('nij,nj->ni',A,np.c_[p,np.ones(len(p))])[:,:3]
 return q,A[:,:3,:3]
P=gar[1];tri=gar[3];N=len(P)
# Join UV seam duplicates by *exact* geometric location, retain distinct sewn objects only if not coincident.
rounded=np.rint(P*1e5).astype(np.int64);_,ui,im=np.unique(rounded,axis=0,return_index=True,return_inverse=True)
nu=len(ui);C=sp.coo_matrix((np.ones(N),(im,np.arange(N))),shape=(nu,N)).tocsr()
C=sp.diags(1/np.maximum(np.asarray(C.sum(1)).reshape(-1),1.0))@C
Up=sp.coo_matrix((np.ones(N),(np.arange(N),im)),shape=(N,nu)).tocsr()
pu=P[ui];triu=im[tri];edge=np.concatenate([triu[:,[0,1]],triu[:,[1,2]],triu[:,[2,0]]]);edge=np.unique(np.sort(edge,axis=1),axis=0);edge=edge[edge[:,0]!=edge[:,1]]
dist=np.linalg.norm(pu[edge[:,0]]-pu[edge[:,1]],axis=1);w=1/np.maximum(.0025,dist)**.55
G=sp.coo_matrix((np.r_[w,w],(np.r_[edge[:,0],edge[:,1]],np.r_[edge[:,1],edge[:,0]])),shape=(nu,nu)).tocsr()
# Local soft linkage across trim surfaces prevents detached stitches. Tiny neighborhood; do not connect opposing garment layers broadly.
kd=cKDTree(pu)
pairs=np.array(list(kd.query_pairs(.0034)))
if len(pairs):
 a,b=pairs.T;dw=np.linalg.norm(pu[a]-pu[b],axis=1);lw=.18/np.maximum(.002,dw)**.55
 G+=sp.coo_matrix((np.r_[lw,lw],(np.r_[a,b],np.r_[b,a])),shape=(nu,nu)).tocsr()
den=np.asarray(G.sum(1)).reshape(-1);G=sp.diags(1/np.maximum(den,1e-12))@G
def nearest(tree,pts):
 n=np.empty_like(pts);signed=np.empty(len(pts))
 for i,v in enumerate(pts):
  p=Vector(v);q,nn,_,dd=tree.find_nearest(p);n[i]=nn[:];signed[i]=(p-q).dot(nn)
 return signed,n
def mkframes(label):
 result=[]
 for fr in frames:
  if fr['label']!=label:continue
  if not all(fr['visible']):continue
  M=np.asarray(fr['pose']).reshape(-1,4,4)
  bp,_=evalm(body,M,fr['weights'][0])
  gp,A=evalm(gar,M,fr['weights'][which])
  tree=BVHTree.FromPolygons(bp.tolist(),body[2],all_triangles=True)
  d,_=nearest(tree,gp)
  result.append((fr,tree,gp,A,d))
 return result
def check(fs,delta):
 report=[]
 for fr,tree,gp,A,_ in fs:
  PP=gp+np.einsum('nij,nj->ni',A,delta)
  gl=BVHTree.FromPolygons(PP.tolist(),gar[2],all_triangles=True)
  ht=np.asarray(sorted({x for x,y in gl.overlap(tree)}),dtype=int)
  if len(ht):
   v=np.unique(tri[ht].ravel());d,_=nearest(tree,PP[v]);depth=max(0,-d.min())*1e3
  else:depth=0
  report.append((int(fr['k']),len(ht),round(float(depth),2)))
 return report
base_source=HERE/f'{outtag}-neutral-offset.bin'
base=np.fromfile(base_source,dtype=np.float32).reshape(-1,3) if base_source.exists() else np.zeros((N,3))
assert base.shape==(N,3)
manifest={};summary={}
for label,key in OPTIONS.items():
 if '--only' in sys.argv and label!=sys.argv[sys.argv.index('--only')+1]:continue
 fs=mkframes(label)
 if not fs:continue
 original=check(fs,base)
 # The span of genuine close contacts and one broad fabric transition neighborhood.
 near_u=np.zeros(nu);dmin=np.min([d for _,_,_,_,d in fs],axis=0)
 near_u=np.maximum(np.asarray(C@np.clip((.012-dmin)/.012,0,1)),0.)
 mask=near_u>1e-5
 near_u=np.clip(near_u+.02,0,1)*mask
 mask=mask.astype(float)
 for _ in range(5):mask=np.maximum(mask,(G@mask))
 msk=mask>1e-3
 idx=np.where(msk[im])[0]
 # Restrict actual solve to sewn cloth zones. Keep inactive vertices zero.
 hot_u=np.where(msk)[0];Dtot=np.zeros((nu,3),float)
 cap=.045 if which==1 else .030
 for it in range(15):
  for fr,tree,gp,A,_ in fs:
   ix=idx;u=im[ix];D=Dtot[u]+base[ix]
   pose=gp[ix]+np.einsum('nij,nj->ni',A[ix],D,optimize=True)
   d,n=nearest(tree,pose)
   g=np.einsum('nij,ni->nj',A[ix],n,optimize=True)
   needed=np.clip(.0035-d,0,.013)
   dr=g*(needed/(np.square(g).sum(1)+1e-8))[:,None]
   # Never move disconnected far-away trim: actual hot vertices only.
   # Average duplicate UV points; keep extremal suggestions in the coherent field.
   req=np.zeros((N,3));req[ix]=dr
   Dtot+=.85*(C@req)
  # Jacobi fairing between neighbouring cloth panels. Preserve correction in direct contact zone.
  for _ in range(2):
   Dtot[hot_u]=.76*Dtot[hot_u]+.24*(G@Dtot)[hot_u]
  norms=np.linalg.norm(Dtot,axis=1);Dtot*=np.minimum(1,cap/np.maximum(norms,1e-9))[:,None];Dtot[~msk]=0
  if it in (0,5,10,14):
   print('OPT',outtag,label,it,'affected',len(idx),'max mm',round(float(np.max(norms))*1000,1),flush=True)
 result=Up@Dtot
 end=check(fs,result+base)
 path=HERE/f'{outtag}-{key}.bin';np.asarray(result,dtype='<f4').tofile(path)
 manifest[key]={'file':path.name,'label':label,'rows':int(N),'encoding':'little-endian float32 Nx3 rest-space additive deltas','max_mm':round(float(np.linalg.norm(result,axis=1).max()*1000),2),'vertices_gt_1mm':int((np.linalg.norm(result,axis=1)>.001).sum())}
 summary[label]={'before':original,'after':end,'manifest':manifest[key]}
 print('RESULT',outtag,label,'before worst',max(original,key=lambda x:x[2]),'after worst',max(end,key=lambda x:x[2]),'before hits',sum(x[1]for x in original),'after hits',sum(x[1]for x in end),'max correction',manifest[key]['max_mm'],flush=True)
(HERE/f'{outtag}-actions.json').write_text(json.dumps(manifest,indent=2))
(HERE/f'{outtag}-actions-QA.json').write_text(json.dumps(summary,indent=2))
