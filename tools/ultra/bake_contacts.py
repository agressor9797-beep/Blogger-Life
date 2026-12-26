"""Bake #73 static floor functions in room metres, without moving actor/clock."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
W,H=512,320
X0,DX,Z0,DZ=-5.5,11.,-3.,8.
OUTPUT=Path(__file__).resolve().parents[2]/"project/data/ultra/static_floor.png"
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0.,1.);return t*t*(3.-2.*t)
def analytic(x,z):
 def co(cx,cz,ex,ez):
  dx=np.maximum(abs(x-cx)-ex,0.);dz=np.maximum(abs(z-cz)-ez,0.)
  return np.exp(-48.*(dx*dx+dz*dz))
 occ=.28*co(-3.39,-.80,.54,.94)+.2*(.7*co(-.2,-1.80,.60,.15)+.9*co(1.87,-1.85,1.33,.33)+.9*co(4.35,2.37,.28,.65)+.7*co(3.,1.10,.30,.17))
 partition=(1.-smooth(.02,.38,abs(x+1.42)))*(1.-smooth(2.21,2.56,z))*(1.-smooth(-.30,-.10,z)+smooth(1.20,1.40,z))
 outer=np.minimum.reduce([4.79-abs(x),z+2.20,4.03-z]);wall=(.80+.20*smooth(0.,.45,outer))*(1.-.12*partition)
 sun=((1.-smooth(.60,1.01,abs(x+.36-(z+2.19)*.36)))+(1.-smooth(.65,1.10,abs(x+3.37-(z+2.19)*.36))))*smooth(-2.20,-1.71,z)*(1.-smooth(-.45,1.75,z))
 return np.stack((occ,wall,sun),axis=-1)
def bake():
 x,z=np.meshgrid(X0+(np.arange(W)+.5)*DX/W,Z0+(np.arange(H)+.5)*DZ/H);v=analytic(x,z)
 v=np.dstack((v[:,:,0]/.40,(v[:,:,1]-.65)/.35,v[:,:,2]));assert v.min()>=-.00001 and v.max()<=1.00001
 OUTPUT.parent.mkdir(parents=True,exist_ok=True);Image.fromarray(np.rint(v*255).astype('uint8')).save(OUTPUT,optimize=True)
def check():
 rng=np.random.default_rng(173);x=rng.uniform(-5.3,5.3,180000);z=rng.uniform(-2.8,4.8,len(x))
 ref=analytic(x,z);xx=(x-X0)*W/DX-.5;zz=(z-Z0)*H/DZ-.5
 i,j=xx.astype(int),zz.astype(int);u,v=(xx-i)[:,None],(zz-j)[:,None];pix=np.asarray(Image.open(OUTPUT))/255.
 b=(pix[j,i]*(1-u)+pix[j,i+1]*u)*(1-v)+(pix[j+1,i]*(1-u)+pix[j+1,i+1]*u)*v
 got=b*np.array([.40,.35,1.])+np.array([0.,.65,0.]);moving=rng.uniform(0.,.27,len(x))
 def bright(a):return (1.-np.minimum(.47,a[:,0]+moving))*a[:,1]*(1.+.1*a[:,2])
 err=abs(bright(got)-bright(ref));print("samples",len(x),"max abs linear multiplier error",err.max(),"p99",np.quantile(err,.99),"mean",err.mean());assert err.max()<.004 and np.quantile(err,.99)<.0017
if __name__=="__main__":
 if "--check" not in sys.argv:bake()
 check()

