"""Rebake from feature/forms58 (d0008bb). Run with NumPy:
python3 tools/anatomy59.py /path/to/58/project/data project/data
Uses the project's conforming edge split and buffer repacker from sculpt_thorax40.
Coordinates in metres. Pose, joints, original skin weights and facial targets retained.
"""
import base64, json, struct, sys, hashlib
from pathlib import Path
import numpy as np
from sculpt_atelier38 import GLB, norm, gauss as G, gate as S

src,out=map(Path,sys.argv[1:])
assert src.resolve()!=out.resolve()
assert hashlib.sha256((src/'one.glb').read_bytes()).hexdigest()=='bfb86eb1adc97fd298af68390fd38bfe06885d7b57e559f79c571ff1317f129b'

def form(p, skin=False):
    x,y,z=p.T
    u=np.abs(x)
    side=np.tanh(x/.031)
    torso=(1-S(.145,.213,u))*(1-S(1.335,1.411,y))*S(.7,.82,y)
    front=S(.008,.085,z)
    rear=S(.0,.097,-z)
    # Rib cage, lower abdomen and lumbar arc. Keep flare into the pelvis gradual.
    waist=G((y-1.097)/.085)
    flank=S(.048,.145,u)*(1-S(.184,.227,u))
    dx=side*flank*(.009*waist-.007*G((y-.89)/.125))
    dz=torso*(front*(.003*G((y-.993)/.054)-.009*waist)
              +S(.005,.047,-z)*(.009*G((y-.958)/.063)-.009*waist))
    # Move the posterior apex down and spread the transition over the upper thigh.
    haunch=rear*G((u-.081)/.116)
    dz+=haunch*(.006*G((y-.914)/.063)-.014*G((y-.788)/.082))
    dy=-.006*haunch*G((y-.866)/.082)
    # Separate lower and upper poles; leave the sternum, neck and axilla anchored.
    bust=front*torso
    dome=G((u-.063)/.058)*G((y-1.209)/.053)
    dz+=bust*(.022*dome+.006*G((u-.064)/.069)*G((y-1.252)/.055)
              -.006*G(x/.029)*G((y-1.21)/.063)-.003*G((y-1.148)/.024))
    dy-=.004*bust*dome
    dx+=.003*side*bust*dome
    # Deltoid cap, tapered forearm and wrist. T pose axis is X.
    outer=S(.131,.20,u)*S(1.19,1.285,y)
    radius=outer*(.12*G((u-.202)/.043)-.073*G((u-.339)/.038)
                  +.035*G((u-.411)/.042)-.071*G((u-.522)/.047))
    dy+=(y-1.329)*radius-.005*outer*G((u-.242)/.059)
    dz+=(z+.06)*radius
    # Smooth femur into patella, define two calf heads and slim the ankle.
    leg=S(.152,.246,y)*(1-S(.735,.855,y))
    center=.074+.03*S(.52,.825,y)
    dx+=leg*(x-side*center)*(-.095*G((y-.72)/.115)+.045*G((y-.535)/.034)
                              -.06*G((y-.237)/.07))
    dz+=leg*(-.008*G((y-.55)/.10)+.005*G((y-.405)/.083))
    if skin:
        # Fine relief only on skin. Reduce rather than enlarge at tight contact zones.
        collar=1.327+.021*S(.011,.118,u)
        clav=S(.007,.03,u)*(1-S(.119,.161,u))*S(-.005,.047,z)
        dz+=clav*(.0028*G((y-collar)/.011)-.0025*G((y-collar-.019)/.017))
        dz+=.0023*rear*G(x/.016)*G((y-1.187)/.157)
        kneecap=G((u-.074)/.032)*S(-.018,.024,z)
        dz+=kneecap*(.0038*G((y-.511)/.025)-.0018*G((y-.477)/.012))
        dz+=S(.01,.069,-z)*(.003*G((y-.517)/.017)-.0033*G((u-.056)/.025)*G((y-.378)/.053))
        dz-=.0028*G((u-.35)/.02)*S(.062,.095,-z)
        # Dorsal hand: small metacarpal ridges taper into the knuckles.
        hand=S(.598,.637,u)*(1-S(.665,.691,u))*S(1.322,1.343,y)
        for finger in [.026,.045,.066,.085]:
            dy+=.0014*hand*G((z+finger)/.006)*G((u-.653)/.026)
    fade=S(.15,.23,y)*(1-S(1.398,1.43,y))*(1-S(.68,.70,u))
    return p+np.stack((dx,dy,dz),1)*fade[:,None]

def warp(p,n,t=None,skin=False):
    p=p.astype(float)
    q=form(p,skin)
    h=.00008
    jac=np.stack([(form(p+d,skin)-form(p-d,skin))/(2*h) for d in np.eye(3)*h],axis=2)
    det=np.linalg.det(jac)
    assert det.min()>.44, det.min()
    nn=norm(np.linalg.solve(jac.transpose(0,2,1),n[:,:,None])[:,:,0])
    if t is not None:
        tt=np.einsum('ijk,ik->ij',jac,t[:,:3])
        t[:,:3]=norm(tt-nn*(tt*nn).sum(1)[:,None])
    return q,nn

g=GLB(src/'one.glb')
nd=next(n for n in g.doc['nodes'] if n.get('name')=='body')
pr=g.doc['meshes'][nd['mesh']]['primitives'][0];attr=pr['attributes']
cols={k:g.acc(v).copy() for k,v in attr.items()}
pos=cols['POSITION'].astype(float);norm0=cols['NORMAL'].astype(float);face=g.acc(pr['indices']).reshape(-1,3).astype(int);n0=len(pos)
edges=np.sort(np.vstack([face[:,[0,1]],face[:,[1,2]],face[:,[2,0]]]),axis=1)
edges,idx=np.unique(edges,axis=0,return_inverse=True)
mp=(pos[edges[:,0]]+pos[edges[:,1]])*.5
len_edge=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)
u,y,z=np.abs(mp[:,0]),mp[:,1],mp[:,2]
# Add density at the clavicles, patellae, elbows, pelvis and knuckles.
sel=((y>1.283)&(y<1.38)&(u<.164)&(z>.01)&(len_edge>.011))
sel|=(y>.46)&(y<.56)&(len_edge>.014)
sel|=(u>.318)&(u<.388)&(len_edge>.014)
sel|=(u>.619)&(u<.679)&(y>1.321)&(len_edge>.009)
sel|=(y>.749)&(y<1.118)&(len_edge>.020)
em=edges[sel];a,b=em.T
ind=np.full(len(edges),-1,dtype=int);ind[sel]=n0+np.arange(sel.sum());mid=ind[idx].reshape(3,-1).T
# Conforming 0/1/2/3-edge subdivision. Retain all original oriented indices.
tris=[]
for (a0,b0,c0),(ab,bc,ca) in zip(face,mid):
 if min(ab,bc,ca)>=0:tris.extend(((a0,ab,ca),(ab,b0,bc),(ca,bc,c0),(ab,bc,ca)));continue
 if max(ab,bc,ca)<0:tris.append((a0,b0,c0));continue
 for m,n,j,u,v,w in [(ab,bc,ca,a0,b0,c0),(bc,ca,ab,b0,c0,a0),(ca,ab,bc,c0,a0,b0)]:
  if m==-1 or j!=-1:continue
  if n==-1:tris.extend(((u,m,w),(m,v,w)))
  else:tris.extend(((u,m,w),(m,n,w),(m,v,n)))
  break
tri=np.array(tris,dtype=int)
for k in ('POSITION','NORMAL','TEXCOORD_0','TEXCOORD_1'):
 v=cols[k];e=(v[a]+v[b])*.5
 if k=='NORMAL':e=norm(e)
 cols[k]=np.vstack([v,e]).astype(v.dtype)
# Midpoints keep same skin from both endpoints; cap & renormalize top four named influences.
j=cols['JOINTS_0'];w=cols['WEIGHTS_0'];mw=np.zeros((len(a),int(np.max(j))+1))
for side in (a,b):
 for k in range(4):np.add.at(mw,(np.arange(len(a)),j[side,k]),w[side,k]*.5)
nj=np.argsort(-mw,axis=1,kind='stable')[:,:4];nw=np.take_along_axis(mw,nj,axis=1);nw/=nw.sum(1,keepdims=True)
cols['JOINTS_0']=np.vstack([j,nj.astype(j.dtype)])
cols['WEIGHTS_0']=np.vstack([w,nw.astype(w.dtype)])
ref=cols['POSITION'].astype(float)
neutral,nn=warp(ref,cols['NORMAL'],skin=True)
cols['POSITION']=neutral.astype('<f4')
# The old sewn neckline folded back over the sternum. Transport the
# gradient of the uninterrupted skin across that small internal return.
x,y,z=ref.T
patch=G(x/.025)*G((y-1.269)/.028)*S(.045,.07,z)
bridge=norm(np.stack((-.18*np.tanh(x/.022),.32+2*(y-1.25),np.ones_like(x)),1))
mix=S(.07,.53,patch)[:,None]
cols['NORMAL']=norm(nn*(1-mix)+bridge*mix).astype('<f4')
def cross(v):
    pts=v[tri]
    return np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0])
base=cross(ref)
changed=cross(cols['POSITION'].astype(float))
valid=np.linalg.norm(base,axis=1)>1.e-10
assert ((base*changed).sum(1)[valid]>0).all()
assert len(ref)<65536 and np.max(np.abs(cols['WEIGHTS_0'].sum(1)-1))<.001
print('body vertices',n0,len(ref),'triangles',len(face),len(tri))
# Repack dedicated buffer views, keeping even the face morph accessors and skin inverse-bind data byte identical.
updates={}
def upd(i,v):
 ac=g.doc['accessors'][i];vi=ac['bufferView'];view=g.doc['bufferViews'][vi]
 assert len([b for b in g.doc['accessors'] if b.get('bufferView')==vi])==1
 assert not ac.get('byteOffset') and 'byteStride' not in view
 ac['count']=len(v)
 if 'min'in ac:ac['min']=v.min(0).tolist();ac['max']=v.max(0).tolist()
 updates[vi]=np.ascontiguousarray(v).tobytes()
for k,i in attr.items():upd(i,cols[k])
upd(pr['indices'],tri.reshape(-1,1).astype(g.acc(pr['indices']).dtype))
for tg in pr['targets']:
 for k,i in tg.items():
  v=g.acc(i).copy();assert np.max(np.abs(v))<1e-9
  upd(i,np.vstack([v,(v[a]+v[b])*.5]))
nraw=bytearray()
for vi,view in enumerate(g.doc['bufferViews']):
 start=view.get('byteOffset',0);sz=view['byteLength']
 data=updates.get(vi,g.bin[start:start+sz])
 nraw.extend(b'\0'*(-len(nraw)%4));view['byteOffset']=len(nraw);view['byteLength']=len(data);nraw.extend(data)
nraw.extend(b'\0'*(-len(nraw)%4));g.bin=nraw;g.doc['buffers'][0]['byteLength']=len(nraw)

# Transform the existing tailored panels using the same continuous map.
for path in ['one.glb','kit.glb','atelier57/01_Noir.glb','atelier57/02_Ash.glb','atelier57/03_Vesper.glb']:
    if path!='one.glb':g=GLB(src/path)
    done=set()
    for node in g.doc['nodes']:
        if 'mesh' not in node or node['name'] in ['body','mouth','hair','sneakers','Stride','Court','Fingernails']:continue
        for primitive in g.doc['meshes'][node['mesh']]['primitives']:
            attrs=primitive['attributes']
            if attrs['POSITION'] in done:continue
            done.add(attrs['POSITION'])
            p=g.acc(attrs['POSITION'])
            n=g.acc(attrs['NORMAL'])
            t=g.acc(attrs['TANGENT']) if 'TANGENT' in attrs else None
            before=p.astype(float)
            p[:],n[:]=warp(before,n,t)
            if node['name']=='01_Noir':
                # Underarm allowance on both the seam piping and the sleeve.
                u=np.abs(before[:,0])
                gap=S(.154,.19,u)*(1-S(.212,.265,u))*(1-S(1.316,1.365,before[:,1]))
                p[:,1]-=.006*gap
                p[:,2]+=.005*gap*np.tanh((before[:,2]+.057)/.023)
            g.doc['accessors'][attrs['POSITION']].update(min=p.min(0).tolist(),max=p.max(0).tolist())
            for target in primitive.get('targets',[]):
                # Ash's legacy seat target is sparse. Retain the same support indices.
                acc=g.doc['accessors'][target['POSITION']]
                sp=acc['sparse']
                def read_part(part,dtype,n):
                    view=g.doc['bufferViews'][part['bufferView']]
                    return np.frombuffer(g.bin,dtype,sp['count']*n,view.get('byteOffset',0)+part.get('byteOffset',0))
                ids=read_part(sp['indices'],{5121:'u1',5123:'<u2'}[sp['indices']['componentType']],1)
                delta=read_part(sp['values'],'<f4',3).reshape(-1,3)
                delta[:]=form(before[ids]+delta)-form(before[ids])
                acc.update(min=np.minimum(0,delta.min(0)).tolist(),max=np.maximum(0,delta.max(0)).tolist())
    (out/path).parent.mkdir(parents=True,exist_ok=True)
    g.save(out/path)

for name in ['linen/Iris','linen/IrisTucked','linen/Luna','linen/Satin','linen/SatinTucked','batch1/sportbra','batch1/tennisdress']:
    path=name+'.json'
    doc=json.loads((src/path).read_text())
    raw=bytearray(base64.b64decode(doc['stream']))
    count=struct.unpack_from('<I',raw)[0]
    width=18 if name.startswith('linen') else 20
    arr=np.frombuffer(raw,'<f4',count*width,8).reshape(count,width)
    arr[:,:3],arr[:,3:6]=warp(arr[:,:3],arr[:,3:6],arr[:,16:20] if width==20 else None)
    doc['stream']=base64.b64encode(raw).decode('ascii')
    (out/path).parent.mkdir(parents=True,exist_ok=True)
    (out/path).write_text(json.dumps(doc,separators=(',',':')))
