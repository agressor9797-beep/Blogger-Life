from groom import *
import hair_gradient63 as hg
from pathlib import Path
out=Path('out/Game/data/studio')
vs=[];norm=[];tan=[];uv=[];uv2=[];idx=[]
for v,zone,seed,level,kind in cards:
 n,w=v.shape[:2]
 ids=np.unique(np.rint(np.linspace(0,n-1,round(n*(.72 if level==2 else .85)))).astype(int))
 t=ids/(n-1)
 v=v[ids]*.001;n=len(ids)
 T=unit(np.gradient(v,axis=1));D=unit(np.gradient(v,axis=0))
 N=unit(np.cross(T,D))
 sign=1 if N[2,w//2,1]>0 else -1
 o=len(vs)
 vs.extend(v.reshape(-1,3));norm.extend(sign*N.reshape(-1,3));tan.extend(np.c_[T.reshape(-1,3),np.full(n*w,sign)])
 for j in range(n):
  for k in range(w):
   uv.append([k/(w-1),t[j]])
   uv2.append([zone+seed,max(0,(t[j]-.30)/.70)])
   if k<w-1 and j<n-1:
    l=o+j*w+k
    for tri in [[l,l+1,l+w+1],[l,l+w+1,l+w]]:idx.extend(tri[::sign])
attrs={};acc=[];views=[];raw=bytearray()
for name,a in zip(['POSITION','NORMAL','TANGENT','TEXCOORD_0','TEXCOORD_1',''],[vs,norm,tan,uv,uv2,idx]):
 a=np.array(a,'<f4' if name else '<u2')
 assert np.isfinite(a).all()
 if name:attrs[name]=len(acc)
 spec=dict(bufferView=len(acc),componentType=5126 if name else 5123,count=len(a),type='VEC%d'%a.shape[1] if name else 'SCALAR')
 if name=='POSITION':spec.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 acc.append(spec);views.append(dict(buffer=0,byteOffset=len(raw),byteLength=a.nbytes,target=34962 if name else 34963))
 raw+=a.tobytes();raw+=b'\0'*(-len(raw)%4)
doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='Serein')],meshes=[dict(primitives=[dict(attributes=attrs,indices=5,material=0)])],materials=[dict(doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=[.2,.075,.035,1],metallicFactor=0,roughnessFactor=.48))],accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(raw))])
p,u,i,g=hg.calculate(doc,raw)
print(len(p),len(i),p.min(0),p.max(0),np.linalg.norm(norm,axis=1).min())
hg.write(doc,raw,g,out/'Silk.glb')
