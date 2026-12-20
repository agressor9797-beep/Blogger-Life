"""Build small dorsal plates directly on the distal skin and transfer its weights."""
from pathlib import Path
import copy,sys
import numpy as np
from refit_upper40 import GLB,surfaces,unit
p=Path(sys.argv[1]);g=GLB(p);pr=surfaces(g,'body')[0];a=pr['attributes']
v=g.acc(a['POSITION']).copy();f=g.acc(pr['indices']).reshape(-1,3)
j=g.acc(a['JOINTS_0']).copy();w=g.acc(a['WEIGHTS_0']).copy()
body=next(n for n in g.doc['nodes'] if n.get('name')=='body');skin=g.doc['skins'][body['skin']]
names=[g.doc['nodes'][i]['name'] for i in skin['joints']]
P=[];N=[];J=[];W=[];I=[]
for side in [-1,1]:
 for digit in ['Thumb','Index','Middle','Ring','Little']:
  bi=names.index(digit+'3.'+('L' if side==1 else 'R'))
  wt=((j==bi)*w).sum(1)
  tris=f[wt[f].max(1)>.25]
  D=np.array([0.,.66,.75]) if digit=='Thumb' else np.array([0.,1.,0.])
  D/=np.linalg.norm(D)
  X=np.array([side,0.,0.]);Z=np.cross(D,X)
  basis=np.stack([X,Z,D]);q=v@basis.T;tip=q[wt>.52,0].max()
  band=q[(wt>.4)&(q[:,0]>tip-.011)]
  width=np.ptp(band[:,1]);cz=(band[:,1].min()+band[:,1].max())*.5
  l=min(.012,width*.68);width=min(.012,width*.59)
  tri=q[tris];ab=tri[:,1,:2]-tri[:,0,:2];ac=tri[:,2,:2]-tri[:,0,:2]
  det=ab[:,0]*ac[:,1]-ab[:,1]*ac[:,0];usable=abs(det)>1e-12;det=np.where(usable,det,1)
  start=len(P)
  for row in range(5):
   for col in range(5):
    t=row/2-1;u=col/2-1
    xy=[tip-.0049-l*.5+t*l*.5*(1-.18*u*u),cz+u*width*.5*(1-.18*t*t)]
    cross=[]
    for edge in range(3):
     aa=tri[:,edge,:2];bb=tri[:,(edge+1)%3,:2];dx=bb[:,0]-aa[:,0]
     mask=((aa[:,0]-xy[0])*(bb[:,0]-xy[0])<=0)&(abs(dx)>1e-10)
     cross.extend(aa[mask,1]+(xy[0]-aa[mask,0])/dx[mask]*(bb[mask,1]-aa[mask,1]))
    runs=np.split(np.sort(cross),np.flatnonzero(np.diff(np.sort(cross))>.005)+1)
    cross=max(runs,key=len)
    assert len(cross)>=2,(digit,side,row,col)
    xy[1]=(min(cross)+max(cross))*.5+u*.32*(max(cross)-min(cross))*(1-.18*t*t)
    h=xy-tri[:,0,:2];b=(h[:,0]*ac[:,1]-h[:,1]*ac[:,0])/det;c=(ab[:,0]*h[:,1]-ab[:,1]*h[:,0])/det
    ok=usable&(b>=-1e-5)&(c>=-1e-5)&(b+c<=1.00001)
    assert np.any(ok),(digit,side,row,col)
    heights=(1-b-c)*tri[:,0,2]+b*tri[:,1,2]+c*tri[:,2,2];k=np.argmax(np.where(ok,heights,-999))
    P.append(np.array([*xy,heights[k]+.00028+.00046*(1-u*u)*(1-t*t)])@basis)
    weights=np.zeros(len(names))
    for vi,bw in zip(tris[k],[1-b[k]-c[k],b[k],c[k]]):np.add.at(weights,j[vi],bw*w[vi])
    ids=np.argsort(weights)[-4:][::-1];J.append(ids);W.append(weights[ids]/sum(weights[ids]))
    if row and col:
     i=len(P)-1;I.extend([[i-6,i-1,i],[i-6,i,i-5]])
  # Preserve winding toward the dorsal surface on both sides.
  for idx in range(len(I)-32,len(I)):
   a0,b0,c0=np.asarray(P)[I[idx]]
   if np.dot(np.cross(b0-a0,c0-a0),D)<0:I[idx].reverse()
P=np.array(P);I=np.array(I);N=np.zeros_like(P)
for tri in I:
 a0,b0,c0=P[tri];N[tri]+=np.cross(b0-a0,c0-a0)
N=unit(N)
def acc(data,dtype,code,kind):
 data=np.asarray(data,dtype=dtype);g.bin.extend(bytes(-len(g.bin)%4));off=len(g.bin);buf=data.tobytes();g.bin.extend(buf)
 view=len(g.doc['bufferViews']);g.doc['bufferViews'].append(dict(buffer=0,byteOffset=off,byteLength=len(buf)))
 item=dict(bufferView=view,componentType=code,count=len(data),type=kind)
 if kind=='VEC3':item.update(min=data.min(0).tolist(),max=data.max(0).tolist())
 g.doc['accessors'].append(item);return len(g.doc['accessors'])-1
attrs={'POSITION':acc(P,'<f4',5126,'VEC3'),'NORMAL':acc(N,'<f4',5126,'VEC3'),'JOINTS_0':acc(J,'<u2',5123,'VEC4'),'WEIGHTS_0':acc(W,'<f4',5126,'VEC4')}
mi=len(g.doc['materials']);g.doc['materials'].append(dict(name='Natural nail',pbrMetallicRoughness=dict(baseColorFactor=[.76,.46,.40,1.],roughnessFactor=.48,metallicFactor=0)))
mesh=len(g.doc['meshes']);g.doc['meshes'].append(dict(name='Nail plates',primitives=[dict(attributes=attrs,indices=acc(I.ravel(),'<u2',5123,'SCALAR'),material=mi)]))
idx=g.doc['nodes'].index(body);new=copy.deepcopy(body);new.update(name='Fingernails',mesh=mesh);node=len(g.doc['nodes']);g.doc['nodes'].append(new)
for parent in [*g.doc['nodes'],*g.doc['scenes']]:
 for key in ['children','nodes']:
  if idx in parent.get(key,[]):parent[key].append(node)
g.bin.extend(bytes(-len(g.bin)%4));g.doc['buffers'][0]['byteLength']=len(g.bin);g.save(p)
