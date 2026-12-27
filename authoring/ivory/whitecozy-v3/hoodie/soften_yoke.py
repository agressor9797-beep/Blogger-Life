"""Fair the FRONT armhole and contiguous front panels in the optimized variant, where fabric must bridge over underlying forms.
Outer envelope is sampled and fair-curved with a metric Gaussian (no random displacement); same controlled treatment in Walk02-f11.
All obstacles remain original. Do not inflate sleeves."""
import bpy,numpy as np, math,os,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
here=os.path.dirname(os.path.abspath(__file__));root=os.path.abspath(os.path.join(here,'../..'));src=os.path.join(here,'WC3-hoodie-fit.blend')
bpy.ops.wm.open_mainfile(filepath=src)
f=open(os.path.join(root,'aster2-concept/body.bin'),'rb')
def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
P=arr('f').reshape(-1,3);T=arr('i').reshape(-1,3)[:,::-1];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);names=f.read().decode().splitlines();f.close();j=json.load(open(os.path.join(root,'aster2-concept/rig.json')));bn=[a[0]for a in j['bones']];bi=np.array([bn.index(n) for n in names]);M=np.array(j['frames'][10]).reshape(-1,4,4)@np.linalg.inv(np.array([a[2]for a in j['bones']]).reshape(-1,4,4));H=np.c_[P,np.ones(len(P))]
def gd(p):return np.c_[p[:,0],p[:,2],-p[:,1]]
def bl(p):return np.c_[p[:,0],-p[:,2],p[:,1]]
o=next(o for o in bpy.data.objects if 'shell and cuffs' in o.name);p=np.array([v.co[:] for v in o.data.vertices]);orig=p.copy();N=len(p);ws=np.zeros((N,len(bn)))
for v in o.data.vertices:
 for g in v.groups:
  n=o.vertex_groups[g.group].name
  if n in bn:ws[v.index,bn.index(n)]=g.weight
A=np.einsum('nb,bij->nij',ws,M,optimize=True);Ai=np.linalg.pinv(A[:,:3,:3]);bodyT=BVHTree.FromPolygons(bl(P).tolist(),T.tolist(),all_triangles=True);bodyP=bl((np.einsum('nkij,nj->nki',M[bi[B]],H)*W[:,:,None]).sum(1)[:,:3]/np.maximum(.00001,W.sum(1))[:,None]);bodyPose=BVHTree.FromPolygons(bodyP.tolist(),T.tolist(),all_triangles=True)
objF=[poly.vertices[:] for poly in o.data.polygons]
def sm(a,b,x):u=np.clip((x-a)/(b-a),0,1);return u*u*(3-2*u)
pweight=sm(1.13,1.17,p[:,2])*(1-sm(1.33,1.37,p[:,2]))*(1-sm(.175,.215,np.abs(p[:,0])))*(1-sm(-.030,.003,p[:,1]))
# Rasterize the actual shell on each fitting space, then blur the envelope in physical units (native units meters).
def fair(srcp,bdy,amount):
 tree=BVHTree.FromPolygons(srcp.tolist(),objF,all_triangles=False)
 grid=.00325;xs=np.arange(-.251,.252,grid);zs=np.arange(1.028,1.45,grid);vv=np.zeros((len(zs),len(xs)));mask=vv.copy()
 for i,z in enumerate(zs):
  for k,x in enumerate(xs):
   ray=tree.ray_cast(Vector((x,-1.,z)),Vector((0,1,0)),2)
   if ray[0] is not None:mask[i,k]=1;vv[i,k]=ray[0].y
 def gauss(x,sig,ax):
  ker=np.exp(-np.square(np.arange(-int(3*sig),int(3*sig)+1)/sig)*.5);ker/=np.sum(ker);return np.apply_along_axis(lambda v:np.convolve(v,ker,'same'),ax,x)
 def blur(v):return gauss(gauss(v,.021/grid,0),.012/grid,1)
 val=blur(vv)/np.maximum(.0001,blur(mask))
 dp=np.zeros_like(srcp)
 for i in np.where(pweight>.0001)[0]:
  x,y,z=srcp[i];u=(x-xs[0])/grid;v=(z-zs[0])/grid;k=int(u);j=int(v)
  if not (0<=k<len(xs)-1 and 0<=j<len(zs)-1):continue
  t=u-k;s=v-j;dest=sum(val[j+dz,k+dx]*((t if dx else 1-t)*(s if dz else 1-s)) for dz in [0,1] for dx in [0,1])
  # Skip an interior/back/sleeve panel rather than forcing multiple fabric layers onto the same projected y.
  ray=tree.ray_cast(Vector((x,-1,z)),Vector((0,1,0)),2)
  if ray[0] is None or abs(ray[0].y-y)>.0045:continue
  # A loose cotton crop hangs from the fuller chest above rather than catching on the underlying body:
  # weighted vertical 'bridge' prevents a tight unintentional rectangular underbust shelf.
  dest-=.0038*math.exp(-((z-1.214)/.040)**2)*math.exp(-(abs(x)/.137)**6)
  dst=float(np.clip((dest-y)*amount,-.012,.012))*pweight[i]
  # preserve fitting allowance before the immutable body surface.
  br=bdy.ray_cast(Vector((x,-.85,z)),Vector((0,1,0)),1.6)
  if br[0] is not None and abs(br[0].y-y)<.14:dst=min(dst,br[0].y-.007-y)
  dp[i,1]=np.clip(dst,-.011,.010)*pweight[i]
 return dp
dp1=fair(p,bodyT,.94);p+=dp1
wp=bl(np.einsum('nij,nj->ni',A,np.c_[gd(p),np.ones(N)])[:,:3]);dp2=fair(wp,bodyPose,.71);drest=bl(np.einsum('nij,nj->ni',Ai,gd(dp2)));p+=drest
# preserve original seam coordinates by matching nearest cage vertex at sub-millimeter yarn radius.
for v,co in zip(o.data.vertices,p):v.co=co.tolist()
o.data.update()
kd=KDTree(N);[kd.insert(Vector(x),i) for i,x in enumerate(orig)];kd.balance();delta=p-orig
for ob in bpy.data.objects:
 if ob.type=='MESH' and ob!=o:
  for v in ob.data.vertices:
   _,i,d=kd.find(v.co);v.co+=Vector(delta[i]);ob.data.update()
print('Adjusted front bridge',sum(np.linalg.norm(delta,axis=1)>.0005),'max',np.linalg.norm(delta,axis=1).max(),flush=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here,'WC3-hoodie-fair.blend'),compress=True)
