"""Build mobile maps from Poly Haven CC0 originals, with checksum-guarded downloads.
Consumes JSON metadata from https://api.polyhaven.com/files/{id} or fetches if absent.
Run with python (Pillow, NumPy); intermediate sources are not required by the game."""
import json, pathlib, hashlib, subprocess, re
import numpy as np
from PIL import Image,ImageFilter
p=pathlib.Path(__file__).resolve().parent; target=p.parents[1]/'project/data/atelier_room'; target.mkdir(parents=True,exist_ok=True)
def get(jfile, asset, keys, out):
 j=p/jfile
 if not j.exists():subprocess.run(['curl','-fLsS','https://api.polyhaven.com/files/'+asset,'-o',str(j)],check=True)
 m=json.loads(j.read_text())
 for k in keys:m=m[k]
 f=p/out
 if not f.exists():subprocess.run(['curl','-fLsS',m['url'],'-o',str(f)],check=True)
 b=f.read_bytes()
 assert hashlib.md5(b).hexdigest()==m['md5']
 return f
def load(k):return np.float32(Image.open(get('wood.json','wood_table_001',[k,'1k','jpg'],'wood_'+k+'.jpg')).convert('RGB'))/255
c=load('Diffuse'); a=load('arm'); n=load('nor_gl')
gray=c @ np.array([.299,.587,.114]); print('wood luma q',np.percentile(gray,[5,50,95]))
# Preserve grain and medullary rays; encode relief, measured roughness, tangent normal XY.
gray=np.clip(.50+(gray-np.median(gray))*2.3,.04,.97)
Image.fromarray(np.uint8(np.clip(np.stack([gray,a[...,1],n[...,0],n[...,1]],axis=2),0,1)*255)).save(target/'oak_relief.png',optimize=True)
f=get('yard.json','urban_courtyard_02',['hdri','2k','hdr'],'courtyard.hdr').open('rb')
while not (s:=f.readline()).startswith(b'-Y '):
 if s==b'': raise IOError("Invalid HDR")
h,w=map(int,re.findall(rb'\d+',s)); rgbe=np.zeros((h,w,4),np.uint8)
for row in range(h):
 head=f.read(4); assert list(head[:2])==[2,2] and int.from_bytes(head[2:],'big')==w
 for ch in range(4):
  x=0
  while x<w:
   count=f.read(1)[0]
   if count>128:
    size=count-128;rgbe[row,x:x+size,ch]=f.read(1)[0]
   else:
    size=count;rgbe[row,x:x+size,ch]=np.frombuffer(f.read(size),np.uint8)
   x+=size
rgb=np.ldexp(np.float32(rgbe[:,:,:3])+.5,rgbe[:,:,3:].astype(np.int32)-136)
# Neutral photographic shoulder with reserved display headroom for glass highlights.
rgb=rgb*1.25
l=rgb@np.array([.2126,.7152,.0722])
rgb=rgb/(.55+l[:,:,None]);rgb=np.clip(rgb,0,1)
rgb=np.where(rgb<=.0031308,12.92*rgb,1.055*np.power(rgb,1/2.4)-.055)
# Keep only the visible sector and add fine spatial detail from the photographer's 8K
# tonemapped original. The 2K HDR capture still sets exposure, atmosphere and colour.
def crop_sector(im):
 w,h=im.size; return im.crop((9*w//32,11*h//32,17*w//32,21*h//32)).resize((1280,800),Image.Resampling.LANCZOS)
low=crop_sector(Image.fromarray(np.uint8(np.clip(rgb,0,1)*246)))
hi=crop_sector(Image.open(get('yard.json','urban_courtyard_02',['tonemapped'],'courtyard_detail.jpg')).convert('RGB'))
detail=np.float32(hi)-np.float32(hi.filter(ImageFilter.GaussianBlur(2.1)))
delta=np.clip(detail @ np.array([.2126,.7152,.0722]),-21.,21.)
enhanced=np.uint8(np.clip(np.float32(low)+.7*delta[:,:,None],0,249))
Image.fromarray(enhanced).save(target/'courtyard.jpg',quality=92,subsampling=0,optimize=True)
