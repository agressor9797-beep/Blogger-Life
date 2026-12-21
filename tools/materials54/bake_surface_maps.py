#!/usr/bin/env python3
"""Build #54 oak and upholstery data maps offline; no engine / third-party downloads.
Run from any directory: python tools/materials54/bake_surface_maps.py
Requires Python3, numpy, Pillow; input oak maps are the full CC0 Wood Table 001
maps included since #38. No concept pixels enter any output.
Both outputs hold *linear data*, not sRGB colour; use normal-map import OFF.
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image,ImageFilter
R=Path(__file__).resolve().parents[2]
S=R/'tools/graphics_room'
D=R/'project/data/atelier_room'
D.mkdir(exist_ok=True,parents=True)
def write(name,data):
    pix=np.uint8(np.clip(data*255+0.5,0,255))
    Image.fromarray(pix).save(D/name,optimize=True)
def blurred(v,r):
    return np.asarray(Image.fromarray(np.uint8(np.clip(v,0,1)*255)).filter(ImageFilter.GaussianBlur(r)),dtype=np.float32)/255
# RMS-controlled grain: keep the photographed oak figure and medullary rays, not the
# scratched-wood dust that aliases in a handheld 50–65% 3D framebuffer. Relative luminance,
# real roughness and normal X/Y fit in a single data fetch per fragment. The shader does
# the per-plank placement and millimetre-scale edge treatment on actual board faces.
def src(s):
    return np.asarray(Image.open(S/('wood_'+s+'.jpg')).convert('RGB').resize((512,512),Image.Resampling.LANCZOS),dtype=np.float32)/255
c=src('Diffuse'); n=src('nor_gl'); ar=src('arm')
l=c@np.float32([.299,.587,.114])
base=np.median(l)
# Preserve cathedral grain as drawn strokes, while damping speckles and rebalancing
# flat areas. Use measured surface data for roughness and tangent normals.
mid=blurred(l,1.3); macro=blurred(l,16.)
r=.52+1.30*(l-mid)+2.5*(mid-macro)+1.55*(macro-base)
rough=np.clip(.54+.67*(ar[...,1]-np.median(ar[...,1]))-.09*(r-.5),.30,.82)
write('oak54.png',np.stack([r,rough,n[...,0],n[...,1]],-1))
# Authored repeating upholstery weave: real alternating over/under yarn, flax flecks,
# and slight twist along each strand. Below minification the bias/mips converge on
# neutral yarn values rather than creating a moire pattern on the chair/curtain.
N=128
yy,xx=np.mgrid[:N,:N]; u=(xx+.5)/N; v=(yy+.5)/N
# eight yarns in both axes; 2-ply block twill, with sparse deterministic slubs.
phase=u*8+.038*np.sin(v*2*math.pi)+.023*np.cos(v*6*math.pi)
weft=v*8+.028*np.cos(u*2*math.pi)+.021*np.sin(u*4*math.pi)
warp_id=np.floor(phase).astype(int); weft_id=np.floor(weft).astype(int)
ww=(.5-.5*np.cos(phase*2*math.pi))**.45
wf=(.5-.5*np.cos(weft*2*math.pi))**.49
top=((warp_id+weft_id)%4 < 2)
rel=np.maximum(ww*np.where(top,1,.61),wf*np.where(top,.61,1))
slub=.05*(np.cos(19*u*2*math.pi+np.sin(weft*2*math.pi))+.7*np.sin(23*v*2*math.pi+np.sin(phase*2*math.pi)))
luma=.48+.68*(rel-np.mean(rel))+.065*(np.where(top,ww,wf)-.6)+slub
gx=(np.roll(rel,-1,1)-np.roll(rel,1,1))*.42
gy=(np.roll(rel,-1,0)-np.roll(rel,1,0))*.42
write('weave54.png',np.stack([luma,.5-gx,.5-gy],-1))
print('Baked',D/'oak54.png',D/'weave54.png')
