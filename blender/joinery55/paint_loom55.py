"""Original 512-square woven wool map for one 2.42 x 1.56 m sunset kilim.
Colours are sRGB; warp/weft, abrash bands and octagonal rosettes mip away in motion."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageFilter
p=Path(__file__).resolve().parents[2]/'project/data/sunset55/kilim55.png'
N=512
y,x=np.mgrid[0:N,0:N].astype(float); u=(x+.5)/N; v=(y+.5)/N
xx=(u-.5)*2.42; yy=(v-.5)*1.56
rng=np.random.default_rng(55013)
def color(c):return np.array(c,dtype=float)
def noise(n,m):
 a=rng.integers(0,255,(n,m),dtype='uint8')
 return np.asarray(Image.fromarray(a).resize((N,N),Image.Resampling.BICUBIC)).astype(float)/255.-.5
dist=np.minimum(1.21-abs(xx),.78-abs(yy))
jade=color((47,89,82)); lapis=color((39,76,71)); ochre=color((216,174,103));bone=color((229,198,147)); silk=color((145,164,126))
base=np.zeros((N,N,3))+jade
def band(a,b,c):
 base[(dist>a)&(dist<b)]=c
band(0,.012,lapis);band(.012,.018,bone);band(.018,.026,lapis);band(.026,.044,ochre)
band(.047,.054,silk);band(.056,.095,lapis);band(.102,.118,ochre);band(.121,.126,bone)
# Complementary, hand-knotted little lozenges along all four narrow guards.
along=np.where(1.21-abs(xx) < .78-abs(yy),yy,xx)
d=np.abs((along+.029)%.060-.030)*.68+abs(dist-.076)
base[d<.009]=ochre;base[d<.0034]=bone
# Keep the quiet green field. Double-outline diamonds at generous intervals; stepped
# edges and small quadrants read like woven yarn, not printed clip-art.
qx=np.round(xx/.006)*.006;qy=np.round(yy/.006)*.006
for cx in (-.77,0,.77):
 for cy in (-.34,.34):
  X=abs(qx-cx);Y=abs(qy-cy);D=X+Y*.97;extent=min(1.,.98+cx*.01)
  main=D<.140*extent
  base[main]=ochre;base[D<.119*extent]=lapis;base[D<.107*extent]=jade
  base[(D<.026)&(D>.011)]=silk
  # The individual four-armed offshoots give the object a recognisable hand.
  for s,t in [(1,0),(-1,0),(0,1),(0,-1)]:
   R=abs(qx-cx-s*.167)+abs(qy-cy-t*.167);base[R<.014]=ochre
# Teal/light warp slubs; minute variation breaks dead flat wide colour areas. No runtime noise or transparency.
W=noise(16,6)*.082+noise(156,3)*.080+noise(40,40)*.037+noise(256,128)*.042
fiber=np.sin(x*np.pi*.95+y*.16)*.031+np.cos(y*np.pi*.93-x*.06)*.037
base=(base*(1+W[:,:,None]+fiber[:,:,None])+noise(124,155)[:,:,None]*3).clip(0,255).astype('uint8')
Image.fromarray(base).save(p,optimize=True)
