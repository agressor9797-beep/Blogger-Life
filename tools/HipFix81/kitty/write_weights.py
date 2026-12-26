"""Lossless GLB skin weight edit: preserve all authored geometry, UV, textures, morphs, skeleton."""
import json,struct,hashlib,sys,numpy as np
from pathlib import Path
import adjust
a=Path(sys.argv[1]);o=Path(sys.argv[2]);binary=bytearray(a.read_bytes())
h=struct.unpack_from('<I',binary,12)[0];doc=json.loads(binary[20:20+h]);data=28+h
rig=doc['skins'][0];names=[doc['nodes'][n]['name'] for n in rig['joints']]
L,R,H=[names.index(n) for n in ('Thigh.L','Thigh.R','Hips')]
def acc(k):
 ac=doc['accessors'][k];v=doc['bufferViews'][ac['bufferView']];dt=np.dtype({5121:'<u1',5123:'<u2',5125:'<u4',5126:'<f4'}[ac['componentType']]);n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[ac['type']]
 return np.ndarray((ac['count'],n),dt,buffer=binary,offset=data+v.get('byteOffset',0)+ac.get('byteOffset',0),strides=(v.get('byteStride',n*dt.itemsize),dt.itemsize))
changed=0
for m in doc['meshes']:
 for t in m['primitives']:
  at=t['attributes'];p=acc(at['POSITION']);j=acc(at['JOINTS_0']);wt=acc(at['WEIGHTS_0'])
  w=np.zeros((len(p),len(names)));np.add.at(w,(np.broadcast_to(np.arange(len(p))[:,None],j.shape),j),wt)
  w2=adjust.field(p,w,L,R,H);mask=np.abs(w2-w).sum(1)>1.e-6;ids=np.where(mask)[0];changed+=len(ids)
  js=np.argsort(-w2[ids],axis=1,kind='stable')[:,:4];ws=np.take_along_axis(w2[ids],js,axis=1)
  assert np.min(ws.sum(1),initial=1)>.9997,'Too many influences required'
  ws/=ws.sum(1)[:,None];js[ws<.0000001]=0;wt[ids]=ws;j[ids]=js
o.write_bytes(binary)
print('Lossless mesh patch:',changed,'vertices,',len(binary),'bytes; SHA',hashlib.sha256(binary).hexdigest())
