"""Bake ACCAD Female1 B03 Walk1 to ORIGINAL One bind frames and measure contact curves.
Usage: python tools/retarget_walk.py /path/to/Female1_B03_Walk1.bvh (from work/)
Requires numpy/scipy. The original character is read only. Distances in meters.
"""
import pathlib, sys, json, struct
import numpy as np
from scipy.spatial.transform import Rotation as R
from scipy.ndimage import gaussian_filter1d
from bvh_fk import load
def clean(a): return np.asarray(a).round(7).tolist()
def shortest(a,b):
 a=a/np.linalg.norm(a); b=b/np.linalg.norm(b);return R.from_quat(np.r_[np.cross(a,b),1+a@b])
f=open('project/data/one.glb','rb');f.seek(12);n=struct.unpack('<I',f.read(4))[0];f.read(4)
nodes=json.loads(f.read(n))['nodes']; parents={k:i for i,n in enumerate(nodes) for k in n.get('children',[])}; idx={n['name']:i for i,n in enumerate(nodes)}
def rest(i):
 v=nodes[i];t=np.array(v.get('translation',[0,0,0])); q=R.from_quat(v.get('rotation',[0,0,0,1]))
 if i in parents:
  rp,tp=rest(parents[i]);return rp*q,tp+rp.apply(t)
 return q,t
bvh=pathlib.Path(sys.argv[1]);dt,names,pos,world,local=load(bvh)
a,b=93,130; N=b-a; v=(pos['Hips'][b]-pos['Hips'][a])*.01
yaw=np.arctan2(v[0],v[2]); orient=R.from_euler('y',-yaw)
# Overlap correspondences across 3 frames on either side to remove the seam
# without freezing extrema or mirroring the performer's natural asymmetry.
def period(k,seq):
 i=a+k; other=i+N if k<3 else (i-N if k>N-4 else i)
 mix=.5*(1-min(k,N-k)/3) if other!=i else 0
 if isinstance(seq,R):return seq[i]*R.from_rotvec((seq[i].inv()*seq[other]).as_rotvec()*mix)
 return seq[i]*(1-mix)+seq[other]*mix
mp={'Hips':'Hips','Spine':'Spine','Chest':'Spine1','Neck':'Neck','Head':'Head'}
for suffix,prefix in [('.L','Left'),('.R','Right')]:
 for j,s in zip(['Shoulder','UpperArm','LowerArm','Hand','Thigh','Shin','Foot'],['Shoulder','Arm','ForeArm','Hand','UpLeg','Leg','Foot']):mp[j+suffix]=prefix+s
ref={'UpperArm':'LowerArm','LowerArm':'Hand','Thigh':'Shin','Shin':'Foot'}
correct={}
cal={}
for j,s in mp.items():
 base=j.split('.')[0]; suffix=j[len(base):];src=orient*world[s]; input_src=src
 if base in ref:
  ch=ref[base]+suffix;target=rest(idx[ch])[1]-rest(idx[j])[1];sd=world[s][0].inv().apply(pos[mp[ch]][0]-pos[s][0]);src=src*shortest(target,sd)
 # Shoulder girdle/feet BVH axes have roll bias in bind: calibrate
 # standing portions. Do not cancel captured relative movement.
 if base=='Shoulder':
  avg=src[a:b].mean(); torso=(orient*world['Spine1'])[a:b].mean();src=src*(avg.inv()*torso)
 if base=='Foot':
  sl=slice(99,108) if suffix=='.L' else slice(116,125)
  avg=src[sl].mean();src=src*avg.inv()
 if base in ('Hips','Spine','Chest','Head','Neck'):
  avg=src[a:b].mean();src=src*R.from_rotvec(-avg.as_rotvec()*.82)
 cal[j]=input_src[0].inv()*src[0]
 for iteration in range(2):
  q0=src.as_quat(); last=src
  left=R.from_quat(np.concatenate([q0[:1],q0[:-1]]));right=R.from_quat(np.concatenate([q0[1:],q0[-1:]]))
  src=last*R.from_rotvec(.24*((last.inv()*left).as_rotvec()+(last.inv()*right).as_rotvec()))
 correct[j]=src
# Normalized per-foot planar translation and sole clearance measured from BVH joints.
def footinfo(s):
 records=[];p=orient.apply(pos[s+'Foot']*.01); toe=orient.apply(pos[s+'ToeBase']*.01)
 for i in range(a,b+1):
  f=(i-a)/N
  dxz=p[i,[0,2]]; txyz=toe[i]
  records.append([*dxz,*txyz,p[i,1]])
 return np.array(records)
# Use heel/forefoot-pivot horizontal virtual center measured on mocap rig.
F={s:footinfo(s) for s in ['Left','Right']}
quat=[];root=[];contact=[]
h=orient.apply(pos['Hips']*.01);drift=h[b]-h[a]
for k in range(N):
 target={j:period(k,q)*rest(idx[j])[0] for j,q in correct.items()}
 qs=[]
 for j,s in mp.items():
  p=nodes[parents[idx[j]]]['name'];rp=target.get(p,rest(parents[idx[j]])[0]);qs.append(clean((rp.inv()*target[j]).as_quat()))
 quat.append(qs)
 r=h[a+k]-(h[a]+drift*k/N)
 root.append(clean(r))
 side='Right' if k<19 else 'Left';i0,i1=(0,19) if k<19 else (19,N)
 A=F[side]; diff=A[i1,1]-A[i0,1]
 # For horizontal swing timing track the physical toe (not ankle rotation);
 # normalize with endpoint buffers during double support.
 raw=(A[k,4]-A[i0,4])/(A[i1,4]-A[i0,4]); start=.025;end=.975
 u=np.clip((raw-start)/(end-start),0,1);# smooth endpoint slopes, not central swing
 if u<.09:u=.09*(u/.09)**2*(2-u/.09)
 if u>.91:u=1-.09*((1-u)/.09)**2*(2-(1-u)/.09)
 # Clearance of the lowest shoe marker on captured foot. The virtual heel
 # extends behind the ankle; toe's own bone flexes independently on release.
 P=orient.apply(pos[side+'Foot']*.01)
 sh=orient*world[side+'Foot'];heel=P+sh.apply([0,-.068,-.055])
 T=orient.apply(pos[side+'ToeBaseEnd']*.01)
 y=np.minimum(T[:,1],heel[:,1]); low=np.percentile(y[a:b],18)
 lift=max(0,y[a+k]-low)
 if k==i0:lift=0.
 gate=np.clip((k-i0)/3,0,1)*np.clip((i1-k)/3,0,1)
 contact.append([round(float(u),7),round(float(lift*gate),7)])
# Smooth measurement noise before sampling, keeping the actual two asymmetric half cycles.
for start,stop in [(0,19),(19,N)]:
 vals=np.array(contact[start:stop]+[[1,0]])
 for c,sd in [(0,1.05),(1,1.25)]:
  v0=gaussian_filter1d(vals[:,c],sd,mode="nearest");v0[0]=0;v0[-1]=1 if c==0 else 0
  for u0 in range(stop-start):contact[start+u0][c]=round(float(v0[u0]),7)
# x/y/z periodic hip motion, centered. Preserve vertical and lateral weight transfer.
root=np.asarray(root);root-=root.mean(0);root[:,1]-=.045
out={'source':'ACCAD Female1_B03_Walk1.bvh 93:130 (0-based)','period':N*dt,'half':19,'distance':float(np.linalg.norm(v[[0,2]])),'bones':list(mp),'rot':quat,'hip':clean(root),'contact':contact}
# Other takes from the SAME performer: real redirection, gait initiation,
# and termination. Mirror the *global* deform (not local Euler angles) for
# the other starting side. No replacement for mocap is synthesized.
def auxiliary(file,start,end,mid,turn=False,mirror=False):
 dt,n,p,wr,lo=load(bvh.with_name(file)); H=p['Hips']
 if turn:
  vel=gaussian_filter1d(np.gradient(H,axis=0),5,axis=0)
  angle=np.arctan2(vel[:,0],vel[:,2])
 else:
  travel=H[end]-H[start];angle=np.repeat(np.arctan2(travel[0],travel[2]),len(H))
 ori=R.from_euler('y',-angle[:,None])
 rot={}
 for j,s in mp.items():
  opposite=(j[:-1]+('L' if j.endswith('R') else 'R')) if '.' in j else j
  key=opposite if mirror else j
  src=ori*wr[mp[key]]*cal[key]
  if mirror:
   mat=src.as_matrix();mat[:,0,:]*=-1;mat[:,:,0]*=-1;src=R.from_matrix(mat)
  for _ in range(2):
   q0=src.as_quat()
   left=R.from_quat(np.concatenate([q0[:1],q0[:-1]]));right=R.from_quat(np.concatenate([q0[1:],q0[-1:]]))
   src=src*R.from_rotvec(.24*((src.inv()*left).as_rotvec()+(src.inv()*right).as_rotvec()))
  rot[j]=src
 result=[]
 for i in range(start,end+1):
  target={}
  for j,r in rot.items():
   q=r[i]
   if turn:
    other=i+(end-start) if i<start+4 else i-(end-start) if i>end-4 else i
    mix=.5*max(0,1-min(end-i,i-start)/4)
    q=q*R.from_rotvec((q.inv()*r[other]).as_rotvec()*mix)
   target[j]=q*rest(idx[j])[0]
  row=[]
  for j in mp:
   par=nodes[parents[idx[j]]]['name']
   rp=target.get(par,rest(parents[idx[j]])[0])
   row.append(clean((rp.inv()*target[j]).as_quat()))
  result.append(row)
 return {'source':file,'interval':[start,end],'half':mid-start,'rot':result}

out['variants']={}
for label,file,start,end,mid,tr,mir in [
 ('left','Female1_B09_WalkTurnLeft90.bvh',110,151,132,True,False),
 ('right','Female1_B12_WalkTurnRight90.bvh',117,155,137,True,False),
 ('startL','Female1_B01_StandToWalk.bvh',20,51,35,False,False),
 ('startR','Female1_B01_StandToWalk.bvh',20,51,35,False,True),
 ('stopR','Female1_B02_WalkToStandT2.bvh',120,147,133,False,False),
 ('stopL','Female1_B02_WalkToStandT2.bvh',120,147,133,False,True)]:
 out['variants'][label]=auxiliary(file,start,end,mid,tr,mir)
# The first translating foot does not use the cyclic B03 swing:
# the performer keeps both feet still through an anticipatory weight shift.
_,_,startpos,startworld,_=load(bvh.with_name("Female1_B01_StandToWalk.bvh"))
f=startpos["LeftFoot"][20:52]*.01
toe=startpos["LeftToeBaseEnd"][20:52]*.01
travel=f[-1]-f[0];travel[1]=0;travel/=np.linalg.norm(travel)
distance=(toe-toe[0])@travel
curve=gaussian_filter1d(np.maximum.accumulate(np.maximum(0,distance-.0015)),.8)
curve=(curve-curve[0])/(curve[-1]-curve[0])
height=gaussian_filter1d(np.maximum(0,np.minimum(toe[:,1]-toe[0,1],f[:,1]-f[0,1])),.8)
out['init_contact']=clean(np.stack([curve,height],axis=1))
pathlib.Path('project/data/one_walk_accad.json').write_text(json.dumps(out,separators=(',',':')))
print('source',bvh.name,'frames',N,'cycle',out['period'],'m',out['distance'],'peak toe clearance',max(x[1] for x in contact))
