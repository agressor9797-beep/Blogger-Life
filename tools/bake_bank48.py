"""Reproducibly retarget ACCAD Female1 motion to the ORIGINAL One bind rig.
Run: python tools/bake_bank48.py --glb project/data/one.glb --source src --out project/data/mocap48
Dependencies: Python, NumPy and SciPy. No estimates of motion from hand animation.
"""
import argparse,json,struct
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation as R
from bvh_fk import load

# source substring, first/last boundary indices, first step's second boundary
# Loops omit the last row, which duplicates the incoming phase; transitions keep it.
# Start/stop/turns include genuine double support or pivot, not mirrored substitutes.
TABLE = dict(
    idle=('A01_Stand',10,80,None),
    walk01=('B01_StandToWalk',95,138,117),
    walk02=('B02_WalkToStand',42,82,62),
    walk03=('B02_WalkToStandT2',39,78,59),
    walk04=('B03_Walk1',93,130,112),
    walk05=('B08_WalkBackwardsStopForwards',260,298,280),
    walk_start=('B01_StandToWalk',24,76,None),
    walk_stop=('B02_WalkToStandT2',100,147,None),
    run01=('C03_Run',2,24,13),
    run02=("C04_RunToWalk1",4,27,15),
    run_start=('C05_WalkToRun',104,147,None),
    run_stop=('C02_RunToStand',16,112,None),
    run_to_walk=('C04_RunToWalk1',12,80,None),
    turn_left45=('B10_WalkTurnLeft45',93,143,None),
    turn_right45=('B13_WalkTurnRight45',119,170,None),
    turn_left90=('B09_WalkTurnLeft90',100,152,None),
    turn_right90=('B12_WalkTurnRight90',100,148,None),
    turn_left180=('B15_WalkTurnAround180',143,215,None),
)
MAPPING={'Hips':'Hips','Spine':'Spine','Chest':'Spine1','Neck':'Neck','Head':'Head'}
for suffix,side in ((".L","Left"),(".R","Right")):
    for joint,src in (("Shoulder","Shoulder"),("UpperArm","Arm"),("LowerArm","ForeArm"),("Hand","Hand"),("Thigh","UpLeg"),("Shin","Leg"),("Foot","Foot")):
        MAPPING[joint+suffix]=side+src

def norm(v): return v/np.linalg.norm(v)
def shortest(a,b):
    a=norm(a);b=norm(b)
    if a@b < -0.99999:
        seed=np.eye(3)[np.argmin(np.abs(a))]
        return R.from_rotvec(norm(np.cross(a,seed))*np.pi)
    return R.from_quat(np.r_[np.cross(a,b),1+a@b])

def smooth(a,b,v):
    u=np.clip((v-a)/(b-a),0,1)
    return u*u*(3-2*u)

def fcut(a,b,t): return np.clip((t-a)/(b-a),0,1)
def y_angle(x): return np.arctan2(x[...,0],x[...,2])
def close(v): return np.arctan2(np.sin(v),np.cos(v))
def rnd(x): return np.asarray(x).round(7).tolist()

def slo(a):
    # All joints have real captured orientations; only remove measurement jitter.
    a0=a.as_quat()
    before = R.from_quat(np.concatenate([a0[:1],a0[:-1]]))
    after = R.from_quat(np.concatenate([a0[1:],a0[-1:]]))
    return a*R.from_rotvec(.18*((a.inv()*before).as_rotvec()+(a.inv()*after).as_rotvec()))

def inspect(g):
    with open(g,'rb') as f:
        assert f.read(4)==b"glTF"
        f.seek(12)
        n=struct.unpack('<I',f.read(4))[0]
        assert f.read(4)==b'JSON'
        nodes=json.loads(f.read(n))['nodes']
    parents={k:i for i,n in enumerate(nodes) for k in n.get('children',[])}
    index={n['name']:i for i,n in enumerate(nodes) if 'name' in n}
    def rest(i):
        n=nodes[i]
        t=np.array(n.get('translation',[0,0,0]))
        q=R.from_quat(n.get('rotation',[0,0,0,1]))
        if i in parents:
            r,p=rest(parents[i]);return r*q,p+r.apply(t)
        return q,t
    rest_pose={n:rest(index[n]) for n in MAPPING}
    parent_name={n:nodes[parents[index[n]]]['name'] for n in MAPPING}
    rest_parent={n:rest(parents[index[n]])[0] for n in MAPPING}
    return rest_pose,parent_name,rest_parent

def convert(abs_r, rest, parents, rest_parent):
    target = {j:q*rest[j][0] for j,q in abs_r.items()}
    row = []
    for j in MAPPING:
        q=(target.get(parents[j],rest_parent[j]).inv()*target[j]).as_quat()
        # Consistent hemisphere for engines that interpolate rotations.
        for i in range(1,len(q)):
            if np.dot(q[i-1],q[i])<0: q[i]*=-1
        row.append(q)
    return np.stack(row,axis=1)

def motion_plane(p,r):
    h=p['Hips']*.01
    shoulder=p['LeftShoulder']-p['RightShoulder']
    hip=p['LeftUpLeg']-p['RightUpLeg']
    across=norm_rows(shoulder)*.34+norm_rows(hip)*.66
    # Female1 +x points to its left, +z forward.
    axis=np.column_stack([-across[:,2],np.zeros(len(h)),across[:,0]])
    face=gaussian_filter1d(np.unwrap(y_angle(axis)),1.8)
    return h,face
def norm_rows(x): return x/np.maximum(np.linalg.norm(x,axis=1,keepdims=True),1e-8)

def motion_markers(p,w,s):
    ankle=p[s+'Foot']*.01
    # Both raw toe joint and virtual heel are computed on the source skeleton,
    # never on the worn shoe. Runtime uses the per-item sole mesh for ground height.
    heel=ankle+w[s+'Foot'].apply([0,-.068,-.055])
    tip=p[s+'ToeBaseEnd']*.01
    return np.stack([heel,tip],axis=1)

def contacts(p,w,start,end,dt,mode):
    result=[]; floor=[]
    for s in ("Left","Right"):
        m=motion_markers(p,w,s)
        speed=np.linalg.norm(gaussian_filter1d(np.gradient(m[:,:,[0,2]],axis=0),.55,axis=0),axis=-1)/dt
        z=m[:,:,1]
        stationary=(speed[start:end+1]<.19)
        low=z[start:end+1][stationary]
        near=np.percentile(low,27) if len(low)>8 else np.percentile(z[start:end+1],12)
        c=((1-smooth(.085,.56 if mode=="run" else .45,speed))*(1-smooth(.020,.070,z-near))).max(axis=1)
        result.append(gaussian_filter1d(c,.57))
        floor.append(near)
    return np.stack(result,axis=1),float(np.mean(floor))

def calibrate(data,rest):
    # Per bone constant bias in world-aligned pose + authentic dynamic changes.
    # Reference limb offsets do not depend on frame 0 orientation.
    dt,ns,p,w,l=data
    h,face=motion_plane(p,w)
    d=h[138]-h[95]
    o=R.from_euler('y',-y_angle(d))
    axes={}
    for j,s in MAPPING.items():
        src=o*w[s]
        base=j.split('.')[0];suffix=j[len(base):]
        ref={'UpperArm':'LowerArm','LowerArm':'Hand','Thigh':'Shin','Shin':'Foot'}
        c=R.identity()
        if base in ref:
            nj=ref[base]+suffix
            target=rest[nj][1]-rest[j][1]
            ds=w[s][0].inv().apply(p[MAPPING[nj]][0]-p[s][0])
            c=shortest(target,ds)
        elif base=='Shoulder':
            c=src[95:138].mean().inv()*(o*w['Spine1'])[95:138].mean()
        elif base=='Foot':
            stance=slice(100,111) if suffix=='.L' else slice(122,133)
            c=src[stance].mean().inv()
        elif base in ('Hips','Spine','Chest','Head','Neck'):
            c=R.from_rotvec(-src[95:138].mean().as_rotvec()*.82)
        axes[j]=c
    return axes

def fit(data,kind,filename,a,b,mid,rest,parents,rest_parent,bias):
    dt,_,p,w,ll=data
    h,face=motion_plane(p,w)
    count=b-a; loop=mid is not None
    d=h[b]-h[a]; end_idx=b if loop else b+1
    assert b<len(h) and a>=0 and count>=20
    # Straight clips use the geometric heading; start and stop have a
    # stationary interval where instantaneous velocity is not a direction.
    lo,hi=(a,a+12)
    start_heading=y_angle(h[hi]-h[lo])
    if kind=='walk_start' or kind=='idle':start_heading=float(np.median(face[a:a+12]))
    if loop or kind.startswith('run_'):start_heading=y_angle(d)
    if kind.startswith('turn_'):
        start_heading=float(np.median(face[a:a+10]))
        facing=close(face-start_heading)
        # Keep a continuous turn around ±180°, not a numerical wrapping seam.
        facing=np.unwrap(facing);facing-=facing[a]
        turn_axis=R.from_euler('y',-(start_heading+facing)[:,None])
    else:
        facing=np.zeros(len(h))
        turn_axis=R.from_euler('y',-start_heading)
    c,ground=contacts(p,w,a,b,dt,'run' if kind.startswith('run') else 'walk')
    r={}
    for joint,name in MAPPING.items():
        src=slo(turn_axis*w[name]*bias[joint])
        if loop and a>=3 and b+3<len(h):
            # Nearby real overlap samples only; no copying one leg's cycle to the other.
            sq=[]
            for k in range(count):
                i=a+k
                near=i+count if k<3 else i-count if k>=count-2 else i
                f=.5*max(0,1-min(k,count-k)/3)
                sq.append((src[i]*R.from_rotvec((src[i].inv()*src[near]).as_rotvec()*f)).as_quat())
            r[joint]=R.from_quat(sq)
        else:
            r[joint]=src[a:end_idx]
    q=convert(r,rest,parents,rest_parent)
    trajectory=R.from_euler('y',-start_heading).apply(h[a:b+1]-h[a])
    # Whole-body movement is retained in travel. On gentle turns specifically
    # keep the authored curved path separate from the local pelvis.
    drift=gaussian_filter1d(trajectory,5,axis=0)
    if loop:
        prog=trajectory.copy()
        prog[:,0]=np.linspace(0,trajectory[-1,0],count+1)
        prog[:,2]=np.linspace(0,trajectory[-1,2],count+1)
    elif kind=='idle':
        prog=np.zeros_like(trajectory)
    else:
        prog=drift-np.linspace(1.,0.,count+1)[:,None]*drift[0]+np.linspace(0.,1.,count+1)[:,None]*(trajectory[-1]-drift[-1])
    prog[:,1]=0.
    local=trajectory-prog
    if loop:
        local-=local[:-1].mean(axis=0)
        if a>=3 and b+3<len(h):
            c0=c.copy()
            for k in range(3):
                f=.5*(1-k/3)
                c[a+k]=(1-f)*c0[a+k]+f*c0[b+k]
            for k in range(1,3):
                f=.5*(1-k/3)
                c[b-k]=(1-f)*c0[b-k]+f*c0[a-k]
    elif kind=='walk_start' or kind=='idle':
        local[:,1]-=local[:9,1].mean()
    elif kind.endswith('stop'):
        local[:,1]-=local[-9:,1].mean()
    else:
        local[:,1]-=np.mean(local[:,1])
    dstlen=len(q)
    # The closest heel/toe line determines a physical ray, not a hard step.
    # At runtime volume and thickness are available in the existing Foot IK.
    out={'source':filename,'start_frame':a,'end_frame':b,'sample_time':dt,
         'period':count*dt,'loop':loop,'bones':list(MAPPING),
         'rot':rnd(q),'hip':rnd(local[:dstlen]),'root_y_raw_span_m':float(np.ptp(h[a:b+1,1])),
         'travel':rnd(prog[:dstlen]),'facing':rnd(facing[a:end_idx]),'yaw':rnd(facing[a:end_idx]),
         'travel_end':rnd(prog[-1]),'distance':float(np.linalg.norm(prog[-1,[0,2]])), 'contact':rnd(c[a:end_idx]),
         'source_heading_radians':float(start_heading),'source_ground_m':ground}
    if loop:out['half']=mid-a
    return out

def mirror_clip(clip,rest,parents,rest_parent):
    """Reflect captured deltas in sagittal plane, not local joint Euler values."""
    out=dict(clip)
    G={}
    rows=np.asarray(clip['rot'])
    for i,name in enumerate(MAPPING):
        G[name]=G.get(parents[name],rest_parent[name])*R.from_quat(rows[:,i])
    align=np.diag([-1.,1.,1.])
    absolute={}
    for name in MAPPING:
        flip=name[:-1]+('R' if name.endswith('.L') else 'L') if '.' in name else name
        d=G[flip]*rest[flip][0].inv()
        absolute[name]=R.from_matrix(align@d.as_matrix()@align)
    out['rot']=rnd(convert(absolute,rest,parents,rest_parent))
    for k in ('hip','travel','travel_end'):
        vals=np.asarray(out[k]);vals[...,0]*=-1;out[k]=rnd(vals)
    for k in ('yaw','facing'):
        out[k]=rnd(-np.asarray(out[k]))
    out['contact']=rnd(np.asarray(out['contact'])[:,::-1])
    out['mirrored']=True
    out['source_action']='B15 opposite-side mirror of a genuine 180-degree pivot; not a new capture'
    return out

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--glb',type=Path,required=True)
    parser.add_argument('--source',type=Path,required=True)
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('clips',nargs='*')
    args=parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    rest,parents,rest_parent=inspect(args.glb)
    base=load(args.source/'Female1_B01_StandToWalk.bvh')
    bias=calibrate(base,rest)
    for k in (args.clips or list(TABLE)+['turn_right180']):
        f,a,b,mid=TABLE['turn_left180' if k=='turn_right180' else k]
        fn=args.source/f'Female1_{f}.bvh'
        d=fit(load(fn),k,fn.name,a,b,mid,rest,parents,rest_parent,bias)
        if k=='turn_right180': d=mirror_clip(d,rest,parents,rest_parent)
        (args.out/(k+'.json')).write_text(json.dumps(d,ensure_ascii=False,separators=(',',':'),allow_nan=False))
        ha=np.array(d['hip'])[:,1]
        c=np.array(d['contact'])
        print(k,d['source'],a,b,len(d['rot']),round(d['period'],3),round(d['distance']/d['period'],3),round(np.ptp(ha)*1000,1),[int(np.count_nonzero(c[:,i]>.55)) for i in range(2)],round(np.degrees(d['yaw'][-1]),1))

if __name__=='__main__':main()
