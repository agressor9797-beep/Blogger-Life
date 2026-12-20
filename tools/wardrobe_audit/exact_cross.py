"""Triangle/triangle surface crossing flags, not claims of visible clipping.
Blender command: blender -b -P exact_cross.py -- /path/to/capture-dir
Coplanar hosiery is a shader layer; report N/A. Skip shell approximations as
positive findings. Non-conforming 38 quilt/panel/shader displacement -> not final pixel review."""
import sys,types
from pathlib import Path
from mathutils.bvhtree import BVHTree
Q=Path(__file__).resolve().parent;direc=sys.argv[sys.argv.index('--')+1];sys.argv=['',direc]
try:from scipy.spatial import cKDTree
except ImportError:
 sys.modules.setdefault('scipy',types.ModuleType('scipy'));sys.modules['scipy.spatial']=types.ModuleType('scipy.spatial');sys.modules['scipy.spatial'].cKDTree=None
exec(open(Q/'measure.py').read().split('out=[]')[0])
def collider(xx,faces):
 if not len(faces):return None
 ix,remap=np.unique(faces,return_inverse=True);return BVHTree.FromPolygons(xx[ix].tolist(),remap.reshape(-1,3).tolist(),all_triangles=True)
out=[];mend={}
for cp in J['captures']:
 if cp['phase'] not in ('idle','walk','turn','phone','rig_seated','rig_squat'):continue
 grp=cp['set'];body=cp['body'];phase=cp['phase'];flags=cp.get('body_shader',{});obj=[]
 for k in ('body','covered_foot','portrait_src'):
  if k not in meshes:continue
  s=read(k,body)[0];org,m,n,uv,b,w,ix,e,l,sg,sidx=s
  P=skin(k,s,cp);at=org[ix].mean(1);x=np.abs(at[:,0]);y=at[:,1];z=at[:,2]
  mask=np.ones(len(ix),bool)
  if k=='body' or k=='covered_foot':
   mask&=~(flags.get('chunky',False)&(y<.103))
   mask&=~(flags.get('long_jeans',False)&(y>.158)&(y<1.028))
   mask&=~(flags.get('denim',False)&(y>.855)&(y<1.028))
   mask&=~(flags.get('base_lower',False)&(y>.838)&(y<.995))
   mask&=~(flags.get('base_upper',False)&(y>1.142)&(y<1.225)&(x<.144))
  if k=='covered_foot' and 'tights' in cp['items'] or k=='covered_foot' and 'stockings' in cp['items']:continue
  obj.append((k,collider(P,ix[mask]),at[mask]))
 for item,ks in cp['items'].items():
  if item in ('tights','stockings','Contour') or item in ('bra','thong') and not cp.get('sewn',False):continue
  nfaces=0;cross=0;hits=set();hit_body={}
  for k in ks:
   for s in read(k,body):
    org,m,n,uv,b,w,ix,e,l,sg,sidx=s;P=skin(k,s,cp);at=org[ix].mean(1);keep=np.ones(len(ix),bool)
    if k=='Satin':keep=at[:,1]>1.10 if item=='bra' else at[:,1]<=1.10
    sfx=collider(P,ix[keep]);nfaces+=int(np.sum(keep))
    if not sfx:continue
    for region,bvh,brest in obj:
     if not bvh:continue
     raw=sfx.overlap(bvh);cross+=len(raw)
     if len(raw):
      pairs=np.array(raw)
      for f in np.unique(pairs[:,0]):hits.add((k,sidx,int(f)))
      for q in brest[pairs[:,1]]:
       bx,by,bz=q;zone='hands' if abs(bx)>.5 else 'arm' if abs(bx)>.19 and by>1.17 else ('torso' if by>1.05 else ('lower' if by>.14 else 'foot'));hit_body[zone]=hit_body.get(zone,0)+1
  out.append(dict(item=item,outfit=grp,body=body,phase=phase,triangles=nfaces,crossing_garment_tris=len(hits),pairs=cross,body_zones=';'.join(f'{v}:{n}' for v,n in hit_body.items())))
with open(D/'surface_crossings.csv','w') as f:
 wr=csv.DictWriter(f,fieldnames=list(out[0]));wr.writeheader();wr.writerows(out)
print('EXACT_BVH',len(out),'rows',sum(r['pairs']>0 for r in out),'flagged raw surface crossings; not visually calibrated')
