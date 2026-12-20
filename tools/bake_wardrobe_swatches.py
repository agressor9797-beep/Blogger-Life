"""Original, periodic textile/sole swatches for Atelier; no source scans.
RGB linear data: tangent X, tangent Y, integrated fibre/cell coverage.
Reproducible with numpy, scipy, PIL. Four-bit/thumbnail imagery is not used.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, maximum_filter
D=Path(__file__).resolve().parents[1]/'project'/'data'/'fabric_pbr'
D.mkdir(parents=True,exist_ok=True)
N=256
Y,X=np.mgrid[:N,:N]/N
R=np.random.default_rng(39)
def field(s):
 a=gaussian_filter(R.normal(size=(N,N)),s,mode='wrap')
 return a/max(.00001,a.std())
def norm(a):
 lo,hi=np.percentile(a,[1,99])
 return np.clip((a-lo)/(hi-lo),0.,1.)
def save(name,z,amp):
 h=norm(z)
 # Centered difference must wrap; Godot's hint_normal flips Y internally.
 gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*amp
 gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5*amp
 den=np.sqrt(1+gx*gx+gy*gy)
 data=np.stack([.5-.5*gx/den,.5+.5*gy/den,.5+.5/den,h],axis=-1)
 Image.fromarray(np.uint8(np.clip(data,0,1)*255+.5),'RGBA').save(D/(name+'.png'),optimize=True)
t=2*np.pi
# Knit loops slope in opposite directions on alternate wales, creating nested V shapes.
rows=Y*12.; cols=X*16.
warp=np.cos(t*(cols+.24*np.cos(t*rows)))
weft=np.cos(t*(rows+.29*np.sin(t*cols)))
knit=.50*warp+.32*weft+.25*warp*weft+.055*field(.9)
save('loop_knit',knit,1.00)
# Two-over/one-under weave, with a continuous twill diagonal captured in the tile.
x=t*X*24;y=t*Y*24
over=.5+.5*np.cos((x-y)/3.)
save('twill',over*(.5+.5*np.cos(x))+(1-over)*(.5+.5*np.cos(y))+.16*over+.033*field(.9),1.25)
# Flat, sealed EVA: sparse shallow pores sit below the planar surrounding foam.
pts=R.random((206,2));d=np.ones((N,N))
for xx,yy in pts:
 dx=np.abs(X-xx);dy=np.abs(Y-yy);q=np.minimum(dx,1-dx)**2+np.minimum(dy,1-dy)**2;d=np.minimum(d,q)
pores=np.exp(-d/(.0054**2))
save('closed_cell',.35-.85*pores+.135*field(3)+.035*field(.9),.65)
# Soft, anisotropic nap with low contrast at distance, not pebbled glossy leather.
nap=gaussian_filter(R.normal(size=(N,N)),(.85,4.6),mode='wrap')
nap/=nap.std()
save('brushed_nap',.68*nap+.31*field(5)+.17*field(1.5),.65)
# Reinforced binding and fine rib knits.
save('cord_rib',.82*np.cos(X*t*20+.12*np.sin(Y*t*4))+.155*np.cos((Y*31.+X*2.)*t)+.07*field(1.6),1.)
# Surface swatches have a physical scale. GLB UV islands for a lace, sole,
# skirt and leg panel are each normalized to [0,1], but very different sizes.
import struct,json
doc=(D.parent/'kit.glb').read_bytes()
chunk=struct.unpack_from('<I',doc,12)[0]
g=json.loads(doc[20:20+chunk]);bin_offset=28+chunk
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 k={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]
 dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']])
 return np.ndarray((a['count'],k),dtype=dt,buffer=doc,offset=bin_offset+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
metres={}
for node in g['nodes']:
 if 'mesh' not in node:continue
 m={}
 for p in g['meshes'][node['mesh']]['primitives']:
  f=acc(p['indices']).reshape(-1,3);pos=acc(p['attributes']['POSITION'])[f];uv=acc(p['attributes']['TEXCOORD_0'])[f]
  pa,pb=pos[:,1]-pos[:,0],pos[:,2]-pos[:,0]
  area=np.linalg.norm(np.cross(pa,pb),axis=1)
  a,z=uv[:,1]-uv[:,0],uv[:,2]-uv[:,0]
  det=a[:,0]*z[:,1]-a[:,1]*z[:,0];good=(abs(det)>1e-7)&(area>1e-10)
  if not good.any():continue
  weights=area[good]
  def wmedian(q):
   v=np.linalg.norm(q/det[good,None],axis=1)
   order=np.argsort(v)
   return round(float(v[order[np.searchsorted(np.cumsum(weights[order]),weights.sum()*.5)]]),5)
  m[g['materials'][p['material']]['name']]=[wmedian(z[good,1,None]*pa[good]-a[good,1,None]*pb[good]),wmedian(-z[good,0,None]*pa[good]+a[good,0,None]*pb[good])]
 metres[node['name']]=m
(D/'uv_metres.json').write_text(json.dumps(metres,indent=1)+'\n')
