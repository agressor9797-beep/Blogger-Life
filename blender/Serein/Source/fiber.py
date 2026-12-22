import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d
rng=np.random.default_rng(42)
y,x=np.mgrid[:1024,:1024]/1024.
a=np.zeros_like(x)
for s,c in [(.6,.135),(2,.087),(7,.082),(17,.05)]:
 v=gaussian_filter1d(rng.standard_normal(1024),s,mode='wrap');v/=v.std()
 pos=(x+.002*np.sin(7*y+25*x)+.0011*np.cos(18*y-48*x)+.00065*np.sin(41*y+65*x))*1024
 a+=np.interp(pos,np.arange(1024),v,period=1024)*c
bump=np.gradient(a,axis=1)
Image.fromarray(np.uint8(255*np.clip(np.stack([.68+a,.5+1.6*bump,.51+a*.95],2),0,1))).save('out/Game/data/studio/Filaments.png')
