"""Bake unambiguous UV material IDs into the existing furniture batch.
Usage: python tools/room63/tag_textiles.py baseline/alcove38.glb project/data/atelier_room/alcove38.glb
Only TEXCOORD_0.x changes; preserves every geometric coordinate, index, color and UV.y.
"""
import sys,json,struct
from pathlib import Path
import numpy as np
def tag(source, target):
    raw=Path(source).read_bytes()
    jl=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+jl]); buf=bytearray(raw[28+jl:])
    def arr(index):
        a=doc['accessors'][index];v=doc['bufferViews'][a['bufferView']]
        n={'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        assert a['componentType']==5126
        return np.ndarray((a['count'],n),'<f4',buf,v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',4*n),4))
    counts={}
    for m in doc['meshes']:
        if m['name'] not in ('WriterDesk','WindowDressing'): continue
        for primitive in m['primitives']:
            a=primitive['attributes'];u=arr(a['TEXCOORD_0']);c=arr(a['COLOR_0'])
            k=u[:,0]; seat=(c[:,1]>c[:,0]) if m['name']=='WriterDesk' else np.ones(len(c),bool)
            # Authored colours distinguish cushion/inner pad from steam-bent oak.
            face=(k==7)&seat; trim=k==8
            counts[m['name']]=[int(face.sum()),int(trim.sum())]
            k[face]=71 if m['name']=='WriterDesk' else 72
            k[trim]=73
            meta=doc['accessors'][a['TEXCOORD_0']]
            if 'min' in meta:meta['min']=u.min(0).tolist()
            if 'max' in meta:meta['max']=u.max(0).tolist()
    assert counts=={'WriterDesk':[1456,864],'WindowDressing':[3762,1988]},counts
    j=json.dumps(doc,ensure_ascii=False,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
    result=struct.pack('<4sIIII',b'glTF',2,28+len(buf)+len(j),len(j),0x4e4f534a)+j+struct.pack('<II',len(buf),0x004e4942)+buf
    Path(target).write_bytes(result); print('Tagged textile vertices:',counts)
if __name__=='__main__':tag(*sys.argv[1:])
