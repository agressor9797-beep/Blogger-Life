"""Rebuild packed optical detail from the original Kort maps (no mesh changes).
Usage: python tools/bake_one_optics.py /path/to/pristine-Kort/project project
PIL, scipy and numpy required for baking only; no new dependency for the game.
"""
from pathlib import Path
import sys
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from PIL import Image
base,out=map(Path,sys.argv[1:3])
def read(p):return np.asarray(Image.open(base/p).convert("RGB"),dtype=np.float32)/255.
def save(x,p):Image.fromarray(np.rint(np.clip(x,0,1)*255).astype('uint8')).save(out/p,optimize=True)
# Calibrate the court fabric's tangent-space normal. Mostly remove its noisy
# single-texel slopes, not the macro folds or broad stitched seams.
for garment in ('tennisdress','sunvisor','sportbra'):
 p='data/batch1/'+garment+'_normal.png'
 n=read(p)*2-1
 lf=gaussian_filter(n,sigma=(1.05,1.05,0),mode='nearest')
 n=.65*lf+.35*n
 n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),.001)
 save(n*.5+.5,p)
# Re-author pigment, slope and shaft variation in the hair UVs. Seed, flow
# and periodic boundaries are stable across repeat seams and all five styles.
p='data/studio/fiber_atlas.png'
old=read(p)[...,0];h,w=old.shape
Y,X=np.mgrid[:h,:w];u=X/w;v=Y/h
rng=np.random.default_rng(32691)
def field(band,warp,offset=0.):
 k=np.fft.rfftfreq(w); f=np.fft.rfft(rng.normal(size=w))*np.exp(-.5*(k*w/band)**2)
 f[0]=0.
 a=np.fft.irfft(f,n=w); a/=max(.001,np.std(a)); i=(u+warp+offset)*w
 ix=np.floor(i).astype(int); t=i-ix;t=t*t*(3-2*t)
 return a[ix%w]*(1-t)+a[(ix+1)%w]*t
warp=.008*np.sin(2*np.pi*(v+.16*np.sin(u*2*np.pi)))+.003*np.cos(2*np.pi*(v*2-u*2))
broad=field(12,warp*.65); bundles=field(49,warp); shafts=field(143,warp+.0015*np.sin(2*np.pi*(v*3+u*4)))
height=.055*broad+.062*bundles+.057*shafts
tone=.49+.125*np.tanh(1.0*broad)+.135*np.tanh(.89*bundles)+.088*np.tanh(.95*shafts)
tone=tone*.86+.14*old
slope=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*2.4
width=.52+.25*np.tanh(bundles*.62+shafts*.55)+.1*np.sin(2*np.pi*(v+warp*2))
save(np.stack((tone,.5+np.clip(slope,-.33,.33),width),axis=-1),p)
# Tileable microrelief for skin. Every tonal channel is antialiased at bake
# time, and never encoded as screen-space noise. Red/green store slope, blue
# the much broader patch-scale variation in local lipid coverage.
size=256; rng=np.random.default_rng(834)
hmap=np.zeros((size,size),float)
for _ in range(1150):
 x,y=rng.uniform(0,size,2);r=rng.uniform(.68,1.7)
 xx=np.arange(int(x)-5,int(x)+6); yy=np.arange(int(y)-5,int(y)+6);dx,dy=np.meshgrid(xx-x,yy-y)
 d=(dx*dx+dy*dy*1.38)/(r*r); shape=(-np.exp(-d*1.35)+.29*np.exp(-d*.47))*rng.uniform(.45,1.05)
 hmap[np.ix_(yy%size,xx%size)]+=shape
hmap=gaussian_filter(hmap,.58,mode='wrap')
slopex=(np.roll(hmap,1,axis=1)-np.roll(hmap,-1,axis=1))*.44
slopey=(np.roll(hmap,1,axis=0)-np.roll(hmap,-1,axis=0))*.44
b=gaussian_filter(rng.normal(size=(size,size)),8,mode='wrap');b=(b-b.mean())/(b.std()+1e-8)
save(np.stack((.5+slopex,.5+slopey,.5+.18*np.tanh(b)+.12*hmap),axis=2),'data/studio/dermal_detail.png')
