"""Comparable BVH audit: select triangles by unchanged body bind-space coordinates, not
a fresh garment boundary on each version. Reads skinned source vertices from Godot's
upper_fit40.gd diagnostic (six sizes/mixes and eight actual gameplay poses).
Run Blender -b -P tools/fit41_contacts.py -- /path/to/upper_fit40_capture out.json.
Internal faces/hidden collisions are not necessarily visible holes. Shirt sleeves
touch the side of the chest when the arm swings; do not throw such samples away."""
import numpy as np
from pathlib import Path
import sys,json
from mathutils.bvhtree import BVHTree
D,OUT=map(Path,sys.argv[sys.argv.index('--')+1:]);iD=['body','shirt','tennisdress','sportbra']
def arr(name,d='f4',w=3):return np.fromfile(D/name,d).reshape(-1,w)
def tree(p,faces):return BVHTree.FromPolygons(p.tolist(),faces.tolist(),all_triangles=True)
shapes={}
for k in iD:
 t=k+'-s0';q=arr(t+'.ref');f=arr(t+'.i','i4');j,w=arr(t+'.j','i4',4),arr(t+'.w','f4',4);cc=q[f].mean(1);x,y,z=cc.T
 zones={}
 if k=='body':
  zones['anterior']=(abs(x)<.149)&(y>1.125)&(y<1.352)&(z>.009)
  zones['center']=(abs(x)<.113)&(y>1.128)&(y<1.315)&(z>.035)
  zones['arm_above_bust']=(abs(x)>.198)&(abs(x)<.49)&(y>1.23)&(y<1.40)
 else:zones['whole_upper']=y>1.005
 shapes[k]=(q,f,j,w,zones)
rows=[]
for tag in sorted(D.glob('*.body.t')):
 shape,phase=tag.name[:-7].split('-',1);M=arr(tag.name,'f4',12).reshape(-1,4,3);trees={}
 for k,(q,f,j,w,zones) in shapes.items():
  p=arr(k+'-s0-'+shape+'.v');pp=np.column_stack([p,np.ones(len(p),'f4')]);J=np.einsum('vnia,vn->via',M[j],w,optimize=True);p=np.einsum('vi,via->va',pp,J)
  for zone,mask in zones.items():trees[(k,zone)]=tree(p,f[mask])
 for k in iD[1:]:
  row={'item':k,'shape':shape,'phase':phase}
  for zone in shapes['body'][4]:
   hits=trees[k,'whole_upper'].overlap(trees['body',zone])
   row[zone]=len(set(a for a,_ in hits))
  rows.append(row)
OUT.write_text(json.dumps(rows,indent=1))
for k in iD[1:]:
  sub=[r for r in rows if r['item']==k]
  print(k,len(sub),{z:sum(r[z] for r in sub) for z in shapes['body'][4]},'face hits (triangle-poses)',flush=True)
