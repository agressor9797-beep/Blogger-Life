"""Rest pose weight seam correction with inverse LBS. Operator iterates on garment only,
using original baked walk transforms, directional closest association and surface diffusion."""
import bpy,numpy as np,math,os,json,sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
here=os.path.dirname(os.path.abspath(__file__));root=os.path.abspath(os.path.join(here,'../..'));path=os.path.join(here,'WC3-hoodie.blend')
bpy.ops.wm.open_mainfile(filepath=path)
f=open(os.path.join(root,'aster2-concept/body.bin'),'rb')
def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
P=arr('f').reshape(-1,3);F=arr('i').reshape(-1,3)[:,::-1];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);names=f.read().decode().splitlines();f.close();j=json.load(open(os.path.join(root,'aster2-concept/rig.json')));bn=[a[0] for a in j['bones']];bi=np.array([bn.index(n) for n in names]);inv=np.linalg.inv(np.array([a[2] for a in j['bones']]).reshape(-1,4,4));H=np.c_[P,np.ones(len(P))]
def blend(v):return np.c_[v[:,0],-v[:,2],v[:,1]]
def gdt(v):return np.c_[v[:,0],v[:,2],-v[:,1]]
def eig(M,w,p):return np.einsum('vbij,vj,vb->vi',np.broadcast_to(M,(len(p),*M.shape)),p,w,optimize=True)
frames=(0,1,11,25,38,53,64,75);allframes=[]
for fr in frames:
 if fr==0:M=np.repeat(np.eye(4)[None],len(bn),axis=0);bp=P.copy()
 else:M=np.array(j['frames'][fr-1]).reshape(-1,4,4)@inv;bp=(np.einsum('nkij,nj->nki',M[bi[B]],H)*W[:,:,None]).sum(1)[:,:3]/np.maximum(.00001,W.sum(1))[:,None]
 tree=BVHTree.FromPolygons(bp.tolist(),F.tolist(),all_triangles=True);allframes.append((tree,M))
def attrs(o):
 p=gdt(np.array([v.co[:] for v in o.data.vertices]));w=np.zeros((len(p),len(bn)))
 for v in o.data.vertices:
  for g in v.groups:
   n=o.vertex_groups[g.group].name
   if n in bn:w[v.index,bn.index(n)]=g.weight
 w/=np.maximum(1e-8,np.sum(w,axis=1))[:,None];return p,w
def sdf(tree,p):
 r,n,fi,d=tree.find_nearest(Vector(p));return (Vector(p)-r).dot(n),np.asarray(n),fi
def check(p,w,ids,report=False):
 pp=np.c_[p,np.ones(len(p))];vals=[];ws=w[ids];X=pp[ids]
 for fr,(tree,M) in zip(frames,allframes):
  A=np.einsum('nb,bij->nij',ws,M,optimize=True);pi=np.einsum('nij,nj->ni',A,X)[:,:3];ret=[sdf(tree,x)[0] for x in pi];vals.append(ret)
 if report:print('RAW',[(fr,round(float(np.min(v))*1000,1),int((np.asarray(v)<0).sum())) for fr,v in zip(frames,vals)],flush=True)
 return np.array(vals).T
o=next(o for o in bpy.data.objects if 'shell and cuffs' in o.name)
p,w=attrs(o);orig=p.copy();N=len(p);ids=np.where((abs(p[:,0])<.36)&(p[:,1]>1.13))[0]
adj=[set() for _ in range(N)]
for e in o.data.edges:
 a,b=e.vertices;adj[a].add(b);adj[b].add(a)
d0=check(p,w,ids,True)
ix=ids[np.min(d0,axis=1)<.008];hot=set(ix)
for _ in range(3):hot|={k for i in hot for k in adj[i]}
hot=np.array(sorted(hot),int)
print('targeted bind vertices',len(hot),'total',N,'sample',[(int(i),orig[i].round(3).tolist(), [(bn[b],round(float(w[i,b]),2)) for b in np.nonzero(w[i])[0]]) for i in ids[np.argsort(d0.min(1))[:4]]],flush=True)
# Relabel the chest-arm transition. Closest-neighbour weights are unreliable on oversized, hollow panels
# and may jump at the medial upper arm. Diffuse transferred arm influences over the sewn quad manifold.
ws=w.copy()
for _ in range(8):
 wn=ws.copy()
 for i in hot:wn[i]=.53*ws[i]+.47*np.mean(ws[list(adj[i])],axis=0)
 ws=wn
d1=check(p,ws,hot,True)
# local weight candidate optimization: choose the side of the armpit appropriate for each sewn panel
# (body-side, upper-arm-side and blended variants near the cap), minimizing worst penetration over poses.
def trunc4(ww):
 ids=np.argsort(ww,axis=1)[:,:-4];np.put_along_axis(ww,ids,0.,axis=1);return ww/np.maximum(1e-9,ww.sum(axis=1,keepdims=True))
cands=[ws.copy(),w.copy()]
for a in [.25,.5,.75,1.0]:
 for typ in ('Chest','UpperArm','Shoulder'):
  xw=ws.copy()
  for i in hot:
   k=bn.index(typ if typ=='Chest' else typ+('.L' if p[i,0]>0 else '.R'));xw[i]*=1-a;xw[i,k]+=a
  cands.append(xw)
# Select smooth assignment; a small regularizer rejects unnecessary changes.
allcosts=[]
for ii,ww in enumerate(cands):
 d=check(p,ww,hot);neg=np.maximum(0,.006-d);cost=neg.max(1)*.65+neg.mean(1)*.35+.0024*np.abs(ww[hot]-ws[hot]).sum(1);allcosts.append(cost)
winning=np.array(allcosts).argmin(axis=0)
for i,n in zip(hot,winning):ws[i]=cands[n][i]
for _ in range(4):
 wn=ws.copy()
 for i in hot:wn[i]=.58*ws[i]+.42*np.mean(ws[list(adj[i])],axis=0)
 ws=wn
ws=trunc4(ws);print('after weight regularize');check(p,ws,hot,True)
# project only small remaining offsets, limited to modest corrective envelope in rest.
delta=np.zeros_like(p)
for it in range(5):
 for fr,(tree,M) in zip(frames,allframes):
  ids1=hot;A=np.einsum('nb,bij->nij',ws[ids1],M,optimize=True);v=np.einsum('nij,nj->ni',A,np.c_[p[ids1]+delta[ids1],np.ones(len(ids1))])[:,:3];invq=np.linalg.pinv(A[:,:3,:3]);dno=[sdf(tree,x)[:2] for x in v];d=np.array([x[0] for x in dno]);n=np.array([x[1] for x in dno]);req=np.einsum('nij,nj->ni',invq,n)*np.clip(.0045-d,0,.014)[:,None];delta[ids1]+=req*.88
 for _ in range(2):
  dd=delta.copy()
  for i in hot:dd[i]=.70*delta[i]+.30*np.mean(delta[list(adj[i])],0)
  delta=dd
 dl=np.linalg.norm(delta,axis=1);delta*=np.minimum(1,.025/np.maximum(1e-9,dl))[:,None]
p+=delta
print('after geometry corrective');check(p,ws,hot,True);print('maximum change mm', round(float(np.linalg.norm(delta,axis=1).max()*1000),2),flush=True)
def write(o,p,ws):
 groups={b:(o.vertex_groups.get(n) or o.vertex_groups.new(name=n)) for b,n in enumerate(bn)}
 for b,g in groups.items():g.remove(list(range(len(p))))
 for v,co,wi in zip(o.data.vertices,blend(p),ws):
  v.co=co.tolist()
  for b in np.nonzero(wi>1e-6)[0]:groups[b].add([v.index],wi[b],'REPLACE')
 o.data.update()
write(o,p,ws)
# Source seam geometry is tied to cage vertex rows; transfer same exact weight and deformation.
kd=KDTree(N)
for i,x in enumerate(orig):kd.insert(Vector(x),i)
kd.balance()
for ob in [q for q in bpy.data.objects if q.type=='MESH' and q!=o]:
 xp,xw=attrs(ob)
 for i,x in enumerate(xp):
  pt,vi,d=kd.find(Vector(x));xp[i]+=delta[vi];xw[i]=ws[vi]
 write(ob,xp,xw)
# Non-overlapping simple atlas arranged by sewn panel with accurate fabric grain.
me=o.data;uv=me.uv_layers.active;U=14;L=14;N0=48;A=(U+L)*N0;D=40;M=28;S=(D+5)*M
for f in me.polygons:
 if f.index<2*A:id0=f.index//A
 else:id0=2+min(1,(f.index-2*A)//S)
 ox,oy=((.015,.545),(.515,.545),(.07,.025),(.565,.025))[id0]
 su,sv=((.466,.395) if id0<2 else (.365,.465))
 for li in f.loop_indices:
  u,v=uv.data[li].uv;uv.data[li].uv=(ox+float(u)*su,oy+float(v)*sv)
sol=next(m for m in o.modifiers if m.type=='SOLIDIFY');sol.use_even_offset=False;sol.thickness_clamp=.1
sc=bpy.context.scene;bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here,'WC3-hoodie-fit.blend'),compress=True)
