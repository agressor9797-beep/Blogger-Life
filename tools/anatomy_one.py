"""Rest-space edits in metres. Run against a distinct copy of the #41 project."""
import json,sys
from pathlib import Path
import numpy as np
from refit_upper40 import GLB,stream,store,unit
from sculpt_atelier38 import gate
def bell(v):return np.exp(-v*v)
def field(p):
 x,y,z=p.T;a=abs(x);side=np.sign(x);v=np.zeros_like(p)
 front=gate(.022,.086,z)*(1-gate(.123,.153,a))
 dome=bell((a-.063)/.048)*bell((y-1.225)/.047)*front
 v[:,2]-=.0038*dome;v[:,1]-=.0028*dome
 # Soften the sharp sleeve-cap silhouette and give the clavicular plane a slope.
 shoulder=bell((a-.157)/.045)*bell((y-1.352)/.034)*bell((z+.047)/.072)
 v[:,1]-=.0027*shoulder
 # Posterior iliac transition and lumbar hollow.
 back=1-gate(-.078,-.027,z)
 v[:,2]+=back*(.002*bell((y-1.041)/.056)*gate(.965,1.015,y))*bell((a-.065)/.08)
 # Patellar dome and medial calf: leave the ankle seam and sole locked.
 knee=bell((y-.485)/.048)*bell((a-.093)/.045)*gate(-.015,.031,z)
 v[:,2]+=.0028*knee
 v[:,0]-=.0018*side*bell((y-.32)/.055)*bell((a-.061)/.026)
 # Keep the palm broad at the metacarpals; round the dorsal knuckles.
 for cx,cy,cz in [(0.657,1.327,-.042),(.657,1.329,-.063),(.654,1.327,-.084),(.650,1.323,-.101)]:
  dorsal=gate(cy,cy+.009,y)
  v[:,1]+=.0017*bell((a-cx)/.014)*bell((z-cz)/.008)*dorsal
 # Thicken the thenar pad locally, leaving the first web free.
 pad=bell((a-.616)/.024)*bell((z+.035)/.015)*bell((y-1.308)/.012)
 v[:,1]-=.0018*pad
 return v
def footfield(p):
 x,y,z=p.T;a=abs(x);s=np.sign(x);v=np.zeros_like(p)
 lock=gate(.002,.021,y)*(1-gate(.08,.116,y))
 # Heel taper above the calcaneal pad and two staggered malleolar landmarks.
 v[:,2]+=.0023*lock*bell((z+.053)/.024)*bell((y-.047)/.020)
 v[:,0]+=s*lock*(.0028*bell((a-.102)/.012)*bell((y-.071)/.017)-.0022*bell((a-.050)/.011)*bell((y-.082)/.017))*bell((z+.004)/.028)
 # Gently lower the dorsal toe bulb, moving the plate with the skin.
 v[:,1]-=.0016*gate(.005,.016,y)*gate(.088,.13,z)*bell((y-.022)/.015)
 return v
def transform(p,n,warp,t=None):
 p=p.astype(float);d=warp(p);J=np.tile(np.eye(3),(len(p),1,1))
 for axis in range(3):
  h=np.eye(3)[axis]*.00003
  J[:,:,axis]+=(warp(p+h)-warp(p-h))/.00006
 assert np.linalg.det(J).min()>.76
 nn=unit(np.linalg.solve(J.transpose(0,2,1),n[:,:,None])[:,:,0])
 if t is not None:t[:,:3]=unit(np.einsum('ijk,ik->ij',J,t[:,:3]))
 return p+d,nn
def adjust_fingers(g,a):
 # Limit adjacent-joint transitions to the same digit. Preserve webbing.
 p=g.acc(a['POSITION']);weights=g.acc(a['WEIGHTS_0']);bones=g.acc(a['JOINTS_0'])
 names=[g.doc['nodes'][i]['name'] for i in g.doc['skins'][0]['joints']]
 changed=0
 for side in ['L','R']:
  for finger in ['Index','Middle','Ring','Little','Thumb']:
   ids=[names.index(finger+str(i)+'.'+side) for i in [1,2,3]]
   for k in (0,1):
    pair=ids[k:k+2]
    mask=np.isin(bones,pair)
    total=(weights*mask).sum(1)
    for i in np.flatnonzero((total>.985)&(mask.sum(1)==2)):
     slots=np.flatnonzero(mask[i])
     ratio=weights[i,slots]/total[i]
     if min(ratio)<.015:continue
     # Ease near rigid phalanges without modifying the hinge center.
     weights[i,slots]=total[i]*(.73*ratio+.27*ratio*ratio*(3-2*ratio))
     changed+=1
 print('Joint rows refined',changed)

def fabric(p):
 d=field(p);x,y,z=p.T
 # Ease the inner cap away from the upper arm along its local cross section.
 r=np.column_stack([0*x,y-1.328,z+.057])
 d+=unit(r)*(.0026*gate(.156,.204,abs(x))*gate(1.16,1.25,y))[:,None]
 d[:,2]+=.0017*gate(.027,.088,z)*bell((y-1.224)/.077)*bell(x/.14)
 return d
def shirt_warp(p):
 d=fabric(p)
 d[:,1]+=.007*gate(.122,.186,abs(p[:,0]))*gate(-.023,.040,1.328-p[:,1])
 return d

def main(src,out):
 assert src.resolve()!=out.resolve()
 for name in ['one','kit']:
  path=Path('data',name+'.glb');g=GLB(src/path)
  for node in g.doc['nodes']:
   if node.get('name') in ['mouth','hair','sneakers','Court','Stride','Ivory'] or 'mesh' not in node:continue
   for idx,pr in enumerate(g.doc['meshes'][node['mesh']]['primitives']):
    if node['name']=='body' and idx!=0:continue
    a=pr['attributes'];p=g.acc(a['POSITION']);n=g.acc(a['NORMAL'])
    if node['name']=='body':adjust_fingers(g,a)
    warp={'shirt':shirt_warp,'Cloud':fabric}.get(node['name'],field)
    q,nn=transform(p,n,warp,g.acc(a['TANGENT']) if 'TANGENT' in a else None)
    affected=np.linalg.norm(q-p,axis=1)>1e-8
    p[affected]=q[affected];n[affected]=nn[affected]
    g.doc['accessors'][a['POSITION']].update(min=p.min(0).tolist(),max=p.max(0).tolist())
  g.save(out/path)
 for directory,dim in [('batch1',20),('linen',18)]:
  for path in (src/'data'/directory).glob('*.json'):
   if path.stem in ['bones','catalog','sunvisor']:continue
   v,f=stream(path,dim);v[:,:3],v[:,3:6]=transform(v[:,:3],v[:,3:6],field,v[:,16:20] if dim==20 else None)
   store(out/path.relative_to(src),v,f)
 path=Path('data/feet.json');sections=json.loads((src/path).read_text())
 for section in sections:
  v=np.asarray(section[2],float);active=v[:,1]<119
  q,nn=transform(v[:,:3]/1000,v[:,3:6],footfield);v[active,:3]=q[active]*1000;v[active,3:6]=nn[active];section[2]=v.round(6).tolist()
 (out/path).write_text(json.dumps(sections,separators=(',',':')))
if __name__=='__main__':main(*map(Path,sys.argv[1:]))
