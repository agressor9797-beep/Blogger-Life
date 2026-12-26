"""Bake localized rest-space sculpt and fabric drape. Input is the untouched #37
project (the three court pieces retain their original CC BY 3.0 provenance).
Usage: python tools/sculpt_atelier38.py PATH_TO_37/project PATH_TO_38/project
No procedural geometry/body-copy garment. Warps original independently rigged
garment patterns in metres, differentiates the field for tangent-space shading.
"""
import sys,json,struct,pathlib,base64
import numpy as np
def gate(a,b,x):
 t=np.clip((x-a)/(b-a),0.,1.);return t*t*(3.-2.*t)
def gauss(q):return np.exp(-np.minimum(q*q,80))
def norm(a):return a/np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1e-18)
def sculpt(p,name):
 x,y,z=p.T;u=np.abs(x);v=np.zeros_like(p)
 if name in ['body','shirt','Luna','Noir','Rider','Haze','Cloud','sportbra','tennisdress']:
  # Gravity and rib cage support: move the broad medial dome to two lateral
  # load-bearing volumes. Average projection does not grow, neck stays locked.
  chest=gate(1.137,1.185,y)*(1-gate(1.287,1.345,y))*gate(.005,.087,z)*(1-gate(.105,.155,u))
  fit={'body':1.,'Luna':.90,'shirt':.72,'Noir':.80,'Rider':.4,'Haze':.4,'Cloud':.47,'sportbra':.62,'tennisdress':.47}[name]
  lobe=gauss((u-.062)/.043)*gauss((y-1.217)/.046)
  mid=gauss(x/.030)*gauss((y-1.229)/.067)
  pole=gauss((u-.047)/.056)*gauss((y-1.265-.17*u)/.033)
  v[:,2]+=chest*fit*(.0022*lobe-.019*mid-.0060*pole)
  v[:,1]+=chest*fit*(-.006*lobe+.0015*mid);v[:,0]+=chest*fit*.0034*lobe*np.tanh(x/.029)
 # Raised soft diagonal compression folds fan out from side seam and waist.
 # Radial field is common across lining, seam tape, panels and zipper.
 def drape(rad,center=-.014):
  radial=norm(np.column_stack([x,np.zeros_like(y),(z-center)*1.12]));v[:]+=radial*rad[:,None]
 if name in ['Haze','Cloud','shirt','Noir','Rider','tennisdress','sportbra']:
  amp={'Haze':.009,'Cloud':.0085,'shirt':.0058,'Noir':.004,'Rider':.0055,'tennisdress':.0064,'sportbra':.00225}[name]
  free=gate(.012,.115,u)*(1-gate(.13,.205,u))
  waist=.99 if name in ['Haze','Cloud','Noir','tennisdress'] else 1.099
  if name=='sportbra':waist=1.132
  a=waist+.065+u*.40+.012*np.tanh(x*23)
  b=waist+.100+.18*u+.011*np.sin(12*x+1.2)
  c=1.203+.52*(u-.092)+.007*np.sin(17*x)
  fold=gauss((y-a)/.018)*gauss((u-.097)/.076)+.76*gauss((y-b)/.012)*gauss((x-.046)/.082)
  fold+=.72*gauss((y-c)/.012)*gauss((u-.104)/.055)
  rad=amp*fold*free*(.60+.40*gate(-.06,.065,z))
  if name in ['tennisdress','sportbra']:
   # Tensioned stretch jersey does not bunch like a loose cotton shirt. Keep
   # the silhouette continuous at the underarm and the elastic waistband.
   rad*=.44*(.22+.78*gate(-.005,.12,z))
  drape(rad)
 if name in ['tennisdress','Muse']:
  # Variable-width gravity folds anchored by the hip seam and the hem.
  a=np.arctan2(x,(z+.016)*1.19);h=(y-.70)/.30
  free=(1-gate(.736,.967,y))*gate(.676,.700,y)
  ridges=0*x
  for theta,lean,w,f in [(-2.78,.19,.14,.78),(-2.10,-.12,.19,.82),(-1.52,.13,.14,.62),(-.98,.32,.16,1),(-.36,.29,.195,.85),(.24,-.24,.16,.93),(.80,-.27,.16,.77),(1.49,.09,.19,.9),(2.23,-.19,.16,.94),(2.78,.11,.14,.53)]:
   d=a-theta-lean*h-.07*np.sin(3*h+theta);d=np.arctan2(np.sin(d),np.cos(d));ridges+=f*gauss(d/w)
  if name=='tennisdress':
   # A broad return valley plus a slightly rising falling hem makes the
   # gravity folds read as draped cloth, not a painted white cone.
   low=free*(1.-.44*gate(.16,.22,u))
   valleys=.5+.5*np.cos(5*a+.40*h+1.0)
   drape(low*(.021*ridges-.0038*valleys))
   v[:,1]+=low*(.0052*(.48*np.sin(4*a+.8)-.75*ridges)+.0019*np.sin(2*a-.22))
  else:drape(.012*free*ridges)
 if name in ['Jeans','Riviera','shorts']:
  # Folds converge at front hip crease and fade before reaching crotch or side seam.
  crotch=gate(.015,.065,u)*(1-gate(.142,.209,u))
  crease=.895+(u-.07)*.40+.012*np.tanh(x*18)
  drape(.0058*crotch*(.8*gauss((y-crease)/.015)+.50*gauss((y-crease+.037)/.013))*gate(-.015,.085,z))
 return p+v
def apply(p,n,name,tang=None):
 q=sculpt(p,name)
 # Local differential transports existing split normals; no UV seam welding.
 J=np.broadcast_to(np.eye(3),(len(p),3,3)).copy();active=np.linalg.norm(q-p,axis=1)>1.e-9
 if np.any(active):
  for a in range(3):
   h=np.zeros(3);h[a]=.00014
   J[active,:,a]=(sculpt(p[active]+h,name)-sculpt(p[active]-h,name))/.00028
  assert np.linalg.det(J).min()>.50,(name,np.linalg.det(J).min())
 nn=n.copy();nn[active]=norm(np.linalg.solve(J[active].transpose(0,2,1),n[active,:,None])[:,:,0])
 if tang is not None:
  ta=tang.copy();t=ta[active,:3]
  t=np.einsum('ijk,ik->ij',J[active],t);ta[active,:3]=norm(t-nn[active]*np.sum(nn[active]*t,axis=1)[:,None])
 else:ta=None
 return q,nn,ta,int(active.sum())
class GLB:
 def __init__(self,path):
  b=path.read_bytes();s=struct.unpack_from('<I',b,12)[0];self.doc=json.loads(b[20:20+s]);self.bin=bytearray(b[28+s:])
 def acc(self,i):
  a=self.doc['accessors'][i];v=self.doc['bufferViews'][a['bufferView']];ty={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']];k={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1}[a['type']]
  return np.ndarray((a['count'],k),dtype=ty,buffer=self.bin,offset=a.get('byteOffset',0)+v.get('byteOffset',0),strides=(v.get('byteStride',k*np.dtype(ty).itemsize),np.dtype(ty).itemsize))
 def save(self,p):
  doc=json.dumps(self.doc,separators=(',',':')).encode();doc+=b' '*(-len(doc)%4);raw=self.bin
  p.write_bytes(struct.pack('<4s4I',b'glTF',2,len(doc)+len(raw)+28,len(doc),0x4e4f534a)+doc+struct.pack('<II',len(raw),0x004e4942)+raw)
def subdiv(v,t):
 # Add sample vertices specifically to the coarse Court textile. Linear midpoint
 # refinement retains UV islands and physical shell; interpolate *named* influences.
 edges=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),axis=1)
 edges,i=np.unique(edges,axis=0,return_inverse=True);i=i.reshape(3,-1).T+len(v)
 va,vb=v[edges[:,0]],v[edges[:,1]];vv=(va+vb)*.5;vv[:,3:6]=norm(vv[:,3:6])
 # Capped Phong midpoint projection removes long planar diagonals without
 # rounding sewn rims or moving the source control vertices and skin weights.
 mid=vv[:,:3].copy();na=va[:,3:6];nb=vb[:,3:6]
 bend=-.5*(((mid-va[:,:3])*na).sum(1)[:,None]*na+((mid-vb[:,:3])*nb).sum(1)[:,None]*nb)
 use=gate(.48,.91,(na*nb).sum(1))*(1.-gate(.055,.13,np.linalg.norm(va[:,:3]-vb[:,:3],axis=1)))
 vv[:,:3]+=bend*use[:,None]*np.minimum(1.,.0016/np.maximum(np.linalg.norm(bend,axis=1),1e-9))[:,None]
 vv[:,16:19]=norm(vv[:,16:19]);vv[:,19]=va[:,19]
 w=np.zeros((len(edges),int(v[:,8:12].max()+1)));rows=np.arange(len(edges))
 for src in [va,vb]:
  for k in range(4):np.add.at(w,(rows,src[:,8+k].astype(int)),src[:,12+k]*.5)
 j=np.argsort(-w,axis=1,kind='stable')[:,:4];wg=np.take_along_axis(w,j,axis=1)
 vv[:,8:12]=j;vv[:,12:16]=wg/np.maximum(1e-12,wg.sum(1)[:,None])
 a,b,c=t.T;ab,bc,ca=i.T
 return np.vstack([v,vv]),np.vstack([np.c_[a,ab,ca],np.c_[ab,b,bc],np.c_[ca,bc,c],np.c_[ab,bc,ca]])
def main():
 src,dst=map(pathlib.Path,sys.argv[1:3]); assert src.resolve()!=dst.resolve()
 for fname in ['one','kit']:
  path=pathlib.Path('data/'+fname+'.glb');g=GLB(src/path)
  for nd in g.doc['nodes']:
   if 'mesh' not in nd:continue
   name=nd['name']
   if name in ['hair','mouth','sneakers','Iris','Jade','Stride','Court']:continue
   for i,pr in enumerate(g.doc['meshes'][nd['mesh']]['primitives']):
    if name=='body' and i>0:continue
    a=pr['attributes'];p=g.acc(a['POSITION']);n=g.acc(a['NORMAL'])
    new,nn,_,k=apply(p.astype(float),n.astype(float),name)
    if not k:continue
    p[:]=new;n[:]=nn;v=g.doc['accessors'][a['POSITION']];v.update(min=p.min(0).tolist(),max=p.max(0).tolist())
    print(name,i,k,'of',len(p),'vertices corrected')
  g.save(dst/path)
 for name in ['tennisdress','sportbra']:
  path=pathlib.Path('data/batch1/'+name+'.json');s=base64.b64decode(json.loads((src/path).read_text())['stream']);n,nidx=struct.unpack_from('<II',s);v=np.frombuffer(s,'<f4',n*20,8).reshape(-1,20).astype(float);f=np.frombuffer(s,'<u4',nidx,8+80*n).reshape(-1,3)
  v,f=subdiv(v,f);q,nn,ta,k=apply(v[:,:3],v[:,3:6],name,v[:,16:20]);v[:,:3]=q;v[:,3:6]=nn;v[:,16:20]=ta
  raw=struct.pack('<II',len(v),f.size)+v.astype('<f4').tobytes()+f.astype('<u4').tobytes()
  (dst/path).write_text(json.dumps({'stream':base64.b64encode(raw).decode()},separators=(',',':')))
  print(name,n,'->',len(v),'vertices',nidx//3,'->',len(f),'triangles')
if __name__=='__main__':main()
