"""One 80 -> proof/81; edit ONLY JOINTS_0 and WEIGHTS_0 of the first surface of the node named body.
Works also after an independent shorts patch in the same GLB; rejects repeated or foreign body inputs.
python apply_body.py <input-one.glb> <output-one.glb> [--report FILE] [--diff FILE]
"""
import argparse,json,struct,hashlib
from pathlib import Path
import numpy as np
from hip_field import change
def digest(b):return hashlib.sha256(b).hexdigest()
T={'VEC3':3,'VEC4':4,'SCALAR':1,'VEC2':2}
DT={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}
def run(inp,dst,report=None,diff=None):
 blob=bytearray(inp.read_bytes());old=bytes(blob);n=int.from_bytes(blob[12:16],'little');j=json.loads(blob[20:20+n]);start=28+n
 node=next(o for o in j['nodes'] if o.get('name')=='body');pr=j['meshes'][node['mesh']]['primitives'][0];sk=j['skins'][node['skin']];names=[j['nodes'][i]['name'] for i in sk['joints']]
 def arr(i):
  a=j['accessors'][i];b=j['bufferViews'][a['bufferView']];off=start+b.get('byteOffset',0)+a.get('byteOffset',0);dt=np.dtype(DT[a['componentType']]);dim=T[a['type']];assert b.get('byteStride',dim*dt.itemsize)==dim*dt.itemsize and not 'sparse' in a
  return np.ndarray((a['count'],dim),dtype=dt,buffer=blob,offset=off),off
 R,_=arr(pr['attributes']['POSITION']);J,jo=arr(pr['attributes']['JOINTS_0']);W,wo=arr(pr['attributes']['WEIGHTS_0'])
 channels=[names.index(b) for b in ('Hips','Thigh.L','Thigh.R')];can=digest(R.tobytes()+J.tobytes()+W.tobytes())
 # This stamp checks only original body data, not shorts or packaging: different source areas may safely compose atomically.
 expected='d6dc6fe0dfeb138faa524eaa533cb1bd3b4667af2cc10be401ae1a1cb00161e5'
 if can!=expected:raise ValueError('Different body bind data or already repaired: '+can)
 dense=np.zeros((len(R),len(names)));num=np.arange(len(R));wo0=W.copy();jo0=J.copy()
 for k in range(W.shape[1]):np.add.at(dense,(num,J[:,k]),W[:,k])
 old_w=dense[:,channels].copy();new=change(R.astype(float),*old_w.T)
 assert np.abs(new.sum(1)-old_w.sum(1)).max()<1e-10
 act=np.where(np.max(np.abs(new-old_w),axis=1)>1e-7)[0]
 assert len(act)>0 and max(abs(R[act,0]))<=.115 and R[act,1].min()>=.670 and R[act,1].max()<=1.005
 dense[:,channels]=np.maximum(new,0)
 for i in act:
  ws=dense[i];ix=np.flatnonzero(ws>1.e-9)
  if len(ix)>4:raise ValueError(('too many bones',i,len(ix),[(names[x],float(ws[x])) for x in ix]))
  # Keep original other weights untouched (only renumber the slots). No numerical threshold removes meaningful weight.
  ordered=sorted(ix,key=lambda x:(-ws[x],x));J[i]=0;W[i]=0
  for k,x in enumerate(ordered):J[i,k]=x;W[i,k]=ws[x]
 outbad=np.asarray([int(len(set(row[w>0]))) for row,w in zip(J,W)])
 assert max(outbad)<=4 and np.isfinite(W).all() and np.abs(W.sum(1)-wo0.sum(1)).max()<2.e-6
 # Full binary check independently of the write code, including original glTF JSON, indices, animated skeleton, materials, UV and skin inverse-bind matrices.
 verify=bytearray(blob);verify[jo:jo+J.nbytes]=jo0.tobytes();verify[wo:wo+W.nbytes]=wo0.tobytes();assert verify==old
 h_new=digest(blob);dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(blob)
 if diff:np.savez_compressed(diff,source_body_rest_weights_sha256=can,rows=act.astype('<i4'),joints=J[act],weights=W[act])
 facts=dict(node='body',primitive=0,eligible={'jointNames':[names[k] for k in channels],'jointIds':channels,'width_m':.115,'hipFloor':.30,'fadeInY_m':[.670,.835],'fadeOutY_m':[.925,1.005]},vertices=len(R),changed_weight_rows=len(act),actual_changed_bytes=sum(a!=b for a,b in zip(old,blob)),joints_byte_range=[jo,jo+J.nbytes],weights_byte_range=[wo,wo+W.nbytes],unchanged_all_other_glb_bytes=True,body_rest_joint_weight_fingerprint=can,original_sha256=digest(old),patched_sha256=h_new)
 if report:report.write_text(json.dumps(facts,indent=2)+'\n')
 print(json.dumps(facts))
if __name__=='__main__':
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('input',type=Path);p.add_argument('output',type=Path);p.add_argument('--report',type=Path);p.add_argument('--diff',type=Path);a=p.parse_args()
 assert a.output.resolve()!=a.input.resolve();run(a.input,a.output,a.report,a.diff)
