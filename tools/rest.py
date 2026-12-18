"""Store bind XY in UV2 and depth in green. AO remains in red."""
import json,struct,numpy as np
from pathlib import Path
for name in ['female','shorts','silk','f-hair16','f-top10']:
 path=Path('studio/data',name+'.glb')
 data=path.read_bytes()
 size=struct.unpack_from('<I',data,12)[0]
 g=json.loads(data[20:20+size])
 blob=bytearray(data[28+size:])
 def read(i):
    a=g['accessors'][i]
    b=g['bufferViews'][a['bufferView']]
    return np.frombuffer(bytes(blob[b['byteOffset']:b['byteOffset']+b['byteLength']]),'f').reshape(a['count'],-1)
 def write(a):
    g['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=a.nbytes))
    blob.extend(a.tobytes())
    g['accessors'].append(dict(bufferView=len(g['bufferViews'])-1,componentType=5126,type='VEC2',count=len(a)))
    return len(g['accessors'])-1
 for m in g['meshes']:
    a=m['primitives'][0]['attributes']
    if 'TEXCOORD_1' in a or m['name']=='DayLook':continue
    v=read(a['POSITION'])
    a['TEXCOORD_1']=write(v[:,:2])
    if 'COLOR_0' not in a:
     a['COLOR_0']=write(np.ones_like(v))
     g['accessors'][-1]['type']='VEC3'
    c=g['accessors'][a['COLOR_0']]
    b=g['bufferViews'][c['bufferView']]
    values=read(a['COLOR_0']).copy()
    values[:,1]=v[:,2]+.35
    blob[b['byteOffset']:b['byteOffset']+b['byteLength']]=values.tobytes()
 g['buffers'][0]['byteLength']=len(blob)
 js=json.dumps(g,separators=(',',':')).encode()
 js+=b' '*(-len(js)%4)
 path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(blob),len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
