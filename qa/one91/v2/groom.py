from pathlib import Path
import numpy as np,struct,json,sys
b=Path(sys.argv[1]).read_bytes()
l=struct.unpack_from('<I',b,12)[0]
d=json.loads(b[20:20+l])
views=d['bufferViews']
parts=[np.frombuffer(b,dtype=t,count=v['byteLength']//np.dtype(t).itemsize,offset=l+28+v['byteOffset']).reshape(-1,w).copy() for t,w,v in zip(['f']*5+['H','B'],[3,3,4,2,2,3,4],views)]
p,n,t,uv,key,idx,c=parts
# Refit the authored Serein ribbon grids without modifying their atlas keys.
def unit(x):
 return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-10)
def ramp(x):
 x=np.clip(x,0,1)
 return x*x*(3-2*x)
def fair(x,strength=.19):
 q=x.copy()
 q[1:-1]+=strength*(x[:-2]+x[2:]-2*x[1:-1])
 return q
extra=[]
count=len(p)
for k in np.unique(key[:,0]):
 ids=np.where(key[:,0]==k)[0]
 cols=len(np.unique(uv[ids,0]))
 ids=ids.reshape(-1,cols)
 assert np.all(np.diff(uv[ids,0],axis=1)>0)
 v=uv[ids,1:2]
 x=p[ids]
 # Soften the angular silhouette. Anchor the part and avoid smoothing
 # the root of the hairline into the forehead.
 smooth=fair(fair(x,.20),.16)
 x+=(smooth-x)*ramp(v*8)
 crown=ramp((x[:,:,1:2]-1.49)/.19)*ramp(v*14)
 radial=unit(x-[0,1.56,0])
 x+=radial*crown*(.003+.002*np.cos(k*48))
 # Open the body of the lock and taper the tips.
 axis=x.mean(1,keepdims=True)
 u=key[ids,1:2]
 x+=(x-axis)*(.10*ramp(u*3)-.19*ramp((u-.83)/.17))
 p[ids]=x
 n[ids]=unit(fair(fair(n[ids],.21),.12))
 t[ids,:3]=unit(x[:,1:]-x[:,:-1])[:,0:1] if cols==2 else unit(fair(t[ids,:3]))
 if cols!=4:continue
 # One fine secondary ribbon per medium lock. Diverge and rejoin along
 # the existing path, using its guide coordinate and a separate atlas seed.
 rows=len(ids)
 s=v[:,0]
 side=unit(x[:,-1]-x[:,0])
 seed=float((k*137.1)%1)
 phase=2*np.pi*seed
 center=x[:,1 if seed<.5 else 2].copy()
 lift=ramp((s-.05)*4)*(.004+.003*np.sin(10*s+phase))
 center+=unit(center-[0,1.55,0])*lift
 center+=side*(.012*np.sin(8*s+phase)*ramp((s-.23)*2))
 center[:,1:2]+=.012*np.sin(phase)*s*s
 width=(.00065+.00065*seed)*(1-.90*ramp((s-.74)/.26))
 q=np.stack([center-side*width,center+side*width],1)
 ii=ids[:,[0,-1]]
 tex=uv[ii].copy()
 tex[:,:,0]=.35+.24*tex[:,:,0]
 attr=key[ii].copy()
 attr[:,:,0]=int(k)+.53+.46*seed
 tt=t[ii].copy()
 tt[:,:,:3]=side[:,None,:]
 start=count+np.arange(rows-1)*2
 faces=(start[:,None,None]+np.array([[0,1,3],[0,3,2]])).reshape(-1,3)
 extra.append((q,n[ii],tt,tex,attr,faces,c[ii]))
 count+=rows*2
for i,a in enumerate(parts):
 parts[i]=np.concatenate([a]+[m[i].reshape(-1,a.shape[1]) for m in extra]).astype(a.dtype)
p,n,t,uv,key,idx,c=parts
t[:,:3]=unit(t[:,:3]-n*(t[:,:3]*n).sum(1,keepdims=True))
# Area weighted derivative of the longitudinal simulation coordinate.
a,b,e=idx.T
ab=p[b]-p[a];ac=p[e]-p[a]
cross=np.cross(ab,ac)
area=np.linalg.norm(cross,axis=1,keepdims=True)
assert area.min()>1e-12 and idx.max()==len(p)-1
g=np.cross((key[b,1:]-key[a,1:])*ac-(key[e,1:]-key[a,1:])*ab,unit(cross))
den=np.zeros((len(p),1))
num=np.zeros_like(p)
for ids in [a,b,e]:
 np.add.at(den,ids,area)
 np.add.at(num,ids,g)
c[:,:3]=np.clip(np.rint(128+8*num/np.maximum(den,1e-15)),0,255)
buf=bytearray()
for i,data in enumerate(parts):
 assert np.isfinite(data).all()
 d['accessors'][i]['count']=len(data) if i!=5 else data.size
 views[i].update(byteOffset=len(buf),byteLength=data.nbytes)
 buf.extend(data.tobytes())
 buf.extend(bytes(-len(buf)%4))
d['accessors'][0].update(min=p.min(0).tolist(),max=p.max(0).tolist())
d['buffers'][0]['byteLength']=len(buf)
meta=json.dumps(d,separators=(',',':')).encode()
meta+=b' '*(-len(meta)%4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(buf),len(meta),b'JSON')+meta+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
print('Serein',len(p),'vertices',len(idx),'triangles',len(extra),'secondary locks')
