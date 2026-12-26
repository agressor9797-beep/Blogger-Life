"""Bake the gradient of authored root-to-tip u, NOT color or new hair geometry.
Usage: python tools/63/hair_gradient63.py SOURCE_PROJECT DESTINATION_PROJECT
Source must be #62. Positions, indices, normals, original UVs are untouched.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
def parse(src):
    blob=src.read_bytes(); n=struct.unpack_from('<I',blob,12)[0]
    return json.loads(blob[20:20+n]),blob[28+n:]
def attr(j,b,k):
    s=j['accessors'][k]; v=j['bufferViews'][s['bufferView']]
    dt=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[s['componentType']])
    count={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[s['type']]
    return np.ndarray((s['count'],count),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+s.get('byteOffset',0),
                      strides=(v.get('byteStride',dt.itemsize*count),dt.itemsize))
def calculate(j,b):
    prim=j['meshes'][0]['primitives'][0]; a=prim['attributes']; p=attr(j,b,a['POSITION']).astype(float)
    uv=attr(j,b,a['TEXCOORD_1']).astype(float); tri=attr(j,b,prim['indices']).reshape(-1,3)
    v=p[tri]; e=v[:,1]-v[:,0]; f=v[:,2]-v[:,0]
    n=np.cross(e,f); area2=np.einsum('ij,ij->i',n,n); area=np.sqrt(area2)
    u=uv[tri,1]; du=u[:,1]-u[:,0]; dv=u[:,2]-u[:,0]
    g=(du[:,None]*np.cross(f,n)+dv[:,None]*np.cross(n,e))/np.maximum(area2[:,None],1e-22)
    # Triangle gradients averaged only within one imported vertex fan (UV seams stay split).
    result=np.zeros_like(p); weights=np.zeros(len(p))
    for k in range(3):
        np.add.at(result,tri[:,k],g*area[:,None]);np.add.at(weights,tri[:,k],area)
    result/=np.maximum(weights[:,None],1.e-14)
    return p,uv,tri,result
def write(j,b,g,dest):
    pr=j['meshes'][0]['primitives'][0]
    if 'COLOR_0' in pr['attributes']:raise ValueError('Input must be unbaked; refusing duplicate.')
    # Signed gradients, units m^-1. Static zones decode to exact zero.
    col=np.pad(np.clip(np.rint(g*8+128),0,255).astype('u1'),((0,0),(0,1)),constant_values=255)
    b=b[:j['buffers'][0]['byteLength']]; b+=b'\0'*(-len(b)%4); start=len(b); b+=col.tobytes()
    j['bufferViews'].append(dict(buffer=0,byteOffset=start,byteLength=col.nbytes,target=34962))
    j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=5121,normalized=True,count=len(g),type='VEC4'))
    pr['attributes']['COLOR_0']=len(j['accessors'])-1;j['buffers'][0]['byteLength']=len(b)
    doc=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();doc+=b' '*(-len(doc)%4)
    whole=struct.pack('<4sII',b'glTF',2,28+len(doc)+len(b))+struct.pack('<II',len(doc),0x4e4f534a)+doc+struct.pack('<II',len(b),0x004e4942)+b
    dest.write_bytes(whole)
if __name__=='__main__':
    a,b=map(Path,sys.argv[1:]); 
    for src in sorted((a/'data/studio').glob('*.glb')):
        j,buf=parse(src);p,uv,tri,g=calculate(j,buf);write(j,buf,g,b/'data/studio'/src.name)
        print(src.name,len(p),'grad-u saturations',np.sum(np.max(np.abs(g),axis=1)>15.8))
