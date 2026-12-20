import numpy as np, ctypes, sys,json,struct,os
from pathlib import Path
from numpy.ctypeslib import ndpointer
lib=ctypes.CDLL(str(Path(__file__).with_name('exact.so').resolve())); FF=ndpointer(dtype=np.float32,flags='C_CONTIGUOUS');II=ndpointer(dtype=np.int32,flags='C_CONTIGUOUS');DD=ndpointer(dtype=np.float64,flags='C_CONTIGUOUS'); I=ctypes.c_int;lib.init.argtypes=[I,FF];lib.audit.argtypes=[I,I,FF,II,FF,FF,DD]
D=Path('project/data'); tris=[]
def glb(name):
 buf=(D/(name+'.glb')).read_bytes();n=struct.unpack_from('<I',buf,12)[0];g=json.loads(buf[20:20+n]);d=memoryview(buf)[28+n:]
 def arr(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];return np.frombuffer(d,offset=v.get('byteOffset',0)+a.get('byteOffset',0),dtype={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],count=a['count']*{'VEC3':3,'VEC4':4,'SCALAR':1}[a['type']]).reshape(a['count'],-1)
 return g,arr
g,arr=glb('starter')
for n in g['nodes']:
 if n.get('name') not in ['Rug','Floor','Bath']:continue
 for pr in g['meshes'][n['mesh']]['primitives']:
  p=arr(pr['attributes']['POSITION']);t=p[arr(pr['indices']).astype(int).reshape(-1,3)]
  tris.extend(t[(t[:,:,1].max(axis=1)<.056)&(t[:,:,1].max(axis=1)>0)])
lib.init(len(tris),np.ascontiguousarray(tris,dtype=np.float32))
fix=json.loads((D/'stride_skin_corrections.json').read_text())
order=['Foot.L','Foot.R','Shin.L','Shin.R','Thigh.L','Thigh.R','Knee.L','Knee.R']
def geom(which, keys):
 g,a=glb(which);pos=[];joint=[];weight=[]
 for n in g['nodes']:
  tag=n.get('name')
  if tag not in keys:continue
  names=[g['nodes'][i]['name'] for i in g['skins'][n['skin']]['joints']]
  for ix,pr in enumerate(g['meshes'][n['mesh']]['primitives']):
   if tag=='body' and ix:continue
   at=pr['attributes'];p=a(at['POSITION']);j=a(at['JOINTS_0']);w=a(at['WEIGHTS_0'])
   mask=p[:,1]<(.121 if tag=='body' else .18)
   if not mask.any():continue
   for v,js,ws in zip(p[mask],j[mask],w[mask]):
    b=[names[i] if k>0 else None for i,k in zip(js,ws)]
    if tag=='Stride':
     side=fix.get(','.join(str(i) for i in np.round(v.astype('float64')*1e5).astype(int)))
     if side:b=[x.split('.')[0]+'.'+side if x and x.split('.')[0] in ['Thigh','Foot','Knee','Shin'] else x for x in b]
    if any(x is not None and x not in order for x in b):continue
    pos.append(v);joint.append([order.index(x) if x else -1 for x in b]); weight.append(ws)
 return pos,joint,weight
b=[];j=[];w=[]
for sec in json.loads((D/'feet.json').read_text()):
 for v in sec[2]:
  if v[1]>=121:continue
  b.append(np.array(v[:3])*.001);j.append([0 if sec[0]>0 else 1,-1,-1,-1]);w.append([1,0,0,0])
std=geom('one',{'body','sneakers'}); court=geom('kit',{'Court'}); stride=geom('kit',{'Stride'})
for shoe in range(5):
 points,joints,weights=([b,j,w] if shoe==0 else std if shoe in (1,2) else [a+b for a,b in zip(std,court)] if shoe==3 else stride)
 p=np.ascontiguousarray(points,dtype=np.float32);joints=np.ascontiguousarray(joints,dtype=np.int32);weights=np.ascontiguousarray(weights,dtype=np.float32)
 mats=np.fromfile(Path(sys.argv[1])/f'trace{shoe}.bin',np.float32);out=np.zeros(7)
 lib.audit(len(points),mats.size//96,p,joints,weights,mats,out)
 print('mode',shoe,'vertices',len(points),'frames',mats.size//96,'min mm',round(out[0]*1000,4),'worst frame',int(out[1]),'n penetrating',int(out[3]),'xyz',np.round(out[4:],4),flush=True)
