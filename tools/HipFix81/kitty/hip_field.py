"""One #80 native bind-space pelvis/thigh transfer. Left thigh = positive +X, Godot Y up. Units m; weights 0..1.
Only redistribute existing Hips/Thigh.L/Thigh.R mass. No change to other bones, rest position or any morph target.
"""
import numpy as np
def smooth(lo,hi,t):
 u=np.clip((t-lo)/(hi-lo),0.,1.);return u*u*(3.-2.*u)
def change(rest,hip,left,right,half_width=.115,center_hip=.30,low=(.670,.835),high=(.925,1.005)):
 x,y,z=rest.T;ax=np.abs(x)
 gate=smooth(*low,y)*(1.-smooth(*high,y))
 # Combined shape and wardrobe rest positions; in the outer third only the negligible L/R redistribution remains.
 off=1.-smooth(half_width*.82,half_width,ax)
 gate*=off
 T=left+right;P=hip+T; share=smooth(-half_width,half_width,x)
 # cubic support, differentiable at the midline, never displacing a stronger original pelvis anchor.
 support=(1.-smooth(0.,half_width,ax))*center_hip
 hh=hip+gate*np.maximum(0.,P*support-hip)
 left_target=(P-np.maximum(hip,P*support))*share
 ll=left+gate*(left_target-left)
 rr=P-hh-ll
 return np.stack([hh,ll,rr],axis=1)
