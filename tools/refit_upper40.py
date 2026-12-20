"""Refit the existing independent uppers onto One v40. Do not copy the body as clothing.
Input archive paths: python refit_upper40.py BASE39/project SCULPT40/project OUTPUT/project
(the output project starts as a copy of #39). Needs NumPy/SciPy, original glb and
the chest field authored in thorax_field40.py. Produces glTF, Court, sewn streams,
report JSON, and optional npz with the textile easing/clearance maps.
"""
import base64, json, struct, sys
from pathlib import Path
import numpy as np
from scipy import ndimage as nd
from sculpt_atelier38 import GLB
from thorax_field40 import rest_sculpt,endpoint_delta,gate
def unit(t):return t/np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-14)
# angular x height chart around thorax, centered posterior to sternum
CENTER=-.015
AS=-1.60;YS=1.080; DA=.011;DY=.00145;SH=(218,293)
def chart(p):
 x,y,z=p.T
 return np.stack([(y-YS)/DY,(np.arctan2(x,z-CENTER)-AS)/DA],axis=1)
def radius(p):return np.hypot(p[:,0],p[:,2]-CENTER)
def select(p):
 x,y,z=p.T;theta=np.abs(np.arctan2(x,z-CENTER))
 return (1-gate(1.48,1.58,theta))*gate(1.10,1.137,y)*(1-gate(1.335,1.375,y))*gate(-.002,.021,z)
def projected_body(v,f):
 cen=v[f].mean(axis=1)
 f=f[(abs(cen[:,0])<.171)&(cen[:,1]>YS-.015)&(cen[:,1]<YS+SH[0]*DY+.015)&(cen[:,2]>-.007)]
 uv=chart(v);rad=radius(v);m=np.full(SH,-np.inf)
 for face in f:
  pt=uv[face];lim0=np.maximum(np.floor(pt.min(0)).astype(int),0); lim1=np.minimum(np.ceil(pt.max(0)).astype(int)+1,SH)
  if (lim1<=lim0).any():continue
  ay,ax=pt[1]-pt[0];by,bx=pt[2]-pt[0];det=ay*bx-ax*by
  if abs(det)<.00001:continue
  sy,sx=np.ogrid[lim0[0]:lim1[0],lim0[1]:lim1[1]]
  a=((sy-pt[0,0])*bx-(sx-pt[0,1])*by)/det;b=(ay*(sx-pt[0,1])-ax*(sy-pt[0,0]))/det
  r=rad[face[0]]+(rad[face[1]]-rad[face[0]])*a+(rad[face[2]]-rad[face[0]])*b
  use=(a>=-1e-6)&(b>=-1e-6)&(a+b<=1.000001)
  sl=m[lim0[0]:lim1[0],lim0[1]:lim1[1]];np.maximum(sl,np.where(use,r,-np.inf),out=sl)
 missing=~np.isfinite(m);ind=nd.distance_transform_edt(missing,return_indices=True,return_distances=False)
 return m[tuple(ind)]
def sample(field,p):
 return nd.map_coordinates(field,chart(p).T,order=1,mode='nearest',prefilter=False)
def radial(p):
 x,y,z=p.T;return unit(np.column_stack([x,np.zeros(len(z)),z-CENTER]))
def stream(path,dim):
 d=json.loads(path.read_text());buf=base64.b64decode(d['stream'])
 n,ni=struct.unpack_from('<II',buf);v=np.frombuffer(buf,'<f4',n*dim,8).reshape((n,dim)).copy();f=np.frombuffer(buf,'<u4',ni,8+4*dim*n).reshape(-1,3)
 return [v,f]
def store(path,v,f):
 raw=struct.pack('<II',len(v),f.size)+v.astype('<f4').tobytes()+f.astype('<u4').tobytes()
 path.write_text(json.dumps({'stream':base64.b64encode(raw).decode()},separators=(',',':')))
def surfaces(g,n):
 node=next(o for o in g.doc['nodes'] if o.get('name')==n and 'mesh' in o)
 return g.doc['meshes'][node['mesh']]['primitives']
# The ease is authored for each cut, not a one-scale-fits-all warp.
cuts={'shirt':(.87,.005),'Cloud':(.58,.011),'Noir':(.93,.005),'Rider':(.45,.014),'Haze':(.46,.018),
 'sportbra':(.98,.0040),'tennisdress':(.90,.0075),'Luna':(1.,.0028),'Satin':(.985,.0031),'SatinTucked':(.985,.0031)}
def main(base,sculpt,out,report):
 assert out.resolve() not in [base.resolve(),sculpt.resolve()]
 gs=GLB(base/'data/one.glb');new=GLB(sculpt/'data/one.glb');src={}
 one=surfaces(gs,'body')[0];b=gs.acc(one['attributes']['POSITION']).astype(float);bf=gs.acc(one['indices']).reshape(-1,3)
 one=surfaces(new,'body')[0];bb=new.acc(one['attributes']['POSITION']).astype(float);bf2=new.acc(one['indices']).reshape(-1,3)
 assert len(bb)>=len(b) and np.max(abs(bb[:len(b)]-rest_sculpt(b)))<.003
 oldchart=nd.gaussian_filter(projected_body(b,bf),(.8,.8))
 bodymaps=[projected_body(v,bf2) for v in [bb,bb+endpoint_delta(bb,True),bb+endpoint_delta(bb,False)]]
 kit=GLB(base/'data/kit.glb'); logs={}
 for id,(ease,gap) in cuts.items():
  g=new if id=='shirt' else kit if id in ['Cloud','Noir','Haze','Rider'] else None
  parts=[]
  if g:
   for pr in surfaces(g,id):
    a=pr['attributes'];p=g.acc(a['POSITION']);n=g.acc(a['NORMAL']);t=g.acc(a['TANGENT']) if 'TANGENT' in a else None;f=g.acc(pr['indices']).reshape(-1,3);parts.append((p,n,t,f,pr))
  else:
   court=id in ['sportbra','tennisdress'];dim=20 if court else 18;path=Path('data',('batch1' if court else 'linen'),id+'.json')
   v,f=stream(base/path,dim);parts.append((v[:,:3],v[:,3:6],v[:,16:20] if court else None,f,None))
  def cage(p):
   r0=sample(oldchart,p);skin=p+radial(p)*(r0-radius(p))[:,None]
   # Extrapolate the authored skin displacement by contact with the actual #39 cage.
   # The two plies and the piping share this continuous field; rigid trim follows a loose jacket.
   off=rest_sculpt(skin)-skin
   dist=radius(p)-r0;fall=1.-.23*gate(.018,.064,dist)
   return p+off*(ease*fall*select(p))[:,None]
  pts=[]
  for p,n,ta,f,pr in parts:
   c=p[f].mean(axis=1);use=select(c)>.001;ff=f[use];uni=np.unique(ff);pp=p[uni]
   # Include triangle interiors and edge midpoints (not just control vertices).
   pts.extend([pp,c[use],(p[ff[:,0]]+p[ff[:,1]])*.5,(p[ff[:,1]]+p[ff[:,2]])*.5,(p[ff[:,0]]+p[ff[:,2]])*.5])
  pts=np.vstack(pts).astype(float);active=select(pts)>.01;pts=pts[active];q=cage(pts)
  worst=np.zeros(len(q));margins=[]
  for j,pp in enumerate([q,q+endpoint_delta(q,True),q+endpoint_delta(q,False)]):
   gap0=radius(pp)-sample(bodymaps[j],pp);worst=np.maximum(worst,gap-gap0)
   margins.append(np.percentile(gap0,[0,1,50])*1000.)
  # Uniform correction for all faces and rims belonging to a pattern: never collapse
  # cloth thickness by projecting each ply independently to the skin. 4 mm bleed smooths seams.
  ui=np.rint(chart(pts)).astype(int).T
  ui=np.clip(ui,0,np.array(SH)[:,None]-1);raw=np.zeros(SH);np.maximum.at(raw,tuple(ui),np.minimum(worst,.027))
  s1=nd.maximum_filter(raw,size=(7,7));s2=nd.gaussian_filter(s1,(2.3,2.4));field=nd.gaussian_filter(np.maximum(raw,s2),(1.2,1.1))
  # Baseline inter-layer clearance to a sculpted Satin under additional fitted shirts.
  def warp(p):
   q=cage(p);x,y,z=p.T
   # Sleeve roots and double-sided collar facings are intentionally not turned
   # into the front bodice. Tangent rays near the shoulder silhouette cannot
   # measure fit. Limit local clearance grading there; keep established cuts.
   gate_cup=(1-gate(1.295,1.336,y))*(1-gate(.122,.153,abs(x)))*gate(.010,.036,z)
   dr=sample(field,p)*select(p)*gate_cup
   if id in ['Haze','Rider','Cloud']:dr=.0055*np.tanh(dr/.0055)
   return q+radial(q)*dr[:,None]
  cnt=0;ed=[];active_edges=[];hard=0;maximum=0.
  for p,n,t,f,pr in parts:
   ori=p.astype('d').copy();q=warp(ori);off=np.linalg.norm(q-ori,axis=1)
   activated=off>3e-7
   cnt+=int(activated.sum());maximum=max(maximum,off.max())
   J=np.stack([(warp(ori+np.eye(3)[i]*.00018)-warp(ori-np.eye(3)[i]*.00018))/.00036 for i in range(3)],axis=2)
   det=np.linalg.det(J);assert det.min()>.15,(id,det.min())
   nn=unit(np.linalg.solve(J.transpose(0,2,1),n.astype(float)[:,:,None])[:,:,0]);n[activated]=nn[activated]
   if t is not None:
    trans=np.einsum('ijk,ik->ij',J,t[:,:3]);d=unit(trans-nn*(trans*nn).sum(1)[:,None]);t[activated,:3]=d[activated]
   p[activated]=q[activated]
   ee=np.unique(np.sort(f[:,[[0,1],[1,2],[0,2]]].reshape(-1,2),1),axis=0);l=np.linalg.norm(ori[ee[:,0]]-ori[ee[:,1]],axis=1)
   take=(l>.0005)&(activated[ee].any(axis=1))
   stretch=np.linalg.norm(q[ee[take,0]]-q[ee[take,1]],axis=1)/l[take];ed.extend(stretch.tolist())
   if pr:g.doc['accessors'][pr['attributes']['POSITION']].update(min=p.min(0).tolist(),max=p.max(0).tolist())
  if not g:store(out/path,v,f)
  logs[id]={'vertices_changed':cnt,'max_rest_shift_mm':round(maximum*1000.,3),'regional_edge_ratio_p01_p50_p99':np.percentile(ed,[1,50,99]).round(4).tolist(),'before_clearance_correction_p0_p1_p50_mm':np.array(margins).round(2).tolist()}
  print(id,logs[id],flush=True)
 new.save(out/'data/one.glb');kit.save(out/'data/kit.glb')
 Path(report).write_text(json.dumps(logs,indent=2,ensure_ascii=False))
if __name__=='__main__':main(*[Path(a) for a in sys.argv[1:5]])
