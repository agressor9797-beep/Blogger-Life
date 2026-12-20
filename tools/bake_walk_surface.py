"""Conservative smooth upper support surface for floor, rug/fringe and bath tiles/mat.
Rasterize upward-facing, walkable low triangles in the actual apartment GLB. Furniture
and bathtub rim are not walkable: routing is still governed by apartment walk graph.
Include neighboring cells to cover subcell triangle edges. Height everywhere >= actual
walkable surface; outward ramp smooths the contact instead of hard snapping to steps.
"""
import struct,json,base64
from pathlib import Path
import numpy as np
from scipy import ndimage
from PIL import Image,ImageDraw
d=Path('project/data');buf=(d/'starter.glb').read_bytes();n=struct.unpack_from('<I',buf,12)[0];g=json.loads(buf[20:20+n]);b=memoryview(buf)[28+n:]
x0,z0=-3.55,-2.35; dx=.0125; W,H=568,384
def arr(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 return np.frombuffer(b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),dtype={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],count=a['count']*{'VEC3':3,'SCALAR':1}[a['type']]).reshape(a['count'],-1)
T=[]
for nd in g['nodes']:
 if nd.get('name') not in ('Bath','Floor','Rug'):continue
 assert all(k not in nd for k in ('matrix','rotation','translation','scale'))
 for pr in g['meshes'][nd['mesh']]['primitives']:
  p=arr(pr['attributes']['POSITION']);t=p[arr(pr['indices']).astype(int).reshape(-1,3)]
  face=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
  use=(face[:,1]>1e-9)&(t[:,:,1].max(1)>.0002)&(t[:,:,1].max(1)<.056)
  T.extend(t[use])
im=Image.new('L',(W,H));draw=ImageDraw.Draw(im)
for t in sorted(T,key=lambda t:t[:,1].max()):
 xy=np.round((t[:,[0,2]]-[x0,z0])/dx).astype(int)
 draw.polygon(list(map(tuple,xy)),fill=int(np.ceil(t[:,1].max()/.00025)))
raw=ndimage.maximum_filter(np.array(im),size=3).astype('float32')
def smooth_upper(raw):
 radius=6; ix=np.arange(-radius,radius+1);distance=np.hypot(ix[:,None],ix)
 return ndimage.grey_dilation(raw,structure=-distance*dx*.60/.00025)
surf=np.clip(np.ceil(smooth_upper(raw)),0,255).astype('uint8')
# Exact local-constant shortcut for maximum foot radius 24 cm around ankle.
flat=(ndimage.maximum_filter(surf,size=45)==ndimage.minimum_filter(surf,size=45)).astype('uint8')
def encode(a):
 import zlib
 return base64.b64encode(zlib.compress(a.tobytes(),9)).decode()
out=dict(w=W,h=H,x=x0,z=z0,dx=dx,height=encode(surf),flat=encode(flat))
(d/'walk_surface.json').write_text(json.dumps(out,separators=(',',':'))+'\n')
print(len(T),'walkable triangles; atlas',W,H,'raw meters max',.00025*np.max(raw),'bytes', (d/'walk_surface.json').stat().st_size)
