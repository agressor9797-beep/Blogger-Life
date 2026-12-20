"""Blender background: cast short, cosine-weighted geometry-visibility rays.
blender -b -P tools/bake_atelier_skin_visibility.py -- project
One's body/head only: no hairstyle/garment shadows are baked against optional items.
Texture channels are 28 mm cavity visibility, 95 mm visibility and tissue thickness
proxy. Only visibility (not lighting direction or baked light colour) is encoded.
"""
import sys,pathlib,math,struct,json
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bpy
folder=pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve()
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from sculpt_atelier38 import GLB,norm
d=GLB(folder/'data/one.glb');mes=d.doc['meshes'][0]['primitives'];sets=[]
for q in mes:
 a=q['attributes'];p=d.acc(a['POSITION']).copy();n=d.acc(a['NORMAL']).copy()
 uv=d.acc(a['TEXCOORD_0']).copy();f=d.acc(q['indices']).copy().reshape(-1,3)
 sets.append((p,n,uv,f))
v=np.vstack([s[0] for s in sets]);f=np.vstack([sets[0][3],sets[1][3]+len(sets[0][0])]);bvh=BVHTree.FromPolygons(v.tolist(),f.tolist(),all_triangles=True)
def get_samples(p,n):
 out=np.ones((len(p),3));M=32
 for i,(pt,ni) in enumerate(zip(p,n)):
  nrm=Vector(ni).normalized();ori=Vector(pt);base=ori+nrm*.0006
  t=nrm.cross(Vector((0,1,0)) if abs(nrm.y)<.93 else Vector((1,0,0))).normalized();s=nrm.cross(t)
  occ1=occ2=0.
  for k in range(M):
   f=(k+.5)/M;a=k*2.399963229728653;r=math.sqrt(f);ray=(t*math.cos(a)+s*math.sin(a))*r+nrm*math.sqrt(1-f)
   _,_,_,hit=bvh.ray_cast(base,ray,.095)
   if hit is None:continue
   occ1+=max(0.,1.-hit/.028)**1.35;occ2+=(1.-hit/.095)**1.35
  # Inward ray length proxy is used only for the weak transmission term.
  _,_,_,thick=bvh.ray_cast(ori-nrm*.0015,-nrm,.041)
  thin=0. if thick is None or thick<.001 else max(0.,1.-(thick+.0015)/.041)**1.8
  out[i]=[1-occ1/M,1-occ2/M,thin]
 return out
def raster(uv,faces,col,size=512):
 im=np.zeros((size,size,3),dtype='f4');cnt=np.zeros((size,size),dtype='f4')
 for tri in faces:
  xy=uv[tri]*size-.5;p,q,r=xy;lo=np.maximum(0,np.ceil(xy.min(0)).astype(int));hi=np.minimum(size-1,np.floor(xy.max(0)).astype(int))
  if any(lo>hi):continue
  x,y=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1));a=q-p;b=r-p;det=a[0]*b[1]-a[1]*b[0]
  if abs(det)<1.e-10:continue
  xx=x-p[0];yy=y-p[1];l=(xx*b[1]-yy*b[0])/det;m=(a[0]*yy-a[1]*xx)/det;ok=(l>=-.00001)&(m>=-.00001)&(l+m<=1.00001)
  if not ok.any():continue
  xi,yi=x[ok],y[ok];vv=col[tri];im[yi,xi]+=vv[0]+(vv[1]-vv[0])*l[ok,None]+(vv[2]-vv[0])*m[ok,None];cnt[yi,xi]+=1
 mask=cnt>0;im/=np.maximum(cnt[:,:,None],1)
 # deterministic edge dilation for mip filtering. Empty far margins = fully exposed skin.
 for j in range(12):
  acc=np.zeros_like(im);cnt=0.*cnt
  for dy,dx in [(0,1),(0,-1),(1,0),(-1,0)]:
   mm=np.roll(mask,(dy,dx),(0,1));acc+=np.roll(im,(dy,dx),(0,1))*mm[:,:,None];cnt+=mm
  fill=(~mask)&(cnt>0);im[fill]=acc[fill]/cnt[fill,None];mask|=fill
 im[~mask]=[1,1,0]
 return im
def write_png(p,rgb):
 import zlib
 s=len(rgb);px=(rgb.clip(0,1)*255+.5).astype('u1')
 raw=b''.join(b'\x00'+line.tobytes() for line in px)
 def ck(tag,data):
  return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data)&0xffffffff)
 p.write_bytes(b'\x89PNG\r\n\x1a\n'+ck(b'IHDR',struct.pack('>2I5B',s,s,8,2,0,0,0))+ck(b'IDAT',zlib.compress(raw,9))+ck(b'IEND',b''))
for (p,n,uv,faces),name in zip(sets,['body','face']):
 val=get_samples(p,n);img=raster(uv,faces,val);write_png(folder/('data/studio/'+name+'_visibility.png'),img)
 print(name,'samples',len(n),'channel percentiles',np.percentile(val,[0,5,50,99],axis=0).round(3).tolist())
