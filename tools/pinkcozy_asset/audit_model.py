"""Audit latest One rig/geometry used by the approved garment against its offline fitting model.
Usage: python audit_model.py <Couture input project> <shipping project> <report.json>.
Reads only mesh arrays & fitting scripts; does not modify models. Requires NumPy.
"""
from pathlib import Path
import numpy as np,sys,json,struct,hashlib
old,new,out=map(Path,sys.argv[1:4]); sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
def load(path):
 p=path.read_bytes();n=struct.unpack_from('<I',p,12)[0];g=json.loads(p[20:20+n]);b=p[28+n:]
 def access(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];k={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1,'MAT4':16}[a['type']];dt=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
  return np.ndarray((a['count'],k),dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
 return g,access
po=old/'data/one.glb';pn=new/'data/one.glb';g,a=load(po);h,b=load(pn)
report={'base_glb_sha256':sha(pn),'prototype_rig_source_sha256':sha(po),'nodes_identical':g['nodes']==h['nodes'],'joints_order_identical':g['skins'][0]['joints']==h['skins'][0]['joints'],'joint_count':len(h['skins'][0]['joints']),'inverse_binds_equal':np.array_equal(a(g['skins'][0]['inverseBindMatrices']),b(h['skins'][0]['inverseBindMatrices'])),'geometry':[]}
assert report['nodes_identical'] and report['joints_order_identical'] and report['inverse_binds_equal']
for mi,(m,n) in enumerate(zip(g['meshes'],h['meshes'])):
 for si,(s,t)in enumerate(zip(m['primitives'],n['primitives'])):
  x=a(s['attributes']['POSITION']);y=b(t['attributes']['POSITION']);d=np.linalg.norm(x.astype(float)-y,axis=1)*1000
  r={'mesh':m['name'],'surface':si,'vertices':len(x),'same_indices':np.array_equal(a(s['indices']),b(t['indices'])),'same_skin':all(np.array_equal(a(s['attributes'][k]),b(t['attributes'][k])) for k in ('JOINTS_0','WEIGHTS_0')),'position_max_delta_mm':round(float(d.max()),4)}
  assert r['same_indices'] and r['same_skin']
  if m['name']=='mesh1':
   r['max_delta_mm_by_bind_y']={k:round(float(d[(x[:,1]>=zmin)&(x[:,1]<zmax)].max(initial=0)),4) for k,(zmin,zmax) in {'below_hem':(0,.757),'hem_to_hip':(.757,.97),'waist_chest':(.97,1.235),'upper_and_arms':(1.235,1.46),'face_and_top':(1.46,2.)}.items()}
  if s.get('targets'):
   names=m['extras']['targetNames'];assert names==n['extras']['targetNames']; r['expression_names']=names
   r['per_target_position_delta_mm_max']={k:round(float(np.linalg.norm(a(ta['POSITION'])-b(tb['POSITION']),axis=1).max()*1000),4) for k,ta,tb in zip(names,s['targets'],t['targets'])}
  report['geometry'].append(r)
op=old/'data/feet.json';npth=new/'data/feet.json';report['feet_originals']=[]
for x,y in zip(json.loads(op.read_bytes()),json.loads(npth.read_bytes())):
 p,q=np.asarray(x[2]),np.asarray(y[2]);d=np.linalg.norm(p[:,:3]-q[:,:3],axis=1);hi=p[:,1]>=121.
 report['feet_originals'].append({'side':x[0],'nail':bool(x[1]),'vertices':len(p),'triangles_same':x[3]==y[3],'ankle_count':int(hi.sum()),'ankle_position_max_delta_mm':round(float(d[hi].max(initial=0)),6),'ankle_normal_max_delta':round(float(np.abs(p[hi,3:]-q[hi,3:]).max(initial=0)),7),'whole_section_position_max_delta_mm':round(float(d.max()),5)})
report['same_contract_files']={n:sha(old/n)==sha(new/n) for n in ('feet.gd','morphs.gd','data/kit.glb','data/sole_support732.json','data/sole_profiles.json')}
report['shipping_feet_source']=sha(npth);out.write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
