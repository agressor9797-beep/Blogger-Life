"""Small, smooth rear pattern allowance on the joined legging panels, in glTF unit metres.
Use the approved, unmodified #62 game export as input; no body/UVs or other garment touched.
usage: python gusset.py input62.glb output63.glb
"""
import sys,struct,json,hashlib
import numpy as np
from pathlib import Path
def ramp(u):
 u=np.clip(u,0.,1.);return u*u*(3.-2.*u)
def delta(p):
 x,y,z = p.T
 # An actual sewn gusset bridges the groove instead of penetrating the other moving thigh.
 # Only the back medial pattern is lifted: 23 mm at the crotch, 18 mm at the upper seam.
 across=ramp((.068-np.abs(x))/.052);height=ramp((y-.81)/.052)*ramp((.968-y)/.059)
 back=ramp((-.033-z)/.04)
 allowance=.0213+.0040*np.exp(-((y-.867)/.018)**2)
 return -allowance*across*height*back
def patch(src,dst):
 raw=bytearray(Path(src).read_bytes());jslen=struct.unpack_from('<I',raw,12)[0];doc=json.loads(raw[20:20+jslen]);offset=20+jslen+8
 if hashlib.sha256(raw).hexdigest()!='d9e71ecf028c19f4b87f88eea54ca2567e0a3f358f887a2070fe425e42e55108':raise ValueError('This corrective expects the original #62 wardrobe export.')
 mesh=next(m for m in doc['meshes'] if m['name']=='RehearsalLeggings');attrs=mesh['primitives'][0]['attributes']
 def arr(attr,n,dtype='<f4'):
  a=doc['accessors'][attrs[attr]];b=doc['bufferViews'][a['bufferView']];return np.ndarray((a['count'],n),dtype=dtype,buffer=raw,offset=offset+b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',np.dtype(dtype).itemsize*n),np.dtype(dtype).itemsize))
 p=arr('POSITION',3);n=arr('NORMAL',3);t=arr('TANGENT',4);disp=delta(p);mask=disp!=0
 # Analytical surface-frame warp (normal inverse-transpose; tangent forward).
 grad=np.column_stack([(delta(p+np.eye(3)[i]*.00003)-delta(p-np.eye(3)[i]*.00003))/.00006 for i in range(3)])
 target_n=n[mask].copy();nz=target_n[:,2]/(1.+grad[mask,2]);target_n[:,:2]-=grad[mask,:2]*nz[:,None];target_n[:,2]=nz
 n[mask]=target_n/np.linalg.norm(target_n,axis=1)[:,None]
 target_t=t[mask,:3].copy();target_t[:,2]+=(target_t*grad[mask]).sum(axis=1);t[mask,:3]=target_t/np.linalg.norm(target_t,axis=1)[:,None]
 # Keep thigh drape: add at most twelve percent Hips only inside the rear reinforcement.
 joints=arr('JOINTS_0',4,'u1');weights=arr('WEIGHTS_0',4)
 pelvis=next(i for i,k in enumerate(doc['skins'][0]['joints']) if doc['nodes'][k]['name']=='Hips')
 strength=.12*ramp((.057-np.abs(p[:,0]))/.039)*ramp((p[:,1]-.811)/.046)*ramp((.969-p[:,1])/.058)*ramp((-.032-p[:,2])/.043)
 for i in np.flatnonzero(strength>1e-5):
  kpair={int(k):float(w)*(1-strength[i]) for k,w in zip(joints[i],weights[i]) if w>0}
  kpair[pelvis]=kpair.get(pelvis,0.)+strength[i]
  pairs=sorted(kpair.items(),key=lambda z:-z[1])[:4];total=sum(w for _,w in pairs);joints[i]=0;weights[i]=0
  for ix,(b,wb) in enumerate(pairs):joints[i,ix]=b;weights[i,ix]=wb/total
 p[:,2]+=disp
 ac=doc['accessors'][attrs['POSITION']];ac['min']=p.min(0).tolist();ac['max']=p.max(0).tolist()
 js=json.dumps(doc,separators=(',',':'),ensure_ascii=False).encode();js+=b' '*(-len(js)%4);binchunk=bytes(raw[offset-8:])
 out=struct.pack('<4sII',b'glTF',2,20+len(js)+len(binchunk))+struct.pack('<I4s',len(js),b'JSON')+js+binchunk
 Path(dst).write_bytes(out)
 print({'corrected_export_vertices':int(mask.sum()),'peak_mm':round(float(-disp.min()*1000),3),'triangles_added':0})
if __name__=='__main__':patch(*sys.argv[1:])
