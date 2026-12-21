"""Original hand-directed facades and layered sunset clouds. Deterministic Pillow/NumPy.
No external images or samples. Run with project root as cwd (Candidate, not project)."""
from PIL import Image,ImageDraw,ImageFilter
import numpy as np, math, random
from pathlib import Path
OUT=Path('project/data/sunset_city54'); OUT.mkdir(parents=True,exist_ok=True)
rng=random.Random(540367)
# Sixteen atlas tiles, including a dedicated roof/moulding tile. One read for facade+windows.
S=192;T=4;atlas=Image.new('RGB',(S*T,S*T)); facades=['#cda99d','#d5b9ab','#ba9eae','#e1b5a0','#b1a2b3','#c29d92','#d1b3ac','#c3abb5','#d0a6a4','#bda8ad','#d5bba9','#c9a7a0','#c8aeaa','#c9a39d','#bda6ae']
def rgb(h):return tuple(bytes.fromhex(h[1:]))
def col(a,d=0):return tuple(max(0,min(255,round(v+d))) for v in a)
for i in range(16):
 c=rgb(facades[i%15]); im=Image.new('RGB',(S,S),c); d=ImageDraw.Draw(im)
 if i<15:
  rows=[7,8,7,9,7][i%5]; cols=[4,5,4,6,5][i%5]; cw=(S-10)/cols;rh=(S-14)/rows
  for row in range(rows):
   y=8+row*rh
   for k in range(cols):
    x=5+k*cw; w=cw*(.56 if i%3==0 else .7); h=rh*(.62 if i%2 else .72);dx=(cw-w)*.5
    l,t=int(x+dx),int(y);r,b=int(l+w),int(t+h)
    # Broad frames are deliberate at 50–65% 3D resolution, not noisy normal maps.
    d.rectangle([l-1,t-1,r+1,b+1],fill=col(c,-34));v=rng.choice([0,5,-4]); light=(rng.random()<.14)
    g=(237,192,157) if light else [(144,130,151),(155,144,162),(140,124,145),(167,144,154)][i%4]
    d.rectangle([l,t,r,b],fill=col(g,v));d.rectangle([l,t,r,t+max(1,int(h*.24))], fill=col(g,v-9));
    if i%3==0:d.line([(int((l+r)*.5),t),(int((l+r)*.5),b)],fill=col(c,-6),width=2)
    if rng.random()<.36:d.rectangle([l,t,l+max(1,int(w*.23)),b],fill=col(c,3))
    d.rectangle([l-2,b+1,r+2,b+2],fill=col(c,14));
   if i in (0,2,6,9,12):
    edge=int(y+rh-3); d.line((2,edge,S-2,edge),fill=col(c,-13),width=2);d.line((2,edge-1,S-2,edge-1),fill=col(c,9))
  d.rectangle([0,0,S,3],fill=col(c,15));d.rectangle([0,4,S,5],fill=col(c,-14))
 else:
  d.rectangle([0,0,S,S],fill=(173,147,154));d.rectangle([10,10,75,75],fill=(191,168,169));d.rectangle([92,10,158,75],fill=(220,186,159));d.rectangle([10,90,75,160],fill=(170,152,167));d.rectangle([94,90,160,160],fill=(158,144,159))
 atlas.paste(im,((i%4)*S,(i//4)*S))
atlas.save(OUT/'facades.jpg',quality=92,optimize=True,subsampling=0)
# Half-dome sky: an authored view-independent texture on a broad, curved 3D sky wall. No screen post-effect.
W,H=1536,640
x=np.linspace(0,1,W)[None,:];y=np.linspace(0,1,H)[:,None]; base=np.empty((H,W,3),float)
yst=[0,.18,.38,.53,.69,.79,1];clrs=np.array([[136,134,193],[163,148,207],[197,156,200],[234,169,186],[255,205,172],[246,197,173],[180,154,176]])
for c in range(3):base[:,:,c]=np.interp(y[:,0],yst,clrs[:,c])[:,None]
# Dawn side is deliberately cooler than the low solar lobe (center-left of studio window).
glow=np.exp(-((x-.42)/.18)**2-((y-.65)/.20)**2);base+=glow[:,:,None]*np.array([12,18,14])[None,None,:]
def noise(w,h,seed):
 a=np.random.default_rng(seed).random((h,w)); im=Image.fromarray(np.uint8(a*255)).resize((W,H),Image.Resampling.BICUBIC);return np.asarray(im,dtype=float)/255
coarse=noise(19,15,51);medium=noise(59,42,52);detail=noise(154,108,53); nf=(coarse*.58+medium*.32+detail*.10)
# Place tapered wind-sheared cloud banks selectively (leave clear reflected light above skyline).
for j,(cx,cy,sx,sy) in enumerate([(0,.30,.18,.055),(.16,.41,.13,.033),(.37,.21,.128,.06),(.50,.29,.12,.028),(.65,.39,.19,.055),(.83,.19,.14,.061),(.97,.49,.135,.039),(.48,.53,.11,.016),(.30,.58,.09,.009),(.029,.62,.18,.012),(.67,.58,.10,.018),(.42,.43,.075,.011)]):
 field=1-((x-cx)/sx)**2-((y-cy+.065*(x-cx))/sy)**2+(nf-.47)*3.1+(medium-.47)*.44
 mask=np.clip((field-.12)*4,0,1); relative=(y-cy)/sy
 # Gold along cloud underside and peach/coral accents; muted lilac towards top.
 warm=np.clip(.47+relative*.60+(.45-coarse)*.6,0,1); shade=np.array([173,139,178]) if cy<.48 else np.array([202,155,177]);gold=np.array([255,198,168]) if cy<.5 else np.array([255,212,176]); cc=shade[None,None,:]+(gold-shade)[None,None,:]*warm[:,:,None];mask*=.67 if cy<.45 else .64
 base=base*(1-mask[:,:,None])+cc*mask[:,:,None]
im=Image.fromarray(np.uint8(np.clip(base,0,255)));im.save(OUT/'cloudbanks.jpg',quality=91,optimize=True,subsampling=0)
