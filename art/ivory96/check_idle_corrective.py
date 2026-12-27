from pathlib import Path
src=Path(__file__).resolve().with_name('fit_correctives.py')
exec(compile(src.read_text().split('rawframes=json.load')[0],str(src),'exec'))
Drows=np.fromfile(A/'IvoryPoseIdle.bin','f').reshape(-1,3)
D=np.zeros((Nv,3));np.add.at(D,imap,Drows);D/=np.bincount(imap)[:,None]
frames=json.load(open(r/'runtime_poses.json'))['frames']
for f in frames:
 if f['label'] not in ['idle','stop']:continue
 w=f['weights'];pb=body[0]+np.einsum('m,mni->ni',w[0],bd);pt=top[0]+np.einsum('m,mni->ni',w[1],td)
 c=make(pb,pt,np.asarray(f['pose']).reshape(-1,4,4),1.,f['label']+str(f['k']))
 print(c['label'],check(c,np.zeros((Nv,3))),check(c,D),flush=True)
