import bpy as b, math, mathutils as mu, os,sys,numpy as np,bmesh, random
from math import *
V=mu.Vector
s=b.context.scene;cam=s.camera;o=b.context.object;m=o.data
exec('def aim'+open('studio.py').read().split('def aim')[1].split('for p,c')[0])
exec('def render'+open('studio.py').read().split('def render')[1].split('b.ops.import')[0])
def P(x,t,d):return V(((x-1)/500,-d/500,1-t/500))
def loc(p):return (p.x*500+1,500-500*p.z,-500*p.y)
def ray(x,t,back=False):
 a=1 if back else -1
 ok,v,n,i=o.ray_cast(P(x,t,-a*200),(0,-a,0))
 return -v.y*500 if ok else -999
