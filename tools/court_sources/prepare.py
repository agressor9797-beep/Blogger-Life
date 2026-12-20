"""Prepare the original punkduck Tennis Set for a two-dye metallic/roughness workflow.
Use from any directory, after installing numpy, pillow and scipy. The independently
authored geometry and normal texture are not projected from the character body.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
D=Path(__file__).resolve().parent
OUT=D.parent.parent/'project/data/batch1'
OUT.mkdir(parents=True,exist_ok=True)
def load(folder,file,size):
    return np.asarray(Image.open(D/'original'/folder/file).convert('RGBA').resize((size,size),Image.Resampling.LANCZOS),dtype=np.float32)/255.
def write(name,img):Image.fromarray(np.uint8(np.round(np.clip(img,0,1)*255))).save(OUT/name,optimize=True)
for item,folder,base,norm,S in [
 ('tennisdress','tennis_dress','tennisdress.png','tennisdress_normals.png',1536),
 ('sportbra','sport_bra_01','materials/sport_bra01_red.png','sport_bra01_norm.png',1024),
 ('sunvisor','sun_visor_sports_visor','sunvisor.png','sunvisor_normals.png',1024)]:
    rgba=load(folder,base,S); rgb=rgba[:,:,:3]; normal=load(folder,norm,S)[:,:,:3]*2.-1.
    high=rgb.max(2); low=rgb.min(2); sat=high-low
    yy,xx=np.indices((S,S),dtype=np.float32)
    # Isolate author-defined bindings and waistband; maintain both embossed relief
    # and grayscale interior jacquard, without multiplying the original bright hue.
    if item=='sportbra':
        dye=1.-np.clip((rgb[:,:,0]-np.maximum(rgb[:,:,1],rgb[:,:,2])-.04)/.18,0,1)
        main=np.clip(.19+.76*rgb[:,:,0],.15,1.); trim=np.clip(.60+1.05*high,.52,.91); seam_dyemask=dye
    else:
        dye=np.clip((sat-.075)/.14,0,1)
        main=np.mean(rgb,2)*.90+.07
        trim=.44+.47*high
        if item=='tennisdress':
            # Dark jacquard panel has real patterned albedo; local contrast
            # remains visible even on a dark trim dye.
            panel=np.logical_and.reduce((xx>.51*S,yy>.50*S,yy<.95*S, high<.78))
            local=gaussian_filter(high,3.5)
            jac=np.clip(.58 + .54*high + .72*(high-local),.32,.97)
            trim=np.where(panel,jac,trim)
        seam_dyemask=dye
    lum=(1-dye)*main+dye*trim
    # Supplement the source's macro folds with a narrow topstitched outline on
    # the author-defined contrast bands. Raised yarn only, no new silhouette.
    inside=(seam_dyemask>.50)&(rgba[:,:,3]>.5)
    d=distance_transform_edt(inside).astype(np.float32)
    ay,ax=np.gradient(gaussian_filter(d,1.2))
    # Align fine stitch spacing to near-horizontal/vertical panel outlines.
    axis=np.where(np.abs(ay)>=np.abs(ax),xx,yy)
    scale=S/1024.
    thread=np.exp(-((d-2.6*scale)/(.63*scale))**2)*(.35+.65*np.clip((np.cos(2*np.pi*axis/(5.8*scale))+.5)*1.1,0,1))
    lum=lum+thread*.055
    gy,gx=np.gradient(thread)
    normal[:,:,0]-=.11*gx;normal[:,:,1]+=.11*gy
    normal/=np.maximum(1.e-8,np.linalg.norm(normal,axis=2))[:,:,None]
    detail=np.sqrt(normal[:,:,0]**2+normal[:,:,1]**2)
    rough=np.clip(.81+.075*gaussian_filter(detail,1.1)-.055*dye+.026*(1.-lum),.67,.91)
    ao=np.clip(.95+.04*lum-.04*detail,.89,1.)
    # The translucent unused UV padding of the visor is not part of any face.
    # Bleed the nearest band color before minification to avoid black edges.
    if item=='sunvisor':
        valid=rgba[:,:,3]>.92
        rows,cols=distance_transform_edt(~valid,return_distances=False,return_indices=True)
        lum=lum[rows,cols];dye=dye[rows,cols];ao=ao[rows,cols];rough=rough[rows,cols]
    write(item+'_base.png',np.repeat(lum[:,:,None],3,axis=2))
    write(item+'_normal.png',normal*.5+.5)
    write(item+'_mask.png',np.stack((dye,rough,ao),axis=2))
