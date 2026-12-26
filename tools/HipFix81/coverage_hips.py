"""Conservative software depth test: body-vs-garment in the hip-only area; game shader cutouts are not counted, see note."""
from pathlib import Path
import numpy as np,json,ctypes,sys
from scipy.ndimage import label
q=Path(__file__).resolve().parent
r=Path(sys.argv[1]).resolve();allout={}
for p in r.iterdir():
 if not (p/'scene.json').exists():continue
 # Reuse the independent row-major matrix and morph unpacking against actual final Godot data.
 import pathlib
 projectqa=(q/'../../Kitty/qa').resolve();src=(projectqa/'analyse.py').read_text();src=src[src.index('import json,pathlib'):src.index('rows=[];sz=512')]
 ns={'__file__':str(projectqa/'analyse.py'),'__name__':'hip_model'};args=sys.argv;sys.argv=['audit',str(p)];exec(src,ns);sys.argv=args
 D,P,pose,draw,ptr=[ns[k] for k in ('D','P','pose','draw','ptr')];N=384;rows=[]
 for f in D['frames']:
  BV=pose('body',f);CV=pose('pants',f)
  for yaw in range(0,360,45):
   a=np.deg2rad(yaw);C=np.array([np.cos(a),0,-np.sin(a),0,1,0,np.sin(a),0,np.cos(a)],'f4')
   zd=[np.full((N,N),-1e9,'f4') for _ in range(2)]
   bx=np.zeros((N,N,3),'f4');ids=np.zeros((N,N),'u1')
   for k,V in enumerate((CV,BV)):
    for v,ref,t in V:draw(ptr(v),ptr(ref),ptr(t),len(t),ptr(C),ptr(zd[k]),ptr(bx),ptr(ids),N,N/.71,k)
   xx,yy,zz=bx.transpose(2,0,1);region=(abs(xx)<.175)&(yy>.765)&(yy<.909)
   inside=zd[0]>-1e8;diff=zd[1]-zd[0]
   # body sticks >0.75 mm nearer; require same screen line intersects garment.
   danger=region&inside&(diff>.00075);cc,n=label(danger);areas=np.bincount(cc.ravel())[1:];m=max(areas,default=0);marks=np.array([]) if not n else bx[cc==1+areas.argmax()].mean(0)
   rows.append({'tick':f['tick'],'yaw':yaw,'px':int(danger.sum()),'peak':int(m),'xyz':marks.round(4).tolist()})
 allout[p.name]={'views':len(rows),'max_connected_px':max(x['peak'] for x in rows),'over_12_px':sum(x['peak']>=12 for x in rows),'worst':sorted(rows,key=lambda x:x['peak'],reverse=True)[:3]}
 print(p.name,allout[p.name],flush=True)
(r/'coverage.json').write_text(json.dumps(allout,indent=2))
