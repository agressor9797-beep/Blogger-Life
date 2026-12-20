"""Independent CPU linear-blend-skinning with real Godot GL blend targets, animated bones,
topology & attachments. Edge measurements use all indexed edges; sampled body proximity is
a conservative warning, not a hole or a garment-intersection proof. No author meshes altered."""
import os,sys,json,struct,collections,csv
os.environ.update(OPENBLAS_NUM_THREADS="1",OMP_NUM_THREADS="1")
import numpy as np
from scipy.spatial import cKDTree
from pathlib import Path
D=Path(sys.argv[1]); J=json.load(open(D/'capture.json')); meshes=J['meshes']; caches={}
def read(k,body):
 sig=(k,body)
 if sig in caches:return caches[sig]
 path=D/(k+'@'+str(body)+'.bin')
 f=open(path,'rb');sf=[]
 for surface in range(meshes[k]['surfaces']):
  blocks=[]
  for dt,w in [('f4',3),('f4',3),('f4',3),('f4',2),('i4',4),('f4',4),('i4',3)]:
   l=struct.unpack('<I',f.read(4))[0];v=np.frombuffer(f.read(l),dt).reshape(-1,w);blocks.append(v)
  orig,morph,n,uv,b,w,ix=blocks
  if not ix.size:ix=np.arange(len(morph)).reshape(-1,3)
  e=np.concatenate([ix[:,[0,1]],ix[:,[1,2]],ix[:,[2,0]]]);e=np.unique(np.sort(e,axis=1),axis=0);l=np.linalg.norm(morph[e[:,0]]-morph[e[:,1]],axis=1)
  keep=l>=.004;e,l=e[keep],l[keep]
  # Inverted triangle normal sign should not masquerade as a collision.
  cross=np.cross(orig[ix[:,1]]-orig[ix[:,0]],orig[ix[:,2]]-orig[ix[:,0]])
  signs=np.where((cross*n[ix].mean(axis=1)).sum(1)<0,-1.,1.)
  sf.append((orig,morph,n,uv,b,w,ix,e,l,signs,surface))
 caches[sig]=sf;return sf
def aff(a):
 a=np.array(a,'f4').reshape((-1,3,4));return np.concatenate([a,np.broadcast_to([0,0,0,1],(len(a),1,4))],axis=1).astype('f4')
def skin(k,s,cap):
 orig,morph,n,uv,b,w,*other=s;N=len(morph);bones=meshes[k]['bones']
 if bones:
  inv=aff(meshes[k]['inv']);A=(aff([cap['bones'][x] for x in bones])@inv)[:,:3,:]
  p=np.zeros_like(morph)
  for i in range(w.shape[1]):
   M=A[b[:,i]];p+=(np.einsum('nij,nj->ni',M[:,:,:3],morph)+M[:,:,3])*w[:,i:i+1]
  return p
 M=np.array(cap['attach'][k]).reshape(3,4);return morph@M[:,:3].T+M[:,3]
def norm(x):return np.sqrt(np.einsum('...i,...i->...',x,x))
def closest_to_faces(pts,tri): # nearest point on candidate triangles; projected interiors, else nearest edge
 P=pts[:,None,:];A,B,C=(tri[:,:,i,:] for i in range(3));AB=B-A;AC=C-A;BC=C-B;AP=P-A
 N=np.cross(AB,AC);N2=(N*N).sum(2).clip(1e-25)
 proj=P-N*((AP*N).sum(2)/N2)[...,None]
 inside=np.ones(N2.shape,bool)
 for p,q in [(A,B),(B,C),(C,A)]:inside&=(np.cross(q-p,proj-p)*N).sum(2)>=-1e-14
 best=proj.copy();d=np.where(inside,norm(P-best),np.inf)
 for pp,edge in [(A,AB),(B,BC),(C,-AC)]:
  t=np.clip(((P-pp)*edge).sum(2)/(edge*edge).sum(2).clip(1e-25),0,1)
  cand=pp+t[...,None]*edge;r=norm(P-cand);take=r<d;best[take]=cand[take];d[take]=r[take]
 return best,d
def tracker(cap):
 s=read('body',cap['body'])[0];orig,m,n,uv,b,w,ix,*_=s;p=skin('body',s,cap)
 # Preserve hidden-body context in the report. Never count collision detections
 # on intentionally occluded body patches as visible clipping.
 tri=p[ix];cen=tri.mean(1);rest=orig[ix].mean(1);normal=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])*s[-2][:,None];normal/=norm(normal)[:,None].clip(1e-12)
 return cKDTree(cen),tri,rest,normal
def signed(P,tracker):
 tree,tri,rest,normals=tracker
 _,j=tree.query(P,k=12);best,d=closest_to_faces(P,tri[j]);i=np.arange(len(P));c=np.argmin(d,1);ix=j[i,c]
 signed=d[i,c]*np.sign(((P-best[i,c])*normals[ix]).sum(1))
 return signed,rest[ix]
def body_vis(rest,outfit,d):
 x=np.abs(rest[:,0]);y=rest[:,1];sel=np.ones(len(y),bool)
 if 'Jeans' in outfit:sel &=~((y>.158)&(y<1.028))
 if 'Riviera' in outfit:sel &=~((y>.855)&(y<1.028))
 if 'Stride' in outfit:sel&=y>=.103
 if set(outfit)&{'Luna'}:sel&=~((y>1.142)&(y<1.225)&(x<.144))
 if set(outfit)&{'Iris','tennisdress','Muse'}:sel&=~((y>.838)&(y<.995))
 return sel
out=[]
for cap in J['captures']:
 setname=cap['set'];body=cap['body'];phase=cap['phase']
 if phase=='idle':print('analysis',body,setname,flush=True)
 T=tracker(cap) if phase in ('idle','walk','walk_b','turn','rig_seated','rig_squat','phone','at_desk') else None
 outfit=set(cap['items'])
 for id,keys in cap['items'].items():
  counts=[0,0,0];excess=peak=0.;near=[];worstrest='';worst=0.
  for k in keys:
   for s in read(k,body):
    orig,m,n,uv,b,w,ix,e,l,signs,surface=s;p=skin(k,s,cap)
    # The old single Satin and Contour shells use shader discard.
    # Exclude hidden topology using the source cut before computing seam bounds.
    mask=np.ones(len(m),bool)
    if k=='Satin':mask=(orig[:,1]>(1.1 if id=='bra' else .785)) & (orig[:,1]<(1.43 if id=='bra' else 1.057))
    if k=='Contour':mask=(orig[:,1]>=.128)&(orig[:,1]<=1.073)
    if id in ['tights','stockings']:mask=orig[:,1]<=(1.04 if id=='tights' else .65)
    sub=mask[e].all(1);el=e[sub];ll=l[sub]
    if len(el):
     d=norm(p[el[:,0]]-p[el[:,1]]);r=d/ll;abnormal=(r>2.5)&((d-ll)>.014)
     peak=max(peak,float(r.max()));excess=max(excess,float((d-ll).max()));counts[0]+=len(r);counts[1]+=int(abnormal.sum())
    # No signed clearance for overlays, open foot seam/face proxies or legacy shader shells.
    # Shoes are tested for weights, stretch and sole contact in the separate locomotion suite.
    if T is None or id in ('sunvisor','tights','stockings','Ivory','sneakers','Stride','Court') or k in ('Contour','Satin'):continue
    idx=np.flatnonzero(mask);idx=idx[np.linspace(0,len(idx)-1,min(280,len(idx))).astype(int)]
    dst,closest_rest=signed(p[idx],T)
    good=body_vis(closest_rest,outfit,D)&(np.abs(dst)<.065)
    if not np.any(good):continue
    a=dst[good];near.extend(a);bad=np.where(good,dst,np.inf).argmin()
    if dst[bad]<worst:worst=dst[bad];worstrest=' '.join('%.3f'%x for x in orig[idx[bad]])
  arr=np.array(near)
  out.append(dict(item=id,body=body,phase=phase,outfit=setname,edges=counts[0],flag_edges=counts[1],peak_ratio=round(peak,3),max_extension_mm=round(excess*1000,1),probe_count=len(near),inside_5mm=int(np.sum(arr<-.005)),p03_mm=round(np.quantile(arr,.03)*1000,1) if len(arr) else '',min_mm=round(worst*1000,1) if len(arr) else '',worst_bind_xyz=worstrest))
with open(D/'item_pose_metrics.csv','w') as f:
 wr=csv.DictWriter(f,fieldnames=list(out[0]));wr.writeheader();wr.writerows(out)
def f(x):return float(x) if x!='' else 0
for item in J['catalog']:
 rows=[r for r in out if r['item']==item];worst=min(rows,key=lambda r:f(r['p03_mm']));worstedge=max(rows,key=lambda r:r['flag_edges'])
 print(item,len(rows),'worst 3% mm',worst['p03_mm'],worst['body'],worst['phase'],'flag edges',worstedge['flag_edges'],worstedge['body'],worstedge['phase'])
