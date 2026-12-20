"""Atelier 41 pattern fitting on three #40 authored garments. Input baseline is untouched.
Run: python tools/fit41.py path/to/fit40/project path/to/project output-stats.json
Lengths in metres, Blender/glTF T-pose; local fabric panels & stitch rolls follow one
continuous cut: no body substitution, vertex shuffle, UV repaint or hidden-skin trick.
"""
import numpy as np
from pathlib import Path
import sys,json
from refit_upper40 import surfaces,stream,store,unit,GLB,projected_body,sample,radius,radial,chart,AS,YS,DA,DY
from scipy import ndimage as ndi
SURF={}
def profiles(p,f,body,bf,k):
 # Fit a twice-differentiable envelope to the real, double-layered dress, not the
 # skin mesh. Clip only by an independently sampled minimum textile allowance;
 # median-filter seam spikes first. All dimensions below are physical mm/radians.
 mid=ndi.median_filter(projected_body(p,f),size=(3,3))
 skin=projected_body(body,bf)
 if k=='tennisdress': sigma=(.017/DY,.15/DA); allowance=.0100;takeup=.003
 else:sigma=(.013/DY,.13/DA); allowance=.0083;takeup=.0016
 soft=ndi.gaussian_filter(mid,sigma,mode='nearest')-takeup
 cage=ndi.gaussian_filter(skin,(.010/DY,.13/DA),mode='nearest')+allowance
 outer=ndi.gaussian_filter(np.maximum(soft,cage),(2.7,2.1));SURF[k]=(mid,outer)
def coverage(p,k):
 x,y,z=p.T
 return ramp(.018,.056,z)*ramp(1.116,1.151,y)*(1-ramp(1.268,1.321,y))*(1-ramp(.117,.14,abs(x)))
def shape_shell(p,k):
 mid,outer=SURF[k]
 disp=sample(outer-mid,p)
 # smooth amplitude cap; preserves bar-tacks/small folds and both sides of cloth.
 return .018*np.tanh(disp/.018)*coverage(p,k)
def normal_field(q,k):
 mid,outer=SURF[k];gy,ga=np.gradient(outer,DY,DA)
 a=np.arctan2(q[:,0],q[:,2]+.015);cos=np.cos(a);sin=np.sin(a)
 # Radial profile R(y,theta): outward geometric normal crosses analytic tangents.
 invr=1./np.maximum(.05,sample(outer,q));ddy=sample(gy,q);dda=sample(ga,q)*invr
 return unit(np.column_stack([sin-dda*cos,-ddy,cos+dda*sin]))

def g(x,at,width):return np.exp(-((x-at)/width)**2)
def ramp(a,b,x):
 s=np.clip((x-a)/(b-a),0,1);return s*s*(3-2*s)
def warp(p,k):
 x,y,z=p.T;ax=abs(x);u=np.tanh(x/.03);p1=p.copy()
 # Direction follows cross-section of bodice (positive z points to front).
 dx=x/np.maximum(np.hypot(x,z+.010),.045)
 dz=(z+.010)/np.maximum(np.hypot(x,z+.010),.045)
 if k=='shirt':
  # Forward shoulder seam: move both sides of facing together, keep collar and arm
  # hole width. The banding survived because the problem is local, not cup volume.
  sh=g(ax,.139,.034)*g(y,1.343,.035)*g(z,.018,.036)
  p1[:,0]+=.0047*u*sh;p1[:,1]+=.0048*sh;p1[:,2]+=.008*sh
  # Ease the under-sleeve toward the arm instead of leaving inner cap to overlap ribs.
  cap=ramp(.15,.193,ax)*(1-ramp(.260,.296,ax))*g(y,1.273,.064)*g(z,-.012,.045)
  p1[:,0]-=.008*u*cap;p1[:,1]+=.014*cap
  # Shirt body: keep a jersey's relaxed blousing at the bottom binding. Remove only
  # the triangular air gap under the outer quarter of the cups; leave collar intact.
  waist=g(y,1.152,.037)*(.30+.70*g(ax,.094,.043))*ramp(.02,.085,z)
  p1[:,0]-=.0042*dx*waist;p1[:,2]-=.0054*dz*waist
  return p1
 front=ramp(-.005,.046,z); side=ramp(.070,.108,ax)
 if k=='tennisdress':
  # The A-line pleats are untouched below the fitted seam. Cut the side into the
  # waist and take up the surplus length under the bust along two curved darts.
  waist=g(y,1.066,.066);under=g(y,1.157-.025*side,.044)
  quarter=g(ax,.077,.046)*front
  rad=-.0054*waist*(.79+.21*side)-.0047*under*(.55+.45*quarter)
  rad-=.0038*g(y,1.215,.065)*quarter
  # The right off-grain bust dart was 1–2 mm shy of the skinned surface after
  # the first sample. Add graded seam allowance on both plies, below the apex,
  # without reinstating the angular original cup. No change below the belt.
  rad+=.0067*g(ax,.076,.036)*g(y,1.183,.029)*front
  # Arm opening: lower its lateral vertex rows, rather than inflating the skeleton.
  # Soft C1 influence joins to front shoulder straps and the existing back cut.
  axilla=g(ax,.136,.021)*g(y,1.232,.044)*g(z,.00,.067)
  p1[:,0]-=.004*u*axilla;p1[:,1]-=.021*axilla
  # Two understated diagonal drape ridges, one longer than the other, rising
  # toward the side seams; amplitudes decay before the front-center fold.
  line=1.052+.25*(ax-.065)
  rad+=(.0026*g(y,line,.008)-.0008*g(y,line+.009,.010)+.0018*g(y,line+.027,.009))*g(ax,.101,.027)*front
 else:
  # Snug lower elastic arcs over the ribs without a doubled-up cylindrical hem.
  # The y-offset shapes the same binding and seams; cup and racerback are retained.
  belt=g(y,1.158-.011*side,.028)
  quarter=g(ax,.065,.043)*front
  rad=-.0038*belt*(.66+.34*front)-.0036*g(y,1.224,.063)*quarter
  p1[:,1]+=.0027*belt*(side-.55)*front
  # Cloth is tensioned from the diagonal sling to the hem, not evenly striped.
  line=1.183+.20*(ax-.060)
  rad+=(.0018*g(y,line,.008)-.0005*g(y,line-.010,.009))*g(ax,.095,.025)*front
 p1[:,0]+=dx*rad;p1[:,2]+=dz*rad
 p1+=radial(p)*shape_shell(p,k)[:,None]
 return p1
def run(a,o,stats):
 assert a.resolve()!=o.resolve()
 gl=GLB(a/'data/one.glb');rows={}
 for k in ['shirt','tennisdress','sportbra']:
  if k=='shirt':
   pr=surfaces(gl,k)[0];attr=pr['attributes'];p,n=[gl.acc(attr[i]) for i in ['POSITION','NORMAL']];t=gl.acc(attr['TANGENT']) if 'TANGENT' in attr else None;f=gl.acc(pr['indices']).reshape(-1,3)
  else:
   cut=Path('data/batch1',k+'.json');v,f=stream(a/cut,20);p,n,t=v[:,:3],v[:,3:6],v[:,16:20]
   bp=surfaces(gl,'body')[0];profiles(p.astype('d'),f,gl.acc(bp['attributes']['POSITION']).astype('d'),gl.acc(bp['indices']).reshape(-1,3),k)
  old=p.astype('d').copy();q=warp(old,k);off=np.linalg.norm(q-old,axis=1);active=off>3e-7
  jac=np.stack([(warp(old+e*.0001,k)-warp(old-e*.0001,k))/.0002 for e in np.eye(3)],axis=2)
  det=np.linalg.det(jac);assert det.min()>.15,(k,det.min())
  N=unit(np.linalg.solve(jac.transpose(0,2,1),n.astype('d')[:,:,None])[:,:,0])
  if k!='shirt':
   pattern=normal_field(old,k);orient=np.einsum('ij,ij->i',N,radial(old));blend=coverage(old,k)*ramp(.42,.84,abs(orient))*(.70 if k=='tennisdress' else .58)
   # Do not smooth across a cut boundary: keep piping / armholes / inner rim
   # normals, and retain main tangent (UV weave direction) on both plies.
   N=unit(N*(1-blend[:,None])+pattern*np.sign(orient)[:,None]*blend[:,None])
  p[active]=q[active];n[active]=N[active]
  if t is not None:
   tan=np.einsum('ijk,ik->ij',jac,t[:,:3]);tan=unit(tan-N*(tan*N).sum(1)[:,None]);t[active,:3]=tan[active]
  ee=np.unique(np.sort(f[:,[[0,1],[1,2],[0,2]]].reshape(-1,2),1),axis=0);len0=np.linalg.norm(old[ee[:,1]]-old[ee[:,0]],axis=1);select=(len0>.0005)&active[ee].any(1)
  lens=np.linalg.norm(p[ee[:,1]]-p[ee[:,0]],axis=1)
  rows[k]=dict(vertices=int(len(p)),modified=int(active.sum()),mm_max=round(off.max()*1000,3),jacobian_min=round(det.min(),4),edge_ratio_p01_p50_p99=np.percentile(lens[select]/len0[select],[1,50,99]).round(4).tolist(),edges_delta_gt8mm_and_ratio_gt1p5=int(((lens>1.5*len0)&((lens-len0)>.008)).sum()))
  if k=='shirt':
   # Relax binding gradients near hem: the legacy 20-mm torso strip bridges
   # to Spine too abruptly when the player sets every ratio to its maximum.
   ji=gl.acc(attr['JOINTS_0']);wt=gl.acc(attr['WEIGHTS_0']);orig_w=wt.copy()
   node=next(o for o in gl.doc['nodes'] if o.get('name')=='shirt' and 'mesh' in o)
   names=[gl.doc['nodes'][i]['name'] for i in gl.doc['skins'][node['skin']]['joints']]
   jC,jS=[names.index(i) for i in ('Chest','Spine')]
   x,y,z=old.T; m=(.52*g(y,1.153,.046))*ramp(.045,.100,abs(x))*(1-ramp(.14,.16,abs(x)))*ramp(-.042,.002,z)
   C=ji==jC;S=ji==jS;both=C.any(1)&S.any(1);m=m*both
   c=(wt*C).sum(1);s0=(wt*S).sum(1)
   dc=(.53*(c+s0)-c)*m
   wt[:]+=dc[:,None]*(C.astype('d')-S.astype('d'))
   assert np.min(wt)>=-1.e-7 and np.max(np.abs(wt.sum(1)-orig_w.sum(1)))<1e-5
   rows[k]['weight_painted_vertices']=int((abs(wt-orig_w).max(1)>1.e-6).sum())
   gl.doc['accessors'][attr['POSITION']].update(min=p.min(0).tolist(),max=p.max(0).tolist());gl.save(o/'data/one.glb')
  else:store(o/cut,v,f)
 print(json.dumps(rows,indent=2));stats.write_text(json.dumps(rows,indent=2))
if __name__=='__main__':run(*[Path(i) for i in sys.argv[1:4]])
