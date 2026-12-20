"""Fit punkduck CC BY 3.0 tennis clothing meshes to One. Do not generate cloth from the body.
Usage from the source root: python3 tools/fit_court.py tools/court_sources/original
Preserves the authored OBJ topology, UV islands and cuts; fits target attachment points,
constrains cloth outside One's intact body and transfers blended anatomical influences.
Writes packed mesh source consumed by Godot with the same skeleton and body morphs.
"""
import sys,pathlib,struct,json,numpy as np
from scipy.spatial import cKDTree
from collections import defaultdict
out=pathlib.Path('project/data/batch1');out.mkdir(exist_ok=True,parents=True)
def readglb(path):
 f=open(path,'rb');f.seek(12);sz,tag=struct.unpack('<II',f.read(8));d=json.loads(f.read(sz));f.read(8);raw=f.read()
 def acc(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];ty={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]; n={'SCALAR':1,'VEC3':3,'VEC4':4,'VEC2':2}[a['type']]
  return np.frombuffer(raw,ty,count=a['count']*n,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
 return d,acc
d,acc=readglb('project/data/one.glb')
prim=d['meshes'][0]['primitives'][0];A=prim['attributes'];skin=d['skins'][0]
P=acc(A['POSITION']).astype(float);bn=acc(A['NORMAL']).astype(float); bodyw=acc(A['WEIGHTS_0']);bodyj=acc(A['JOINTS_0'])
B=[d['nodes'][n]['name'] for n in skin['joints']]
tree=cKDTree(P);F=acc(prim['indices']).reshape(-1,3)
def loadobj(f):
 v=[];t=[];faces=[];uv=[]
 for l in f.open():
  a=l.split()
  if a[:1]==['v']:v.append([float(i) for i in a[1:4]])
  if a[:1]==['vt']:t.append([float(i) for i in a[1:3]])
  if a[:1]==['f']:
   face=[tuple(int(k)-1 for k in x.split('/')[:2]) for x in a[1:]]
   for i in range(1,len(face)-1):
    tri=[face[k] for k in [0,i,i+1]];faces.append([k[0] for k in tri]);uv.append([k[1] for k in tri])
 return np.array(v),np.array(t),np.array(faces),np.array(uv)
root=pathlib.Path(sys.argv[1])
def norm(v):return v/np.maximum(1e-10,np.linalg.norm(v,axis=-1,keepdims=True))
def mix(x,a,b):return np.clip((x-a)/(b-a),0,1)
def normals(p,f):
 n=np.zeros_like(p); fn=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
 for i in range(3):np.add.at(n,f[:,i],fn)
 return norm(n)
def transfer(p,g):
 if g=='sunvisor':return np.tile([B.index('Head'),0,0,0],(len(p),1)),np.tile([1.,0,0,0],(len(p),1))
 dist,ii=tree.query(p,k=12); inv=1/(dist**2+.00002);inv/=inv.sum(1,keepdims=True)
 ws=np.zeros((len(p),len(B)))
 for k in range(12):
  for j in range(4):np.add.at(ws,(np.arange(len(p)),bodyj[ii[:,k],j]),bodyw[ii[:,k],j]*inv[:,k])
 if g=='tennisdress':
  # Float the loose hem between the hips and the two articulated thighs.
  for i,(x,y,z) in enumerate(p):
   if y>.93:continue
   q=.72*float(mix(.93-y,0,.16));ratio=float(mix(x,-.085,.085));ratio=ratio*ratio*(3-2*ratio)
   ww=np.zeros(len(B));ww[B.index('Thigh.L')]=ratio*.64;ww[B.index('Thigh.R')]=(1.-ratio)*.64;ww[B.index('Hips')]=.36
   ws[i]=ws[i]*(1-q)+ww*q
 idx=np.argsort(-ws,axis=1)[:,:4];W=np.take_along_axis(ws,idx,axis=1);return idx,W/W.sum(1,keepdims=True)
def fit(src,g):
 x,y,z=src.T
 if g=='sunvisor':
  # Neutral human forehead vs One's rear hair volume: bring the band
  # back onto the crown instead of hovering in front of her fringe.
  # The authored brim still extends forward from the band.
  return np.c_[x*.189,1.631+(y-7.11)*.14,z*.155-.069]
 ys=[-1.80,-.8,0,.5,1.05,1.6,2.25,2.65,3.5,4.1,4.7,5.05,5.4]
 yy=np.interp(y,ys,[.697,.782,.86,.94,.992,1.044,1.107,1.15,1.221,1.282,1.34,1.375,1.403])
 sx=np.interp(y,ys,[.124,.122,.116,.111,.102,.095,.092,.095,.092,.099,.112,.119,.128])
 sz=np.interp(y,ys,[.127,.128,.130,.118,.109,.089,.087,.090,.10,.103,.100,.102,.104])
 zz=np.interp(y,ys,[-.020,-.027,-.032,-.027,-.017,-.011,-.018,-.018,-.030,-.038,-.041,-.045,-.042])
 p=np.c_[x*sx,yy,z*sz+zz]
 # Closest-surface clearance and bilateral distribution of corrective offsets.
 # Evaluate at triangle centroids as well as vertices to keep open neck and arm cuts.
 return p
for g,srcname in [('tennisdress','tennisdress'),('sportbra','sport_bra01'),('sunvisor','sunvisor')]:
 src,uv,faces,uinds=loadobj(next(root.glob('*/'+srcname+'.obj')))
 p=fit(src,g);init=p.copy()
 if g!='sunvisor':
  adj=defaultdict(set)
  for tri in faces:
   for a,b in zip(tri,np.roll(tri,-1)):adj[a].add(b);adj[b].add(a)
  for r in range(9):
   # Project local penetration including between mesh vertices.
   q=np.vstack([p,p[faces].mean(1)]);_,near=tree.query(q,k=5)
   pw=1/(np.linalg.norm(q[:,None]-P[near],axis=2)**2+.000008);pw/=pw.sum(axis=1,keepdims=True)
   nn=norm(np.einsum('ik,ikj->ij',pw,bn[near]));nearest=np.einsum('ik,ikj->ij',pw,P[near])
   depth=((q-nearest)*nn).sum(1)
   margin=np.where(q[:,1]>1.37,.006,.009)
   pen=np.clip(margin-depth,0,.024)
   disp=nn*pen[:,None]
   dp=disp[:len(p)].copy(); sc=np.ones(len(p))
   for j in range(3):
    np.add.at(dp,faces[:,j],disp[len(p):]*.8);np.add.at(sc,faces[:,j],.8)
   dp/=sc[:,None]
   smooth=np.array([dp[list(adj[i])].mean(0) if len(adj[i]) else dp[i] for i in range(len(p))])
   p+=dp*.70+smooth*.30
 # The cleft on this stylized body folds sharply inward. A nearest-point
 # normal alone can select the inner lobe there; support the front panel on
 # the *outside* depth envelope. Test original body triangles, not a shell
 # copied from target geometry. Smooth displacements over the mesh one-ring.
 if g!='sunvisor':
  tri=P[F]; circ=tri[:,:,:2].mean(1); raytree=cKDTree(circ)
  def outside(q):
   use=(np.abs(q[:,0])<.105)&(q[:,1]>1.1)&(q[:,1]<1.34)&(q[:,2]>.026)
   dz=np.zeros(len(q))
   if not use.any():return dz
   u=q[use]; rows=raytree.query(u[:,:2],k=48)[1]
   vv=tri[rows]; x=vv[:,:,0];e=vv[:,:,1]-x;f=vv[:,:,2]-x
   b=u[:,None,:2]-x[:,:,:2];det=e[:,:,0]*f[:,:,1]-e[:,:,1]*f[:,:,0];nz=np.abs(det)>1.e-12;den=np.where(nz,det,1.)
   aa=(b[:,:,0]*f[:,:,1]-b[:,:,1]*f[:,:,0])/den;cc=(e[:,:,0]*b[:,:,1]-e[:,:,1]*b[:,:,0])/den
   zz=x[:,:,2]+aa*e[:,:,2]+cc*f[:,:,2]
   env=np.max(np.where(nz&(aa>=-.0001)&(cc>=-.0001)&(aa+cc<=1.0001),zz,-1.),axis=1)
   dz[use]=np.clip(env+.014-u[:,2],0,.062)
   return dz
  for it in range(10):
   vdz=outside(p); fd=outside(p[faces].mean(1));glob=vdz.copy()
   for co in range(3):np.maximum.at(glob,faces[:,co],fd)
   sm=np.array([glob[list(adj[i])].mean() if adj[i] else glob[i] for i in range(len(p))])
   p[:,2]+=.8*glob+.2*sm
 # Export UV-separated indexed front, inner lining, and boundary strips. Inner shell
 # follows identical skin weights/morph transfer and retains actual 1–1.5 mm depth.
 N=normals(p,faces)
 if np.mean(np.sum((p-p.mean(0))*N,axis=1))<0:faces=faces[:,::-1];uinds=uinds[:,::-1];N=-N
 j,w=transfer(p,g)
 edge={}
 for t,v in enumerate(faces):
  for c in range(3):
   k=((c+1)%3);pair=tuple(sorted([v[c],v[k]]));edge[pair]=(t,c,k) if pair not in edge else None
 Pout=[];T=[];No=[];Jo=[];We=[];idx=[];mp={}
 def vert(i,tx,back=0):
  kk=(int(i),int(tx),back)
  if kk not in mp:
   mp[kk]=len(Pout);Pout.append(p[i]-N[i]*(.0014*back));No.append(N[i]*(1-2*back));T.append([uv[tx,0],1-uv[tx,1]]);Jo.append(j[i]);We.append(w[i])
  return mp[kk]
 for v,t in zip(faces,uinds):
  a=[vert(i,u) for i,u in zip(v,t)];b=[vert(i,u,1) for i,u in zip(v,t)]
  idx.extend(a[::-1]+b) # Godot clockwise front
 for e in edge.values():
  if e is None:continue
  t,c,k=e;vi,vj=faces[t,[c,k]];ti,tj=uinds[t,[c,k]]
  a,b,aa,bb=vert(vi,ti),vert(vj,tj),vert(vi,ti,1),vert(vj,tj,1);idx.extend([a,b,bb,a,bb,aa])
 # Avoid huge string arrays: baked compact vertex streams. Bone table is retained
 # separately so Godot's imported Skin can resolve by bind name, not guessed index.
 idxa=np.array(idx).reshape(-1,3);pp=np.array(Pout);tt=np.array(T);na=np.array(No)
 e1=pp[idxa[:,1]]-pp[idxa[:,0]];e2=pp[idxa[:,2]]-pp[idxa[:,0]]
 u1=tt[idxa[:,1]]-tt[idxa[:,0]];u2=tt[idxa[:,2]]-tt[idxa[:,0]]
 det=u1[:,0]*u2[:,1]-u1[:,1]*u2[:,0];ff=np.where(np.abs(det)>1e-12,1./np.where(np.abs(det)>1e-12,det,1.),0.)
 at=(u2[:,1,None]*e1-u1[:,1,None]*e2)*ff[:,None]
 bt=(-u2[:,0,None]*e1+u1[:,0,None]*e2)*ff[:,None]
 ta=np.zeros_like(pp);tb=ta.copy()
 for jj in range(3):
  np.add.at(ta,idxa[:,jj],at);np.add.at(tb,idxa[:,jj],bt)
 tg=norm(ta-na*(na*ta).sum(1,keepdims=True));sgn=np.where((np.cross(na,tg)*tb).sum(1)<0,-1.,1.)
 verts=np.c_[Pout,No,T,np.array(Jo),We,tg,sgn].astype('<f4')
 import base64
 raw=struct.pack('<II',len(verts),len(idx))+verts.tobytes()+np.array(idx,'<u4').tobytes()
 (out/(g+'.json')).write_text(json.dumps({'stream':base64.b64encode(raw).decode()}))
 print(g,p.min(0),p.max(0),len(verts),len(idx)//3)
(out/'bones.json').write_text(json.dumps(B,separators=(',',':')))
