"""Generate compact tangent normal XY + perceptual roughness B textures.
Run in the MakeHuman download folder after exporting both wardrobes.
"""
from pathlib import Path
import numpy as np
from PIL import Image,ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates
from wardrobe import items
from export import A, out, proxy

sources={
    'hair':['elvs_reverse_french_braid_bun','long01','short02','ponytail01',None],
    'top':['toigo_fisherman_sweater','toigo_basic_tucked_t-shirt','elvs_hooded_sweat_jacket1'],
    'pants':['cortu_cargo_pants',None,'cortu_jeans_shorts'],
    'shoe':['punkduck_comfortable_sneakers',None,'punkduck_running_shoes_01'],
}
for kind,(first,extra) in items.items():
    assert len(sources[kind])==first
    sources[kind]+=extra.split()
rng=np.random.default_rng(42)
def rgb(p,n):
    with Image.open(p) as im:
        return np.asarray(im.convert('RGB').resize((n,n),Image.Resampling.LANCZOS),np.float32)/255
def luminance(c):
    return .28*c[:,:,0]+.59*c[:,:,1]+.13*c[:,:,2]
def locks(gray,x,y,style):
    # Orient the fibres along local contours in the source UV images.
    # A packed solid-colour hairstyle gets a curved, swept flow instead.
    dy,dx=np.gradient(gaussian_filter(gray,1.3))
    angle=.5*np.arctan2(gaussian_filter(2*dx*dy,6),gaussian_filter(dx*dx-dy*dy,6))
    if style=='hair15':angle=.47*np.sin(x*.021+y*.007)+.15*np.cos(y*.032)+.18
    if style=='hair1':angle=.09*np.sin(y*.009+x*.01)
    dx,dy=-np.sin(angle),np.cos(angle)
    grain=np.random.default_rng(39).standard_normal(x.shape,dtype=np.float32)
    result=grain.copy()
    for sign in (-1,1):
        a,b=x.copy(),y.copy()
        vx,vy=dx*sign,dy*sign
        for i in range(18):
            a+=vx
            b+=vy
            result+=map_coordinates(grain,(b,a),order=1,mode='wrap')
            u,v=map_coordinates(dx,(b,a),order=1,mode='wrap'),map_coordinates(dy,(b,a),order=1,mode='wrap')
            direction=np.sign(u*vx+v*vy)
            vx,vy=u*direction,v*direction
    return np.clip(result*.18,-2.,2.)

def compile_map(name,kind,tex):
    n=1024 if kind in ('skin','shoe','top') or name in ('hair1','hair8','hair15') else 512
    cloth=kind in ('top','pants')
    files=[f for f in tex.parent.iterdir() if f.suffix.lower() in ('.png','.jpg')]
    def find(*patterns):
        return next((f for f in files if any(p in f.name.lower() for p in patterns)),None)
    normal=find('normal','-norm','_nrm')
    spec=find('_spec')
    rough=find('roughness')
    bump=find('bump')
    gray=luminance(rgb(bump or tex,n))
    noise=rng.standard_normal((n,n),dtype=np.float32)
    y,x=np.indices((n,n),dtype=np.float32)
    base=gaussian_filter(gray,3)
    detail=(gray-base)/(.22+base)
    height=detail*(.48 if kind=='skin' else 1.15)
    if cloth:
        # Alternating warp and weft, slightly uneven cotton.
        height+=.11*np.sin(x*1.65+.3*np.sin(y*.2))*np.cos(y*1.5)+.043*noise
    if kind=='skin':
        height+=.026*noise+.08*gaussian_filter(noise,1.3)
    if kind=='shoe':
        height+=.038*noise+.37*(gray-gaussian_filter(gray,1))
        with Image.open(tex) as im:
            im.thumbnail((1536,1536),Image.Resampling.LANCZOS)
            im.convert('RGB').filter(ImageFilter.UnsharpMask(radius=1.4,percent=87,threshold=3)).save(out/(name+'-hd.webp'),quality=94)
    if kind=='hair':
        if name in ('hair15','hair8','hair1'):
            strands=locks(gray,x,y,name)
            height+=strands*.125
            with Image.open(tex) as im:
                c=np.asarray(im.convert('RGBA').resize((n,n),Image.Resampling.LANCZOS),np.float32)
            c[:,:,:3]*=(1.+(.16 if name=='hair15' else .103)*strands[:,:,None])
            if name=='hair8':
                c[:,:,:3]*=1.08-.4*np.clip(base[:,:,None],0,.94)
            Image.fromarray(np.uint8(np.clip(c,0,255))).save(out/(name+'-hd.webp'),quality=95)
        else:
            height+=.32*gaussian_filter(noise,(7,.43))
    gy,gx=np.gradient(height)
    xy=np.stack([-gx,-gy],axis=-1)
    if normal:
        native=rgb(normal,n)
        xy+=(2*native[:,:,:2]-1)*np.clip((native[:,:,2:3]-.54)*3,0,1)*1.25
    r={'skin':.57,'hair':.64,'top':.81,'pants':.84,'shoe':.58}[kind]
    rr=r+.07*noise-.14*detail+(.5-base)*(.1 if cloth else .17)
    if spec:rr-=.21*luminance(rgb(spec,n))
    if rough:rr=.35*rr+.65*luminance(rgb(rough,n))
    xy/=np.sqrt(1+(xy**2).sum(axis=2,keepdims=True))
    packed=np.dstack((xy*.5+.5,np.clip(rr,.35,.98)))
    Image.fromarray(np.uint8(packed*255+.5)).save(out/(name+'-pbr.webp'),quality=93,method=4)
    print(name,normal and normal.name,flush=True)
for sex in ['female','male']:
    prefix=sex[0]+'-'
    compile_map(prefix+'skin','skin',next((A/'skins'/('young_caucasian_'+sex)).glob('*.png')))
    compile_map(prefix+'pants1','pants',proxy('punkduck_female_tight_jeans' if sex=='female' else 'punkduck_male_classic_jeans')[-1])
    compile_map(prefix+'shoe1','shoe',proxy('toigo_ankle_boots_'+sex)[-1])
for kind,group in sources.items():
    for i,source in enumerate(group):
        if source:compile_map(kind+str(i),kind,proxy(source)[-1])
