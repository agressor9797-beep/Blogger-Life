"""Generate two original layered hair grooms for the HM08 skull / game rig.
Run in the model data directory, as with wardrobe.py. Distances are mm, Y up.
"""
from tempfile import TemporaryDirectory
from scipy.interpolate import CubicSpline, RBFInterpolator
from scipy.ndimage import gaussian_filter1d, gaussian_filter
import numpy as np
from PIL import Image
from export import Asset, out, character, names, ids
from pathlib import Path


def unit(v):
    return v / np.maximum(.000001, np.linalg.norm(v, axis=-1, keepdims=True))


def fibres(folder, key):
    """UV-aligned fibre atlas, with directional normals and root-to-tip color."""
    rng = np.random.default_rng(991)
    h, w = 512, 512
    v, u = np.mgrid[:h,:w].astype(np.float32)
    t = v/(h-1)
    grain = np.zeros_like(v)
    for scale,amp in [(.42,.85), (1.55,.65), (5,.58), (19,.55)]:
        src = gaussian_filter1d(rng.normal(size=w),scale,mode='wrap')
        curve = u+scale*.42*np.sin(.021*u+8*t)+2.7*np.sin(t*5)
        grain+=amp*np.interp(curve,np.arange(w),src/src.std(),period=w)
    fuzz = gaussian_filter(rng.normal(size=(h,w)),(12,.48))
    grain+=fuzz*3
    level = (109+grain*21)*(1-.31*np.exp(-t*9)+.09*t)
    level = np.clip(level,20,228)
    a = np.stack([level*1.12,level*.93,level*.78,255*np.ones_like(v)],axis=2)
    Image.fromarray(a.astype('uint8')).save(folder/'locks.png')
    gy,gx = np.gradient(grain)
    xy = np.stack([-gx,-gy],axis=-1)*.26
    xy/=np.sqrt(1+(xy**2).sum(axis=-1,keepdims=True))
    packed = np.dstack((xy*.5+.5,np.clip(.615+.048*grain,.43,.83)))
    Image.fromarray(np.uint8(packed*255+.5)).save(out/(key+'-pbr.webp'),quality=94)


class Groom:
    def __init__(self, skull, style):
        self.rng=np.random.default_rng(534+style)
        self.points=[]
        self.uv=[]
        self.shade=[]
        self.tri=[]
        self.center=np.array([0.,41.,9.])
        self.style=style
        # A smooth fit to the actual cranial surface, ear geometry excluded.
        x,y,z=skull.T
        sample=skull[(y>-70)&~((abs(x)>66)&(abs(z)<26)&(y<52))]
        sample=np.unique(sample,axis=0)-self.center
        self.surface=RBFInterpolator(unit(sample),np.linalg.norm(sample,axis=-1),
                                     neighbors=17,smoothing=.03)
        self.scalp()

    def grid(self,pts,uv,shade):
        m,n,_=pts.shape
        idx=len(self.points)
        self.points.extend(pts.reshape(-1,3))
        self.uv.extend(uv.reshape(-1,2))
        self.shade.extend(np.broadcast_to(shade,(m,n)).flatten())
        for i in range(m-1):
            for j in range(n-1):
                k=idx+i*n+j
                self.tri.extend(((k,k+1,k+n),(k+1,k+1+n,k+n)))

    def scalp(self):
        # Comb direction from crown to temples, ears and nape.
        a=np.linspace(np.pi,-np.pi,81)
        edge=np.interp(abs(a),[0,.25,.52,.78,1.04,1.16,1.28,1.44,1.86,2.1,2.55,3.15],
                       [1.035,.98,1.021,1.16,1.35,1.72,1.92,1.645,1.66,2.03,2.27,2.31])
        edge+=.013*np.sin(23*a)+.019*np.cos(17*a)
        t=np.linspace(.003,1.028,20)[:,None]
        lat=t*edge
        vec=np.stack((np.sin(a)*np.sin(lat),np.cos(lat),np.cos(a)*np.sin(lat)),axis=-1)
        radius=self.surface(vec.reshape(-1,3)).reshape(lat.shape)
        extra=((12 if self.style==16 else 7)+2*np.sin(14*a))*(1-t**12)
        pts=(radius+extra)[:,:,None]*vec+self.center
        u=np.broadcast_to((a+np.pi)/(2*np.pi),lat.shape)
        uv=np.stack((u,np.broadcast_to(t,lat.shape)),axis=-1)
        self.grid(pts,uv,.66 if self.style==16 else .79)

    def lock(self,keys,samples=20,sections=7,power=1,twist=0,wisps=0):
        """Sweep shaped, rolled, elliptical locks along sculpted guide splines.
        Each guide specifies position, half-width, depth and outer direction.
        """
        p=np.array(keys,dtype=float)
        t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p[:,:3],axis=0),axis=-1)**.7)]
        guide=CubicSpline(t/t[-1],p,bc_type='natural')
        q=np.linspace(0,1,samples)
        data=guide(q)
        center=data[:,:3]
        tangent=unit(guide(q,1)[:,:3])
        wide=unit(np.cross(tangent,data[:,5:]))
        up=unit(np.cross(wide,tangent))
        roll=twist*np.sin(q*np.pi*.93)[:,None]
        x=wide*np.cos(roll)+up*np.sin(roll)
        y=up*np.cos(roll)-wide*np.sin(roll)
        width=np.maximum(.2,data[:,3])[:,None]
        depth=np.maximum(.1,data[:,4])[:,None]
        phi=np.linspace(-np.pi,np.pi,sections+1)[None,:,None]
        pts=center[:,None,:]+x[:,None,:]*width[:,None,:]*np.sin(phi)+y[:,None,:]*depth[:,None,:]*np.cos(phi)
        start=self.rng.uniform(.005,.45)
        u=start+np.linspace(.0,.54,sections+1)[None,:]
        v=q[:,None]*.996
        uv=np.stack(np.broadcast_arrays(u,v),axis=-1)
        shade=power*(.90+.10*np.cos(phi[...,0]))*(1-.18*np.exp(-q[:,None]*8))
        self.grid(pts,uv,shade)
        for k in range(wisps):
            a=self.rng.uniform(-1.25,1.25)
            arch=np.sin(q[:,None]*np.pi)
            gap=self.rng.uniform(1.,5.)*arch**2
            offset=(width+gap)*np.sin(a)*x+(depth+gap)*np.cos(a)*y
            radius=arch*self.rng.uniform(.25,1.6)+.06
            mid=center+offset
            strips=np.stack([mid-radius*x,mid+radius*x],axis=1)
            uv=np.stack(np.broadcast_arrays(start+np.array([[.15,.18]]),v),axis=-1)
            self.grid(strips,uv,power*self.rng.uniform(.8,1.58))

    def waves(self):
        R=self.rng
        # The part travels from +X at the forehead towards the crown.
        for s in (-1,1):
            for j in range(13):
                t=j/12
                ang=-.38+1.91*t
                nx,nz=s*np.cos(ang),-np.sin(ang)
                dx,dz=-s*np.sin(ang),-np.cos(ang)
                phase=t*5+s+.35
                def wave(y):
                    amount=np.sin(phase+y*.027)*(14+abs(y)*.028)
                    return (dx*amount,dz*amount)
                def point(y,rad,w,d):
                    xx,zz=wave(y)
                    # The hank runs behind the ear and around the shoulder.
                    fall=np.interp(y,[-200,-150,-92,-25], [1.,.96,.82,.39])
                    depth=nz*(rad+9)+zz-6+min(0,y+100)*.09
                    z=(1-fall)*depth+fall*(-93-48*np.sin(t*np.pi*.5)+zz*.6)
                    return [nx*rad+xx,y,z,w,d,nx,0,nz]
                tip=-R.uniform(246,351)+max(0,.35-t)*60
                self.lock([
                   [17-14*t,125,75-127*t,8,4,0,1,.34-.74*t],
                   [13+s*(35-27*t**4)-14*t,149+5*np.sin(j*2.7)-9*t**3,74-148*t,18,9,s*.25,1,.45-t],
                   [nx*89,108+11*np.sin(j),nz*103+5,23,11,nx,.72,nz],
                   [nx*95,43,nz*115,23,13,nx,.1,nz],
                   point(-25,103,23,13),point(-93,109,26,13),
                   point(-154,118,22,12),point(tip*.80,123,15,8),
                   point(tip,110,.6,.35)],samples=31,sections=8,twist=R.uniform(-.45,.45),power=R.uniform(.72,1.23),wisps=2)
            # Long, loose front sections cross the shoulders in front of the blouse.
            for j in range(4):
                t=j/3
                flip=s*(1-2*t)
                self.lock([
                   [16,114,89-11*t,7,5,0,.7,1],
                   [16+s*38,143+9*t,95-31*t,15,9,s*.45,1,.75],
                   [s*(69+11*t),108,91-26*t,17,10,s*.82,.5,.75],
                   [s*(85+14*t),46,74-34*t,18,12,s*.92,0,.65],
                   [s*(78+21*t),-19,65-24*t,14,9,s*.9,0,.8],
                   [s*(92+21*t),-83+9*flip,70-19*t,17,11,s*.75,0,1],
                   [s*(108+25*t+10*flip),-141+15*s,93-10*t,18,10,s*.5,0,1],
                   [s*(80+39*t-8*flip),-211+13*s,112-21*t,15,9,s*.3,0,1],
                   [s*(92+46*t+14*flip),-254-39*t,119-18*t,9,5,s*.4,0,1],
                   [s*(61+68*t),-295-36*t+17*np.sin(j*4+s),125-21*t,.5,.35,s*.25,0,1]
                ],samples=34,sections=8,twist=.43*s,power=R.uniform(.96,1.36),wisps=3)
            # Short draped curls framing the temples.
            for j in range(3):
                t=j/2
                self.lock([
                   [18,91,92,4,3,0,.6,1],
                   [16+s*23,119+18*t,115-9*t,15,9,0,.7,1],
                   [s*(44+18*t)+6,84+31*t,112-12*t,16,8,s*.43,.48,1],
                   [s*(65+18*t),49+24*t,95-15*t,12,8,s*.7,.21,1],
                   [s*(70+21*t),17,87-26*t,8,5,s*.71,0,1],
                   [s*(60+19*t),-36,85-21*t,5,4,s*.5,0,1],
                   [s*(74+15*t),-71-18*t,87,.4,.25,s*.7,0,1]
                ],samples=24,sections=8,twist=.32*s,power=1.28-.14*j,wisps=3)

    def quiff(self):
        R=self.rng
        for s in (-1,1):
            # Tapered temples and swept-back side layers.
            for j in range(10):
                t=j/9
                self.lock([
                   [s*(72-24*t),20+t*88,38+t*41,3,2,s,0,.4],
                   [s*(82-15*t),39+t*81,25+t*24,9+t*8,5+3*t,s,.2,.26],
                   [s*(82-14*t),51+t*65,-13,10+t*7,6+3*t,s,.48,-.18],
                   [s*(68-7*t),45+t*48,-53-12*t,10+t*7,7,s,.36,-.9],
                   [s*43,22+t*39,-88,9+t*5,5,s*.51,.2,-1],
                   [s*14,3+t*18,-84,1,.4,s*.4,0,-1]
                ],samples=16,sections=7,power=.72+.35*t,twist=.26*s,wisps=1)
            for i in range(6):
                a=.18+i*.245
                x=s*np.cos(a)
                z=-np.sin(a)
                self.lock([
                    [x*57,103,z*75,11,7,x,.8,z],
                    [x*75,83,z*88,16,8,x,.5,z],
                    [x*81,46,z*95,15,7,x,0,z],
                    [x*70,12,z*92,12,5,x,0,z],
                    [x*44,-8+z*38,z*54,.8,.5,x,-.3,z],
                ],samples=14,sections=7,power=R.uniform(.63,.91))
        for i in range(10):
            t=i/9
            x=t*2-1
            self.lock([
                [x*32,132,-21,8,4,x*.2,1,-.38],
                [x*52,142-23*x*x,-59,13,9,x*.53,.82,-.72],
                [x*67,100-22*x*x,-96+35*x*x,14,9,x*.75,.34,-1],
                [x*68-9,43,-99+42*x*x,11,7,x*.75,.16,-1],
                [x*44-4,9-20*t,-78+36*x*x,1,.4,x*.75,0,-1],
            ],samples=14,sections=7,power=.91+.24*np.cos(i*2),wisps=1)
        for i in range(12):
            t=i/11
            bump=R.uniform(-6,7)
            self.lock([
                [41,101,77-t*114,7,4,.68,.5,.5-t],
                [39,142+bump,106-t*139,14,9,.44,.98,.69-t],
                [1-t*15,166+bump-16*t,91-154*t,20,13,0,1,.67-t],
                [-43,156+bump-23*t,77-149*t,20,13,-.54,.9,.51-t],
                [-77+t*17,129-36*t,45-134*t,17,11,-.94,.37,.45-t],
                [-82+t*35,87-45*t,-13-73*t,13,7,-.85,.29,-.5],
                [-50+t*21,48-32*t,-65-22*t,.65,.3,-.56,.31,-1]
            ],samples=23,sections=8,twist=-.24,power=R.uniform(.87,1.3),wisps=2)
        for i in range(5):
            t=i/4
            self.lock([
               [47,80+t*27,71,5,4,.4,.4,1],
               [53,123+t*22,94-t*29,13,7,.6,.7,.83],
               [71,125+t*13,57-23*t,15,9,.9,.6,.39],
               [86,96+t*8,15-23*t,12,6,1,.36,.25],
               [73,63,-29-27*t,1,.5,.98,.14,-.4]
            ],samples=16,sections=8,twist=.21,power=R.uniform(.88,1.3),wisps=2)
        for j in range(5):
            t=j/4
            self.lock([
               [35,96,88,6,4,.5,.6,1],
               [31,124+t*17,114,11,8,.35,.55,1],
               [1,130+t*26,117-9*t,14,8,0,.56,1],
               [-35,120+t*23,110-5*t,14,7,-.24,.35,1],
               [-61-9*t,98+t*22,85,11,7,-.54,.08,1],
               [-58-27*t,71+t*17,91-34*t,6,4,-.54,.02,1],
               [-47-32*t,50+t*16,105-56*t,.5,.25,-.61,0,1]
            ],samples=21,sections=7,twist=.32,power=R.uniform(.86,1.33),wisps=2)
        # A low, loose arc follows the frontal hairline underneath the wave.
        self.lock([
            [36,86,87,9,6,.45,.37,1],
            [18,116,110,15,9,.27,.68,1],
            [-19,113,115,13,7,0,.49,1],
            [-43,93,110,8,4,-.23,.25,1],
            [-37,67,118,.5,.27,-.55,0,1]
        ],samples=19,sections=8,twist=.24,power=.91,wisps=3)

    def save(self,sex,joints,folder,key):
        if self.style==16:self.waves()
        else:self.quiff()
        scale=np.array([1.033,1.077,1.079]) if sex=='male' else np.ones(3)
        v=np.array(self.points)*.001*scale
        shape=np.zeros_like(v)
        shape[:,0]=v[:,0]*.15*np.clip((v[:,1]+.18)*7,0,1)
        w=np.zeros((len(v),len(names)))
        w[:,names.index('head')]=1.
        glb=Asset(joints)
        glb.mesh(key,v+joints['head'],np.arange(len(v)),np.array(self.uv),np.array(self.tri),w,folder/'locks.png',{'face':shape})
        # Layer-specific values modulate the baked vertex occlusion, respecting hair dye.
        a=glb.g['accessors'][glb.g['meshes'][0]['primitives'][0]['attributes']['COLOR_0']]
        off=glb.g['bufferViews'][a['bufferView']]['byteOffset']
        values=np.frombuffer(glb.data,offset=off,dtype=np.float32,count=len(v)*3).reshape(-1,3)
        values*=np.array(self.shade)[:,None]
        np.minimum(values,1,out=values)
        glb.save(out/(sex[0]+'-'+key+'.glb'))


if __name__=='__main__':
    with TemporaryDirectory() as work:
        for index in (16,17):
            key='hair'+str(index)
            fibres(Path(work),key)
            for sex in ('female','male'):
                base,joints,morph,head=character(sex)
                skull=(base[ids]-head)*100/([1.033,1.077,1.079] if sex=='male' else np.ones(3))
                Groom(skull,index).save(sex,joints,Path(work),key)
