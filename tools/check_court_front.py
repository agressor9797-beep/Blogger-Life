"""Regression test for the centre-chest fitting defect. Run batch_surfaces.gd first.
Uses actual deformed Godot triangles, not a comparison of rest skeletons. Tests a
closed patch of the front bodice only, not an intersection certificate for all poses.
"""
import numpy as np,sys,pathlib
from scipy.spatial import cKDTree
path=pathlib.Path(sys.argv[1])
Q=np.array(np.meshgrid(np.linspace(-.026,.026,15),np.linspace(1.198,1.265,20))).reshape(2,-1).T
def front(p,f,q):
 tri=p[f];row=cKDTree(tri[:,:,:2].mean(1)).query(q,k=60)[1];vv=tri[row]
 x=vv[:,:,0];e=vv[:,:,1]-x;s=vv[:,:,2]-x;b=q[:,None,:]-x[:,:,:2]
 dt=e[:,:,0]*s[:,:,1]-e[:,:,1]*s[:,:,0];nz=np.abs(dt)>1.e-12;den=np.where(nz,dt,1.)
 a=(b[:,:,0]*s[:,:,1]-b[:,:,1]*s[:,:,0])/den;c=(e[:,:,0]*b[:,:,1]-e[:,:,1]*b[:,:,0])/den
 zz=x[:,:,2]+a*e[:,:,2]+c*s[:,:,2]
 return np.max(np.where(nz&(a>=-1e-5)&(c>=-1e-5)&(a+c<=1.00001),zz,-1.),axis=1)
def sample(mesh,base):
 v=np.fromfile(path/(base+'-'+mesh+'.vertices'),'<f4').reshape(-1,3)
 f=np.fromfile(path/(mesh+'.indices'),'<u4').reshape(-1,3)
 return front(v,f,Q)
cases=[x.name[:-len('-body.vertices')] for x in sorted(path.glob('*-body.vertices'))]
assert len(cases)==18
out=[]
for case in cases:
 skin=sample('body',case)
 for garment in ['sportbra','tennisdress']:
  cloth=sample(garment,case)
  valid=(skin>-.2)&(cloth>0.)
  assert valid.sum()>len(Q)*.90,(case,garment,valid.sum())
  delta=1000*(cloth-skin)[valid]
  print(case,garment,'min / median (mm):',*[round(v,1) for v in [delta.min(),np.median(delta)]])
  out.append(delta.min())
assert min(out)>=0.,'Anterior bodice penetrates One'
print('PASS',len(cases)*2,'deformed surfaces; minimum anterior bodice clearance %.1f mm.'%min(out))
