#!/usr/bin/env python3
"""Bake the approved One lumbar/thoracic shape into #61 body coordinates only.
Run: python tools/back_relief62.py path/to/pristine-61-one.glb project/data/one.glb
Reference master: One-Back-Atelier.blend 8903b9f8b6fa4e37f7889249e1eb9a52bbd3967da9fc82526643ca6320e4a589
Assets, bone names, rig, face shapes, UV layers & saves are untouched. Requires numpy.
"""
import argparse, hashlib, json, struct
from pathlib import Path
import numpy as np
EXPECTED = '77b690efec531c94d09ea1f8e1e1dc5a8d98290d6288ad5307f13bf0a6ab5d67'
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1)
 return t**3*(10+t*(-15+6*t))
def bell(q):return np.exp(-q*q)
def displacement(p,deadband=False):
 # Blender (x,back,up) = glTF (x,-z,y). Positive glTF z moves the recessed
 # midline inward. Exact authored field. Slightly convex banks only in low back.
 x,up,front=p.T
 back=-front
 w=smooth(.896,.97,up)*(1-smooth(1.31,1.413,up))*smooth(.016,.039,back)*(1-smooth(.058,.078,abs(x)))
 centre=.001+.00065*np.sin(11.9*(up-.98))
 u=x-centre
 lumbar=bell((up-1.071)/.092)
 thoracic=bell((up-1.216)/.121)
 width=.0157+.0026*lumbar+.0018*smooth(1.19,1.36,up)
 channel=(.0036+.0030*lumbar+.00065*thoracic)*bell(u/width)
 flanks=.00070*(.43+.57*lumbar)*(bell((u-.031)/.019)+bell((u+.031)/.019))
 dz=w*(channel-flanks)
 if deadband:dz[np.abs(dz)<.000003]=0
 return dz
def access(binary,g,off,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 assert not a.get('sparse') and not v.get('byteStride')
 dims={'VEC3':3,'SCALAR':1}[a['type']]
 dt={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]
 return np.frombuffer(binary,dtype=dt,count=a['count']*dims,offset=off+a.get('byteOffset',0)+v.get('byteOffset',0)).reshape(-1,dims)
def bake(src,output):
 raw=Path(src).read_bytes();assert hashlib.sha256(raw).hexdigest()==EXPECTED,'Apply only to version 61 baseline (not cumulatively).'
 dst=bytearray(raw)
 jlen,magic=struct.unpack_from('<I4s',raw,12);assert magic==b'JSON'
 g=json.loads(raw[20:20+jlen]);off=28+jlen
 node=next(n for n in g['nodes'] if n['name']=='body')
 pr=g['meshes'][node['mesh']]['primitives'][0];attrs=pr['attributes']
 assert (attrs['POSITION'],attrs['NORMAL'])==(0,1) and 'TANGENT' not in attrs
 vert=access(dst,g,off,attrs['POSITION']);norm=access(dst,g,off,attrs['NORMAL'])
 old=vert.astype(float);p0=old.copy();n0=norm.astype(float)
 disp=displacement(old,True);which=disp!=0
 vert[which,2]=(old[which,2]+disp[which]).astype('<f4')
 # Transport the authored split shading normals using inverse-transpose of the
 # deformation gradient: J is identity apart from the last row. Tangent basis
 # is generated at Godot import, so the existing normal-map UV orientation stays intact.
 pp=old[which];n0m=n0[which]; step=.00001
 grad=np.stack([(displacement(pp+v*step)-displacement(pp-v*step))/(2*step) for v in np.eye(3)],axis=1)
 nz=n0m[:,2]/(1+grad[:,2]);nn=np.column_stack([n0m[:,0]-grad[:,0]*nz,n0m[:,1]-grad[:,1]*nz,nz])
 norm[which]=nn/np.linalg.norm(nn,axis=1)[:,None]
 assert np.all(1+grad[:,2]>.5)
 tri=access(dst,g,off,pr['indices']).reshape(-1,3)
 def facenorm(P):
  a,b,c=P[tri].transpose((1,0,2));return np.cross(b-a,c-a)
 a=facenorm(p0);b=facenorm(vert.astype(float));valid=np.linalg.norm(a,axis=1)>1.e-10
 dots=np.sum(a[valid]*b[valid],axis=1)/(np.linalg.norm(a[valid],axis=1)*np.linalg.norm(b[valid],axis=1))
 assert dots.min()>.7,'Face normal reversed or severe shear'
 ac=g['accessors'][attrs['POSITION']]
 assert np.array_equal(vert.min(0),ac['min']) and np.array_equal(vert.max(0),ac['max'])
 assert which.sum()==1058 and np.max(disp)>.0066 and np.max(disp)<.0067
 assert np.max(abs(np.linalg.norm(norm,axis=1)-1))<.001
 assert np.array_equal(vert[~which],old[~which]) and np.array_equal(norm[~which],n0[~which])
 out=Path(output);out.parent.mkdir(parents=True,exist_ok=True)
 out.write_bytes(dst)
 print(json.dumps({'body_positions_changed':int(which.sum()),'peak_inward_mm':round(disp.max()*1000,4),'peak_outward_mm':round(-disp.min()*1000,4),'triangles_with_flipped_normals':int((dots<=0).sum()),'min_face_normal_cosine':round(dots.min(),5),'file_size':len(dst),'result_sha256':hashlib.sha256(dst).hexdigest()},indent=2))
if __name__=='__main__':
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('source');p.add_argument('destination');args=p.parse_args();bake(args.source,args.destination)
