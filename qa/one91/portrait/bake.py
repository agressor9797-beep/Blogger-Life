"""Generate two RGBA proximity tables in body vertex order using garment geometry."""
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
import sys
path=Path(sys.argv[1])
def read(file):
 data=file.read_bytes()
 size=int.from_bytes(data[:4],"little")
 points=np.frombuffer(data,"<f4",size*3,4).reshape(-1,3)
 normals=np.frombuffer(data,"<f4",size*3,4+12*size).reshape(-1,3)
 indices=np.frombuffer(data,"<i4",offset=4+24*size).reshape(-1,3)
 return points,normals,indices
body,n,idx=read(path/'body0.dat')
rng=np.random.default_rng(91)
rows=(len(body)+255)//256
table=np.zeros((2,rows*256,4),dtype='uint8')
for slot,name in enumerate(['shirt','Noir','Cloud','Haze','Rider','PinkCozyHoodie','Luna','shorts']):
 samples=[]
 for file in sorted(path.glob(name+'*.dat')):
  v,_,tri=read(file)
  a,b,c=v[tri].transpose((1,0,2))
  area=.5*np.linalg.norm(np.cross(b-a,c-a),axis=1)
  # Uniform surface samples, including corners on narrow seams.
  count=max(len(tri),int(area.sum()*240000))
  f=rng.choice(len(tri),size=count,p=area/area.sum())
  t,u=rng.random((2,count,1))
  t=np.sqrt(t)
  samples.extend([v,(1-t)*a[f]+t*((1-u)*b[f]+u*c[f])])
 cloud=np.concatenate(samples)
 dist,j=cKDTree(cloud).query(body)
 outward=np.sum((cloud[j]-body)*n,axis=1)
 occlusion=np.exp(-(dist/.028)**2)*np.clip(.77+outward*20,.25,1)
 table[slot//4,:len(body),slot%4]=np.rint(occlusion*255)
 print(name,len(body),len(cloud),int((occlusion>.08).sum()))
table.tofile(path/'proximity.raw')
