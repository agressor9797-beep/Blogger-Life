import sys,collections
from pathlib import Path
P=Path(__file__).resolve().parent.parent
sys.argv=['',str(P/'before')]
exec(open(P/'measure.py').read().split('out=[]')[0])
from repair_sleeves import sew
for k in ['Cloud','Haze','Rider','shirt']:
 print(k)
 rows={}
 for cap in J['captures']:
  if k not in sum(cap['items'].values(),[]):continue
  total=[0,0];ex=[0.,0.]
  for s in read(k,cap['body']):
   orig,m,n,uv,b,w,ix,e,l,sg,surf=s;nj,nw=sew(orig,b,w,meshes[k]['bones'],k);s2=list(s);s2[4]=nj;s2[5]=nw
   for i,v in enumerate([s,s2]):
    p=skin(k,v,cap);dl=norm(p[e[:,0]]-p[e[:,1]]);r=dl/l
    total[i]+=np.sum((r>2.5)&((dl-l)>.014));ex[i]=max(ex[i],float(r.max(initial=0)))
  rows[cap['body'],cap['phase'],cap['set']]=total+ex
 print('baseline worst',max(x[0] for x in rows.values()),'patched worst',max(x[1] for x in rows.values()),'max ratio before %.2f after %.2f'%(max(x[2] for x in rows.values()),max(x[3] for x in rows.values())),'sum',np.array(list(rows.values()))[:,:2].sum(0),flush=True)
