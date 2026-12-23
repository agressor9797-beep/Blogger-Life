"""Measure shade frame tracking against finite triangles on a real hair-guide fixture.
Isolates guide bending only: not a mobile GPU timing nor validation of collar response.
Run with PROJECT and JSON produced by hair_guides.gd. Reject geometry or UV changes."""
import sys,json,numpy as np
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from hair_gradient63 import parse,attr
def uvec(v):return v/np.maximum(np.linalg.norm(v,axis=1)[:,None],1e-14)
def sstep(k):k=np.clip(k,0,1);return k*k*(3-2*k)
def diff(v,w):return np.rad2deg(np.arccos(np.clip(np.einsum('ij,ij->i',uvec(v),uvec(w)),-1.,1.)))
project=Path(sys.argv[1]); shifts=json.load(open(sys.argv[2])); rows=[]
for name,guide in sorted(shifts.items()):
    j,b=parse(project/f'data/studio/{name}.glb');pr=j['meshes'][0]['primitives'][0];a=pr['attributes']
    v=attr(j,b,a['POSITION']).astype(float);uv=attr(j,b,a['TEXCOORD_1']).astype(float);g=(attr(j,b,a['COLOR_0'])[:,:3].astype(float)-128)*.125
    tri=attr(j,b,pr['indices']).reshape(-1,3)
    zone=uv[:,0].astype(int); u=uv[:,1]; x=v[:,0]; row=u*5; ix=np.minimum(4,np.floor(row)).astype(int)
    sx=np.clip((np.abs(x)-.072)/.038,0,1); side=sstep(sx)
    lane_raw=3+x*18; lane=np.where(zone==1,np.where(x<0,7+.999*(1-side),9+.999*side),np.clip(lane_raw,0,5.999))
    lane=np.where(zone==3,3,lane); lane0=lane.astype(int); lx=lane%1;dl=6.*lx*(1.-lx);lx=sstep(lx)
    guides=np.array(guide).reshape(11,6,3)
    a0,a1=guides[lane0,ix],guides[lane0,ix+1];b0,b1=guides[lane0+1,ix],guides[lane0+1,ix+1]
    xi=(row-ix)[:,None];lx=lx[:,None];s0=a0+(a1-a0)*xi;s1=b0+(b1-b0)*xi
    raw=s0+(s1-s0)*lx;drow=5.*((a1-a0)*(1-lx)+(b1-b0)*lx)
    su=np.clip(u/.24,0,1)[:,None]; mask=sstep(su);bend=raw*mask
    gu=drow*mask+raw*6*su*(1-su)/.24
    dx=np.where(zone==1,.999*6*sx*(1-sx)/.038,np.where(zone==3,0.,np.where((lane_raw>0)&(lane_raw<5.999),18.,0.)))
    gx=(s1-s0)*mask*(dx*dl)[:,None]
    active=(zone==1)|(zone==2)|(zone==3);t=tri[np.all(active[tri],axis=1)]
    e=v[t[:,1]]-v[t[:,0]];f=v[t[:,2]]-v[t[:,0]];pre=np.cross(e,f)
    newpos=v+bend;post=np.cross(newpos[t[:,1]]-newpos[t[:,0]],newpos[t[:,2]]-newpos[t[:,0]])
    # Vertex-averaged frame Jacobian, matched to a triangle's true change normal.
    def move(vec):
        v3=vec[:,None,:]
        return (v3+gu[t]*np.sum(g[t]*v3,axis=2)[:,:,None]+gx[t]*v3[:,:,0:1]).mean(axis=1)
    pred=np.cross(move(e),move(f));ok=(np.linalg.norm(pre,axis=1)>1e-7)&(np.linalg.norm(post,axis=1)>1e-7)
    a=diff(pre[ok],post[ok]);c=diff(pred[ok],post[ok])
    rows.append(dict(style=name,triangles=int(ok.sum()),old_median_deg=round(np.median(a),3),new_median_deg=round(np.median(c),3),old_p95_deg=round(np.percentile(a,95),3),new_p95_deg=round(np.percentile(c,95),3)))
    moving=a>.15
    rows[-1].update(old_moving_median_deg=round(np.median(a[moving]),3),new_moving_median_deg=round(np.median(c[moving]),3))
    assert np.median(c[moving])<np.median(a[moving]) and np.percentile(c,95)<np.percentile(a,95),rows[-1]
print(json.dumps(rows,indent=2))
