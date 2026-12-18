"""Run from the MPFB data directory after sculpt.py. Build a tailored CC0 outfit."""
from export import *
dest=out.parent/'studio/data'
base,joints,morphs,_=character('female')
for part,source in [('silk','toigo_camisole_top'),('shorts','cortu_jeans_shorts')]:
    fit,vi,uv,faces,w,tex=proxy(source)
    rawfit=fit(base)
    v=rawfit*.1
    x,y,z=v.T
    print(part, v.min(0),v.max(0))
    if part=='silk':
        hem=np.clip((1.10-y)/.17,0,1)
        x*=1-.15*hem
        z-=hem*(z-.02)*.17
        y-=.084*hem
        # Bias-cut neckline, narrow straps and lightly gathered sides.
        y-=np.clip((y-1.081)/.166,0,1)*np.clip(1-abs(x)/.082,0,1)**1.35*np.clip(z/.09,0,1)*.111
        x*=1-.085*np.clip((y-1.24)/.08,0,1)
        z+=np.sign(z-.023)*(.003+.002*np.sin(150*y+23*abs(x))*np.exp(-((y-1.0)/.115)**2))
        tex=out/'top1-pbr.webp'
    else:
        hem=np.clip((.847-y)/.095,0,1)
        y-=.022*hem
        x+=np.sign(x)*.002+hem*(x-np.sign(x)*.087)*.041
        z+=np.sign(z-.022)*.009*hem
    asset=Asset(joints)
    asset.mesh(part,v,vi,uv,faces,w,tex,{k:(fit(base+morphs[k])-rawfit)*.1 for k in ['weight','muscle']})
    asset.save(dest/(part+'.glb'))
