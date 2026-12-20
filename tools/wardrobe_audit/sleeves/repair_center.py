"""Blend the split median skirt pleat and short inseam, retaining the authored
total combined thigh influence, hip/other bone weights, cutouts and material slots.
Apply *after* the source mesh hem/cap repair; only skin attributes are changed.
"""
from pathlib import Path
import sys,numpy as np
import repair_sleeves as common
def sew(orig,b,w,names,key):
 x,y,z=orig.T
 weights=np.zeros((len(x),len(names)),np.float32);np.add.at(weights,(np.arange(len(x))[:,None],b),w)
 a=names.index('Thigh.L');bix=names.index('Thigh.R');full=weights[:,a]+weights[:,bix]
 if key=='Muse':
  hips=names.index('Hips')
  zone=(1-common.smooth(.958,1.00,y))
  region=full+weights[:,hips]
  h=common.smooth(.786,1.004,y)
  full=full*(1-zone)+region*(1-h)*zone
  weights[:,hips]=weights[:,hips]*(1-zone)+region*h*zone
  oldsum=weights[:,a]+weights[:,bix]
  frac=np.divide(weights[:,a],oldsum,out=np.full_like(oldsum,.5),where=oldsum>.0001)
  weights[:,a]=full*frac;weights[:,bix]=full*(1-frac)
 # Kilt/dress pleats can bridge the mid-line more broadly than separate shorts legs.
 width=.092 if key=='Muse' else .060
 u=common.smooth(-width,width,x)
 inner=1-common.smooth(width*.85,width*1.30,abs(x))
 weights[:,a]=weights[:,a]*(1-inner)+full*u*inner
 weights[:,bix]=weights[:,bix]*(1-inner)+full*(1-u)*inner
 js=np.argsort(-weights,axis=1,kind='stable')[:,:4];ws=np.take_along_axis(weights,js,axis=1)
 return js,ws/ws.sum(1)[:,None]
if __name__=='__main__':
 src,dest=map(Path,sys.argv[1:3]);dest.mkdir(exist_ok=True,parents=True)
 common.sew=sew
 for nm,allowed in [('kit',['Muse']),('one',['shorts'])]:common.patch(src/(nm+'.glb'),dest/(nm+'.glb'),allowed)
