"""Sew continuous armhole, collar and sleeve binds on four existing garments.
Only JOINTS_0/WEIGHTS_0 byte spans on named clothing nodes change.
No body, pivots, scene, material, GLB metadata, other mesh or texture is touched.
Use: python repair_sleeves.py input/project/data output/dir
"""
import json,struct,sys
from pathlib import Path
import numpy as np
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def sew(orig,b,w,names,key):
 # Replace hard nearest-surface bone assignments across the armpit with a continuous
 # armhole from clavicle to sleeve cap (same weights across sewn panel boundaries).
 x=abs(orig[:,0]);y=orig[:,1];z=orig[:,2];side=orig[:,0]>=0;N=len(x)
 old=np.zeros((N,len(names)),np.float32);np.add.at(old,(np.arange(N)[:,None],b),w)
 target=np.zeros_like(old)
 shoulder=smooth(.110,.216,x)
 arm=smooth(.126,.247,x)
 lower=smooth(.337,.456,x)
 elbow=2*lower*(1-lower)
 for sideval,sfx in [(True,'.L'),(False,'.R')]:
  mask=(side==sideval).astype(float)
  target[:,names.index('Shoulder'+sfx)]=mask*(1-arm)*shoulder*.80
  target[:,names.index('UpperArm'+sfx)]=mask*arm*(1-lower)*(1-elbow)
  target[:,names.index('LowerArm'+sfx)]=mask*arm*lower*(1-elbow)
  target[:,names.index('Elbow'+sfx)]=mask*arm*elbow
 target[:,names.index('Chest')]=1-target.sum(1)
 # Neckline/collar belongs on the thorax, not One's jaw/cheek.
 blend=smooth(1.125,1.246,y)*(1-smooth(.484,.542,x))
 trunk=np.zeros_like(old)
 hc=1-smooth(1.033,1.133,y)
 cc=smooth(1.100,1.216,y)
 trunk[:,names.index('Hips')]=hc
 trunk[:,names.index('Chest')]=(1-hc)*cc
 trunk[:,names.index('Spine')]=(1-hc)*(1-cc)
 lower_mix=(1-smooth(1.172,1.227,y))*(1-smooth(.184,.209,x))
 old=(1-lower_mix[:,None])*old+lower_mix[:,None]*trunk
 weight=(1-blend[:,None])*old+blend[:,None]*target
 js=np.argsort(-weight,axis=1,kind='stable')[:,:4];weights=np.take_along_axis(weight,js,axis=1);weights/=weights.sum(1)[:,None]
 return js,weights
def patch(path,out,allowed):
 buf=bytearray(path.read_bytes());jlen=struct.unpack_from('<I',buf,12)[0];j=json.loads(buf[20:20+jlen]);start=28+jlen
 def access(i):
  acc=j['accessors'][i];view=j['bufferViews'][acc['bufferView']]
  typ=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[acc['componentType']]);dim={'VEC3':3,'VEC4':4}[acc['type']]
  return np.ndarray((acc['count'],dim),typ,buffer=buf,offset=start+view.get('byteOffset',0)+acc.get('byteOffset',0),strides=(view.get('byteStride',typ.itemsize*dim),typ.itemsize))
 for node in j['nodes']:
  nm=node.get('name'); 
  if nm not in allowed:continue
  names=[j['nodes'][id]['name'] for id in j['skins'][node['skin']]['joints']];count=0
  for p in j['meshes'][node['mesh']]['primitives']:
   attr=p['attributes'];pos=access(attr['POSITION']);js=access(attr['JOINTS_0']);ws=access(attr['WEIGHTS_0']);nj,nw=sew(pos,js,ws,names,nm);count+=len(js);js[:]=nj;ws[:]=nw
  print(nm,count)
 out.write_bytes(buf)
if __name__=='__main__':
 src,dest=map(Path,sys.argv[1:3]);dest.mkdir(exist_ok=True,parents=True)
 for nm,allowed in [('kit',['Cloud','Haze','Rider']),('one',['shirt'])]:patch(src/(nm+'.glb'),dest/(nm+'.glb'),allowed)
