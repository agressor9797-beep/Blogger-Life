from data import *
a,b=parse(Path('new/one.glb'))
assert a['skins']==j['skins'] and a['nodes']==j['nodes'] and a['meshes']==j['meshes']
for m in a['meshes']:
 for p in m['primitives']:
  for k in [p['indices']]+[idx for name,idx in p['attributes'].items() if name not in ('POSITION','NORMAL')]+[i for target in p.get('targets',[]) for i in target.values()]:assert np.array_equal(attr(a,b,k),attr(j,buf,k))
  for k in ['POSITION','NORMAL']:assert np.isfinite(attr(a,b,p['attributes'][k])).all()
  if m['name']!='mesh1':continue
  t=attr(j,buf,p['indices']).reshape(-1,3)
  def cross(jj,bb):
   v=attr(jj,bb,p['attributes']['POSITION'])[t];return np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0])
  r,s=cross(j,buf),cross(a,b);print('inverted',np.sum((r*s).sum(1)<0),'new degenerate',np.sum((np.linalg.norm(r,axis=1)>0)&(np.linalg.norm(s,axis=1)==0)))
print('Skeleton, hierarchy, indices, UVs, weights, morph deltas: identical')
