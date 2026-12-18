"""Compile two skinned game characters from MakeHuman Community resource packs."""
import json,re,struct,gzip,io,sys
from pathlib import Path
import numpy as np
from PIL import Image
D=Path('mpfb2-master/src/mpfb/data')
A=Path('assets')
out=Path(__file__).resolve().parents[1]/'www'
def obj(file,base=False):
    pos,uv,tris,lookup,groups=[],[],[],{},{}
    group='body'
    for l in open(file,errors='ignore'):
        a=l.split()
        if not a:continue
        if a[0]=='v':pos.append([float(x) for x in a[1:4]])
        if a[0]=='g':group=a[1]
        if a[0]=='vt':uv.append([float(a[1]),1-float(a[2])])
        if a[0]=='f':
            f=[]
            for token in a[1:]:
                ind=token.split('/')
                v=int(ind[0])-1
                if base and group!='body':
                    groups.setdefault(group,set()).add(v);continue
                key=(v,int(ind[1])-1 if len(ind)>1 and ind[1] else 0)
                f.append(lookup.setdefault(key,len(lookup)))
            for i in range(2,len(f)):tris.append([f[0],f[i-1],f[i]])
    vi,ti=np.array(list(lookup)).T
    return np.array(pos),vi,np.array(uv or [[0,0]])[ti],np.array(tris),groups
raw,ids,uv,tri,groups=obj(D/'3dobjs/base.obj',True)
def target(n):
    v=np.zeros_like(raw)
    if 'averagemuscle-averageweight' in n:return v
    a=np.loadtxt(D/('targets/'+n+'.target.gz'))
    v[a[:,0].astype(int)]=a[:,1:4]
    return v
rig=json.load(open(D/'rigs/standard/rig.game_engine.json'))
names=list(rig)
weights=np.zeros((len(raw),len(names)))
for name,pairs in json.load(open(D/'rigs/standard/weights.game_engine.json'))['weights'].items():
    for j,w in pairs:weights[j,names.index(name)]=w
def normal(v,idx):
    n=np.zeros_like(v)
    a,b,c=v[idx].transpose((1,0,2))
    t=np.cross(b-a,c-a)
    for i in range(3):np.add.at(n,idx[:,i],t)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-10)
books={}
for file in (A/'packs').glob('*.json'):
    books.update(json.load(open(file)))
credits={}
def proxy(n):
    f=next(A.glob('*/'+n+'/*.mhclo'))
    if n in books:credits[n]=books[n]
    text=f.read_text(errors='ignore')
    def prop(key):
        m=re.search(r'^'+key+r'\s+([^\n]+)',text,re.M)
        return m.group(1).strip() if m else ''
    _,vi,uv,tri,_=obj(f.parent/prop('obj_file'))
    vv=[]
    for l in text.split('verts 0',1)[1].splitlines():
        p=l.split()
        if not p or p[0].startswith('#'):continue
        if p[0]=='material':continue
        if not p[0].isdigit():break
        if len(p)==1:p=p*3+[1,0,0,0,0,0]
        vv.append(list(map(float,p)))
    vv=np.array(vv)
    idx=vv[:,:3].astype(int)
    factor=vv[:,3:6,None]
    offset=vv[:,6:]
    def fit(b):
        scale=np.ones(3)
        for k,r in enumerate('xyz'):
            if prop(r+'_scale'):
                i,j,d=prop(r+'_scale').split()
                scale[k]=abs(b[int(i),k]-b[int(j),k])/float(d)
        return (b[idx]*factor).sum(axis=1)+offset*scale
    w=(weights[idx]*factor).sum(axis=1)
    matfile=f.parent/prop('material')
    tex=None
    if matfile.is_file():
        diffuse=re.search(r'^diffuseTexture\s+([^\n]+)',matfile.read_text(errors='ignore'),re.M|re.I)
        if diffuse:tex=matfile.parent/diffuse.group(1).strip()
    return fit,vi,uv,tri,w,tex
class Asset:
    def __init__(self,joints):
        self.data=bytearray()
        self.g=dict(asset={'version':'2.0','generator':'Blogger Life HM08 compiler'},scene=0,scenes=[{'nodes':[0]}],nodes=[],meshes=[],materials=[],images=[],textures=[],bufferViews=[],accessors=[])
        for name in names:
            parent=rig[name]['parent']
            self.add('nodes',dict(name=name,translation=(joints[name]-joints.get(parent,0)).tolist(),**({'children':[names.index(i) for i in names if rig[i]['parent']==name]} if any(rig[i]['parent']==name for i in names) else {})))
        inv=np.tile(np.eye(4),(len(names),1,1))
        inv[:,3,:3]=-np.array([joints[n] for n in names])
        self.g['skins']=[dict(joints=list(range(len(names))),skeleton=0,inverseBindMatrices=self.acc(inv.reshape(-1,16)))]
    def add(self,k,x):
        self.g[k].append(x)
        return len(self.g[k])-1
    def buf(self,b):
        off=len(self.data)
        self.data.extend(b)
        self.data.extend(b'\0'*(-len(b)%4))
        return self.add('bufferViews',dict(buffer=0,byteOffset=off,byteLength=len(b)))
    def acc(self,a,d='f',bounds=False):
        a=np.array(a,dtype=d)
        n=a.shape[1] if a.ndim==2 else 1
        args=dict(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist()) if bounds else {}
        view=self.buf(a.tobytes())
        if n!=16:self.g['bufferViews'][view]['target']=34963 if n==1 else 34962
        return self.add('accessors',dict(bufferView=view,componentType={'f':5126,'H':5123,'B':5121,'I':5125}[d],type={16:'MAT4',4:'VEC4',3:'VEC3',2:'VEC2',1:'SCALAR'}[n],count=len(a),**args))
    def mesh(self,name,p,vi,uv,tri,w,tex,morphs):
        print(name,len(vi),len(tri),np.round([p[vi,1].min(),p[vi,1].max()],2),tex.name if tex else '-',flush=True)
        w=np.maximum(w,0)
        joints=np.argsort(-w)[:,:4]
        ww=np.take_along_axis(w,joints,axis=1)
        ww[ww.sum(axis=1)==0,0]=1
        ww/=ww.sum(axis=1,keepdims=True)
        joints[ww==0]=0
        normals=normal(p,vi[tri])[vi]
        normals[np.linalg.norm(normals,axis=1)<.01]=[0,1,0]
        attrs=dict(POSITION=self.acc(p[vi],bounds=True),TEXCOORD_0=self.acc(uv),NORMAL=self.acc(normals),JOINTS_0=self.acc(joints[vi],'B'),WEIGHTS_0=self.acc(ww[vi]))
        pbr=dict(metallicFactor=0,roughnessFactor=.73)
        if name.startswith(('skin','top','pants','shoe','hair')):
            from scipy.spatial import cKDTree
            dist,neigh=cKDTree(p).query(p[vi],k=42,distance_upper_bound=.072)
            r=p[np.minimum(neigh,len(p)-1)]-p[vi,None,:]
            with np.errstate(divide='ignore',invalid='ignore'):
                dot=(r*normals[:,None,:]).sum(axis=-1)/dist
                occlusion=np.nan_to_num(np.clip(dot-.02,0,1)).mean(axis=1)
            factor=np.exp(-1.9*occlusion)
            attrs['COLOR_0']=self.acc(np.column_stack([factor**.86,factor,factor**1.15]))
        alpha=name.startswith(('hair','brow','lash','eyes'))
        if tex:
            im=Image.open(tex)
            size=2048 if name=='skin' else 512 if name in ['brows','lashes','glass'] else 1024
            size=getattr(self,"texture_size",size)
            im.thumbnail((size,size),Image.Resampling.LANCZOS)
            if hasattr(self,'texture_size'):im.info.clear()
            buf=io.BytesIO()
            if alpha:
                im.convert('RGBA').save(buf,'PNG')
            else:im.convert('RGB').save(buf,'JPEG',quality=94)
            src=self.add('images',dict(bufferView=self.buf(buf.getvalue()),mimeType='image/png' if alpha else 'image/jpeg'))
            pbr['baseColorTexture']=dict(index=self.add('textures',dict(source=src)))
        mat=self.add('materials',dict(name=name,pbrMetallicRoughness=pbr,doubleSided=True,**(dict(alphaMode='MASK',alphaCutoff=.35) if alpha else {})))
        prim=dict(attributes=attrs,indices=self.acc(tri.flatten(),'I' if len(vi)>65535 else 'H'),material=mat)
        morphs={k:v[vi] for k,v in morphs.items() if np.max(np.abs(v[vi]))>.000002}
        args={}
        if morphs:
            prim['targets']=[dict(POSITION=self.acc(v,bounds=True)) for v in morphs.values()]
            args=dict(weights=[0]*len(morphs),extras=dict(targetNames=list(morphs)))
        mi=self.add('meshes',dict(name=name,primitives=[prim],**args))
        self.g['scenes'][0]['nodes'].append(self.add('nodes',dict(name=name,mesh=mi,skin=0)))
    def save(self,path):
        self.g['buffers']=[dict(byteLength=len(self.data))]
        chosen=['DayLook','eyes','brows','lashes','hair1' if path.stem=='female' else 'hair2','top0','pants1','shoe2','Root']
        self.g['scenes'].append(dict(name='Wardrobe',nodes=self.g['scenes'][0]['nodes']))
        self.g['scenes'][0]=dict(name='Portrait',nodes=[i for i in self.g['scenes'][1]['nodes'] if self.g['nodes'][i]['name'] in chosen]+[len(self.g['nodes'])-1])
        if len(self.g["meshes"])==1:self.g["scenes"]=self.g["scenes"][1:]
        js=json.dumps(self.g,separators=(',',':')).encode()
        js+=b' '*(-len(js)%4)
        path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(self.data),len(js),b'JSON')+js+struct.pack('<I4s',len(self.data),b'BIN\0')+self.data)
def character(sex):
    f=sex=='female'
    def macro(m='average',w='average'):return target('macrodetails/universal-'+sex+'-young-'+m+'muscle-'+w+'weight')
    base=raw+target('macrodetails/caucasian-'+sex+'-young')+macro()
    ex=lambda n:target('expression/units/caucasian/'+n)
    morphs=dict(blink=ex('eye-left-closure')+ex('eye-right-closure'),smile=ex('mouth-corner-puller'),brow=ex('eyebrows-left-up')+ex('eyebrows-right-up'),face=target('head/head-scale-horiz-incr'),eyeSize=target('eyes/l-eye-scale-incr')+target('eyes/r-eye-scale-incr'),nose=target('nose/nose-scale-horiz-incr')+.68*target('nose/nose-scale-depth-incr'),lips=target('mouth/mouth-scale-vert-incr'),chin=target('chin/chin-width-incr'),weight=macro(w='max')-macro(),muscle=macro('max')-macro())
    base+=morphs['eyeSize']*(.34 if f else .22)+morphs['lips']*.12-morphs['nose']*.09+morphs['muscle']*(.07 if f else .24)
    if f:base+=.23*target('head/head-oval')-.15*morphs['chin']
    floor=base[list(groups['joint-ground'])].mean(axis=0)
    base-=floor
    head=base[list(groups['joint-head'])].mean(axis=0)
    s=np.clip((base[:,1]-head[1]+1)*1.3,0,1)[:,None]
    base+=(base-head)*s*.052
    fac=.1
    joints={n:base[list(groups[rig[n]['head']['cube_name']])].mean(axis=0)*fac for n in names}
    return base,joints,morphs,head
def make(sex):
    f=sex=="female"
    fac=.1
    base,joints,morphs,head=character(sex)
    print(sex,{k:v.round(3) for k,v in joints.items() if k.endswith('_l') and '0' not in k or k in ['head','pelvis','neck_01','index_01_l','pinky_01_l']})
    glb=Asset(joints)
    # Omit skin permanently covered by every outfit.
    x,y,z=base[ids[tri]].mean(axis=1).T
    h=base[ids,1].max()
    arm=weights[:,[i for i,n in enumerate(names) if 'arm' in n or 'hand' in n or n.startswith(('index','middle','pinky','thumb','ring'))]].sum(axis=1)
    show=((y>h*.708)|(arm[ids[tri]].mean(axis=1)>.25)|((y<h*.49)&(y>h*.028)))
    glb.mesh('skin',base*fac,ids,uv,tri[show],weights,next((A/'skins'/('young_caucasian_'+sex)).glob('*.png')),{k:d*fac for k,d in morphs.items()})
    parts={'eyes':'high-poly','brows':'eyebrow005' if f else 'eyebrow008','lashes':'eyelashes01' if f else 'eyelashes03','hair0':'elvs_reverse_french_braid_bun','hair1':'long01','hair2':'short02','hair3':'ponytail01','glass':'spamrakuen_tbm_glasses_frames_01','top0':'toigo_fisherman_sweater','top1':'toigo_basic_tucked_t-shirt','top2':'elvs_hooded_sweat_jacket1','pants0':'cortu_cargo_pants','pants1':'punkduck_female_tight_jeans' if f else 'punkduck_male_classic_jeans','pants2':'cortu_jeans_shorts','shoe0':'punkduck_comfortable_sneakers','shoe1':'toigo_ankle_boots_'+sex,'shoe2':'punkduck_running_shoes_01'}
    for key,n in parts.items():
        fit,vi,coords,idx,w,tex=proxy(n)
        if key=='eyes':tex=A/'eyes/materials/bluegreen_eye.png'
        v=fit(base);rest=v.copy()
        if key=='pants2':
            cuff=np.clip((.556-v[:,1]/h)*12,0,1)
            v[:,1]-=.8*cuff
            v[:,2]+=np.where(v[:,2]>0,.275,-.245)*cuff
            v[:,0]+=(v[:,0]-.91*np.sign(v[:,0]))*.17*cuff
        if key=='top2':
            v[:,0]*=1-.09*np.clip((.65-v[:,1]/h)*9,0,1)
            v[:,2]*=1-.06*np.clip((.65-v[:,1]/h)*9,0,1)
        if key=='top0' or key=='top1' or key=='top2':
            low=np.clip((.642-v[:,1]/h)*11,0,1)
            v[:,0]*=1+low*np.where(abs(v[:,0])<h*.135,.126 if f else .16,.028)
            v[:,2]+=low*.198*np.where(v[:,2]>0,1,-1)
            if key=='top1':v[:,1]-=low*.72
        if key=='hair1':
            v[:,0]*=1.065
            v[:,1]+=.088*np.clip((v[:,1]-head[1]),0,1)
        if key=='hair2':
            v[:,1]+=.08*np.clip((v[:,1]-head[1]),0,1)
        if key.startswith('pants'):
            v[:,0]+=np.sign(v[:,0])*.009
            trim=np.clip((v[:,1]/h-.516)*19,0,1)
            v[:,0]*=1-trim*.09
            v[:,2]*=1-trim*.086

        face=key.startswith(('hair','eyes','brows','lashes','glass'))
        targets={k:(fit(base+d)-rest)*fac for k,d in morphs.items() if (k in ['weight','muscle'])!=face and (not key.startswith('hair') or k=='face')}
        if face:
            w[:]=0;w[:,names.index('head')]=1
        glb.mesh(key,v*fac,vi,coords,idx,w,tex,targets)
    # A standalone scene for DCC viewers, with the editor wardrobe kept in scene 1.
    import copy
    pr=copy.deepcopy(glb.g['meshes'][0])
    pr['name']='DayLook'
    keep=show&((y>h*.808)|((arm[ids[tri]].mean(axis=1)>.4)&(abs(x)>h*.244))|(y<h*.06))
    pr['primitives'][0]['indices']=glb.acc(tri[keep].flatten(),'H')
    i=glb.add('meshes',pr)
    glb.add('nodes',dict(name='DayLook',mesh=i,skin=0))
    glb.save(out/(sex+'.glb'))
if __name__=='__main__':
    for s in sys.argv[1:] or ['female','male']:make(s)
    (out/'credits.json').write_text(json.dumps(credits,indent=2,ensure_ascii=False))
