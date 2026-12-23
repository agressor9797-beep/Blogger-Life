from data import *
from scipy.sparse import coo_matrix
from scipy.ndimage import distance_transform_edt
from PIL import Image
import io
def G(a):return np.exp(-a*a)
def S(a):a=np.clip(a,0,1);return a*a*(3-2*a)
def norm(a):return a/np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1.e-10)
def relax(v,t):
 u,k,r=np.unique(v.round(3),axis=0,return_index=True,return_inverse=True)
 f=r.reshape(-1)[t];a=f.ravel();b=np.roll(f,-1,1).ravel()
 M=coo_matrix((np.ones(len(a)),(a,b)),shape=(len(u),len(u))).tocsr()
 M=M+M.T;M.data[:]=1
 n=M.sum(1).A
 def lap(x):return M@x/np.maximum(1,n)-x
 q=v[k];w=q.copy()
 for _ in range(3):
  w+=.39*lap(w);w-=.32*lap(w)
 delta=w-q
 delta[(n[:,0]<3)|(n[:,0]>12)]=0
 return (delta/np.maximum(1,np.linalg.norm(delta,axis=1)[:,None]/.84))[r.reshape(-1)]
def sculpt(v,t,kind):
 x,h,z=v.T;u=abs(x);sg=np.sign(x);d=np.zeros_like(v)
 if kind=='head':
  d+=relax(v,t)*(.70-.6*G((h-1539)/22)*G((u-47)/25)-.62*G((h-1477)/10))[:,None]
  face=S((z-60)/24)
  d[:,0]-=sg*face*(2.3*G((h-1478)/35)*G((u-63)/25)+.85*G((h-1448)/15)*G((u-22)/20))
  d[:,2]+=face*(1.9*G((h-1511)/21)*G((u-58)/22)+1.55*G((h-1448)/12)*G(u/22))
  # nasal bridge, alae, columella and philtrum
  d[:,2]+=face*(1.6*G((h-1528)/18)*G(u/8)+1.45*G((h-1507)/5)*G(u/5)+1.1*G((h-1502)/4)*G((u-8)/3)-.95*G((h-1499)/2.5)*G((u-5)/2.2)-.82*G((h-1490)/6)*G(u/3))
  d[:,2]+=face*G(u/16)*(1.55*G((h-1481-.95*G((u-6)/3))/2.7)+1.9*G((h-1471)/3)-.55*G((h-1465)/3))
  d[:,1]+=face*1.35*G((u-19)/6)*G((h-1476)/6)
  a=(u-47)/26
  upper=1557-12*a*a+.9*a
  lower=1526+10*a*a
  d[:,2]+=face*G(a**3)*(1.6*G((h-upper)/3.2)-1.0*G((h-upper-5)/3.1)+.98*G((h-lower)/2.8)+1.3*G((h-1570)/8))
  ear=S((u-87)/10)*S((50-z)/23)*G((h-1527)/36)
  d[:,2]+=ear*(2.3*G((u-111)/4)-2.1*G((u-103)/5)+1.75*G((h-1501)/8))
  d[:,0]+=sg*ear*1.9*G((h-1542)/14)
  d*=S((h-1440)/11)[:,None]
 elif kind=='body':
  arm=S((u-170)/105)*S((h-1160)/90);leg=S((795-h)/95)*S((h-150)/72)
  d+=relax(v,t)*(.87*leg+arm*(.68-.45*S((u-575)/55))+.28*G((h-1080)/80))[:,None]
  d[:,2]+=leg*(1.58*G((h-506)/25)*G((u-85)/28)-.85*G((h-465)/22)*G((u-82)/32)+1.16*G((h-321)/96)*G((u-79)/15))
  d[:,0]+=sg*leg*(1.5*G((h-386)/65)*G((u-114)/27)-1.2*G((h-362)/52)*G((u-47)/23))
  d[:,0]-=sg*1.24*G((h-1080)/52)*G((u-108)/22)
  d[:,2]+=1.05*G((h-1331-.19*u)/9)*G((u-64)/46)*S(z/40)
  d[:,1]+=arm*(1.4*G((u-316)/56)-.93*G((u-398)/18)+1.25*G((u-461)/37))*np.tanh((h-1326)/24)
  for a,b,c,l,y in [(657,688,710,42,1327),(657,691,715,63,1329),(654,685,709,84,1327),(650,675,693,101,1323),(606,636,658,20,1305)]:
   r=G((z+l)/8.2);top=S((h-y+3)/7)
   d[:,1]+=r*(top*(1.55*G((u-a)/8)+.94*G((u-b)/5)+.57*G((u-c)/4)+.48*G((u-620)/31))+(1-top)*(.86*G((u-b)/3)+.53*G((u-c)/3)-.46*G((u-b-10)/5)))
   d[:,2]+=.53*r*np.tanh((z+l)/4)*(G((u-b)/5)+G((u-c)/4))
 elif kind=='feet':
  d+=relax(v,t)*(.38*S((115-h)/24)*S((h-3)/10))[:,None]
  d[:,1]+=S((h-6)/10)*(.86*G((z-97)/9)+.55*G((z-118)/4)-.55*G((z-111)/3))
  d[:,0]+=sg*1.1*G((h-62)/21)*G((z+38)/20)*np.tanh((u-72)/19)
 elif kind=='nail':
  d[:,1]+=.22
 return v+d
def transport(v,w,t,n):
 def normals(q):
  a,b,c=q[t].transpose(1,0,2);fn=norm(np.cross(b-a,c-a));out=np.zeros_like(q)
  for i in range(3):np.add.at(out,t[:,i],fn)
  return norm(out)
 a,b=normals(v),normals(w)
 return norm(n+(b-a)*np.sign((a*n).sum(1))[:,None])
for m,i,k in [(0,0,'body'),(0,1,'head'),(6,0,'nail')]:
 p=j['meshes'][m]['primitives'][i];v=read(p,'POSITION').astype(float)*1000;t=attr(j,buf,p['indices']).reshape(-1,3)
 w=sculpt(v,t,k);n=read(p,'NORMAL')
 read(p,'POSITION')[:]=w*.001;n[:]=transport(v,w,t,n)
 j['accessors'][p['attributes']['POSITION']].update(min=(w.min(0)*.001).tolist(),max=(w.max(0)*.001).tolist())
 print(k,np.max(np.linalg.norm(v-w,axis=1)))
 if k=='head':face=(v,t,read(p,'TEXCOORD_0').copy())
feet=json.load(open('feet.json'))
for sign,part,a,f in feet:
 q=np.array(a,float);v=q[:,:3].copy();t=np.array(f).reshape(-1,3)
 w=sculpt(v,t,'feet' if not part else 'nail')
 q[:,3:]=transport(v,w,t,q[:,3:]);q[:,:3]=w
 q[v[:,1]>=117]=np.array(a)[v[:,1]>=117]
 a[:]=q.round(6).tolist()
Path('new').mkdir(exist_ok=True)
Path('new/feet.json').write_text(json.dumps(feet,separators=(',',':')))
# Procedural cosmetic layer in the original head UV atlas
v,t,uv=face
view=j['bufferViews'][18];start=view['byteOffset'];img=Image.open(io.BytesIO(buf[start:start+view['byteLength']])).convert('RGBA')
pix=np.array(img);H,W=pix.shape[:2];uv=uv*[W,H]-.5
field=np.zeros((H,W,3),'f')
for ids in t:
 a,b,c=uv[ids];x0,y0=np.maximum(0,np.ceil(np.min(uv[ids],axis=0)).astype(int));x1,y1=np.minimum([W,H],np.max(uv[ids],axis=0).astype(int)+1)
 if x0>=x1 or y0>=y1:continue
 m=np.array([b-a,c-a]).T
 if abs(np.linalg.det(m))<1e-6:continue
 yy,xx=np.mgrid[y0:y1,x0:x1];u,l=np.linalg.inv(m)@np.array([xx.ravel()-a[0],yy.ravel()-a[1]])
 mask=(u>=0)&(l>=0)&(u+l<=1)
 field[yy.ravel()[mask],xx.ravel()[mask]]=np.c_[1-u-l,u,l][mask]@v[ids]
mask=field[:,:,2]>45
x,h,z=field[mask].T;u=abs(x);color=pix[mask][:,:3].astype(float)
def paint(alpha,rgb):
 global color
 a=np.clip(alpha,0,1)[:,None];color=color*(1-a)+np.array(rgb)*a
paint(.16*G((h-1511)/14)*G((u-63)/22),[249,117,127])
paint(.18*G((h-1506)/7)*G(u/10),[250,112,115])
paint(.51*G((h-1501)/1.35)*G((u-6.2)/2.4),[110,48,41])
lip=1476.5-.0034*u*u
paint(.57*G((u/17)**3)*G((h-lip-2.2-G((u-6)/3))/3.25),[183,63,76])
paint(.58*G((u/15)**3)*G((h-lip+3)/3.2),[238,112,125])
paint(.65*G((h-lip)/.86)*G((u/18)**3),[97,36,45])
paint(.52*G((h-1473)/.72)*G((x+3)/5),[255,226,217])
a=(u-47)/25
paint(.22*G((h-1524-8*a*a)/2.45)*G(a**3),[193,92,93])
dx=u-47;dy=h-1541;r=np.hypot(dx,dy);theta=np.arctan2(dy,dx)
eye=S((17-r)/3)*S((z-78)/6)
paint(eye*.8*S((7.5-r)/2.6),[42,21,36])
paint(eye*G((r-12)/3)*S(-dy/9)*(.38+.17*np.sin(theta*33)+.11*np.sin(theta*77)),[255,181,70])
for xx,yy,sz in [(-5,5,2.9),(5,-7,1.34),(-1,7,.95)]:
 paint(eye*S((sz-np.hypot(x-47*np.sign(x)-xx,dy-yy)+.75)/1.25),[255,250,242])
pix[mask,:3]=np.clip(color,0,255).astype('u1')
out=io.BytesIO();Image.fromarray(pix).save(out,format='PNG');blob=out.getvalue()
raw=bytes(buf);pad=lambda b:b+b'\0'*(-len(b)%4)
raw=pad(raw);view.update(byteOffset=len(raw),byteLength=len(blob));raw+=pad(blob);j['buffers'][0]['byteLength']=len(raw)
doc=json.dumps(j,separators=(',',':')).encode();doc+=b' '*(-len(doc)%4)
Path('new/one.glb').write_bytes(struct.pack('<4s4I',b'glTF',2,len(doc)+len(raw)+28,len(doc),0x4e4f534a)+doc+struct.pack('<II',len(raw),0x004e4942)+raw)
