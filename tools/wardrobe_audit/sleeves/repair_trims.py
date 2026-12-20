"""Optional authored weight repairs for existing trouser seat, belt tail and high-top collar."""
from pathlib import Path
import sys,numpy as np
import repair_sleeves as common
def sew(orig,b,w,names,key):
 x,y,z=orig.T;weights=np.zeros((len(x),len(names)),np.float32);np.add.at(weights,(np.arange(len(x))[:,None],b),w)
 if key=='Court':
  for side in ['.L','.R']:
   sh=names.index('Shin'+side);foot=names.index('Foot'+side);full=weights[:,sh]+weights[:,foot];new=common.smooth(.077,.186,y)
   weights[:,sh]=full*new;weights[:,foot]=full*(1-new)
 else:
  hl=names.index('Hips');l=names.index('Thigh.L');r=names.index('Thigh.R')
  total=weights[:,hl]+weights[:,l]+weights[:,r];leg=weights[:,l]+weights[:,r];old=np.divide(weights[:,l],leg,out=np.full_like(leg,.5),where=leg>.0001)
  # Only the pelvis-to-thigh transition associated with seat/trim. Never cross-bind
  # two separate legs below the crotch or alter ankle/foot weights or trouser hem.
  band=common.smooth(.738,.804,y)*(1-common.smooth(.991,1.030,y))
  hip=common.smooth(.748,1.045,y);side=common.smooth(-.060,.060,x)
  weights[:,hl]=(1-band)*weights[:,hl]+band*hip*total
  weights[:,l]=(1-band)*weights[:,l]+band*(1-hip)*total*side
  weights[:,r]=(1-band)*weights[:,r]+band*(1-hip)*total*(1-side)
 js=np.argsort(-weights,axis=1,kind='stable')[:,:4];ws=np.take_along_axis(weights,js,axis=1);return js,ws/ws.sum(1)[:,None]
if __name__=='__main__':
 src,dest=map(Path,sys.argv[1:3]);dest.mkdir(exist_ok=True,parents=True)
 common.sew=sew;common.patch(src/'kit.glb',dest/'kit.glb',['Court','Riviera','Jeans','Jade'])
