"""Frontmost 3D surfaces from true Godot transforms; conservative geometric depth only.
Does not rely on the game's optional body shader masking. Excludes real leg/hem openings.
"""
from pathlib import Path
import numpy as np,json,sys
from scipy.ndimage import label
q=Path('Kitty/qa').resolve();inp=Path(sys.argv[1]).resolve();d={};N=400
for p in sorted(inp.iterdir()):
 if not (p/'scene.json').exists():continue
 s=(q/'analyse.py').read_text();s=s[s.index('import json,pathlib'):s.index('rows=[];sz=512')]
 s=s.replace("kinds=['body','feet','top','pants','shoes']","kinds=['body','RehearsalLeggings','Riviera','Jeans','Shorts']")
 ns={'__file__':str(q/'analyse.py'),'__name__':'hip_model'};args=sys.argv;sys.argv=['audit',str(p)];exec(s,ns);sys.argv=args
 D,P,pose,draw,ptr=[ns[k] for k in ('D','P','pose','draw','ptr')];records={}
 for f in D['frames']:
  for k in ['RehearsalLeggings','Riviera','Jeans','Shorts']:
   if k not in P:continue
   body,trouser=pose('body',f),pose(k,f)
   for yaw in range(0,360,45):
    a=np.deg2rad(yaw);C=np.array([np.cos(a),0,-np.sin(a),0,1,0,np.sin(a),0,np.cos(a)],'f4')
    zd=[np.full((N,N),-1e9,'f4') for _ in range(2)]
    xyz=np.zeros((N,N,3),'f4');ids=np.zeros((N,N),'u1')
    for idx,view in enumerate((trouser,body)):
     for v,ref,t in view:draw(ptr(v),ptr(ref),ptr(t),len(t),ptr(C),ptr(zd[idx]),ptr(xyz),ptr(ids),N,N/.71,idx)
    x,y,z=xyz.transpose(2,0,1);region=(abs(x)<.125)&(y>.802)&(y<.93)
    # body actually in front by >0.75 mm; require garment also on this ray.
    gap=zd[1]-zd[0];bad=region&(zd[0]>-1e8)&(gap>.00075)
    c,n=label(bad);ar=np.bincount(c.ravel())[1:];m=max(ar,default=0);marks=[] if n==0 else xyz[c==1+ar.argmax()].mean(0).round(5).tolist()
    records.setdefault(k,[]).append({'tick':f['tick'],'yaw':yaw,'visible_px':int(bad.sum()),'peak':int(m),'xyz':marks})
 final={}
 for k,rec in records.items():
  final[k]={'views':len(rec),'peak':max(i['peak'] for i in rec),'over_12':sum(i['peak']>=12 for i in rec),'worst':sorted(rec,key=lambda i:-i['peak'])[:2]}
 d[p.name]=final;print(p.name,{k:(z['peak'],z['over_12']) for k,z in final.items()},flush=True)
(inp/'hip-coverage.json').write_text(json.dumps(d,indent=2))
