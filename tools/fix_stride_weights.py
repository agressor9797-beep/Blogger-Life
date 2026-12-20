"""Build a small correction dictionary for the original unmodified Stride mesh.
Weld connected triangle components across materials and select the side by
median rest X. Only mixed right/left foot-family skin weights are redirected.
Run in source root: python tools/fix_stride_weights.py
"""
import struct, json, pathlib
import numpy as np

path = pathlib.Path('project/data/kit.glb')
buf = path.read_bytes()
n = struct.unpack_from('<I', buf, 12)[0]
gltf = json.loads(buf[20:20+n])
data = memoryview(buf)[28+n:]
stride = next(n for n in gltf['nodes'] if n.get('name') == 'Stride')
joints = [gltf['nodes'][j]['name'] for j in gltf['skins'][stride['skin']]['joints']]
primitives = gltf['meshes'][stride['mesh']]['primitives']

def accessor(i):
    a = gltf['accessors'][i]
    v = gltf['bufferViews'][a['bufferView']]
    dtype = {5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
    ncol = {'SCALAR':1, 'VEC3':3, 'VEC4':4}[a['type']]
    offset = v.get('byteOffset',0) + a.get('byteOffset',0)
    size = np.dtype(dtype).itemsize
    return np.ndarray((a['count'],ncol),dtype,buffer=data,offset=offset,
                      strides=(v.get('byteStride',size*ncol),size))

parent = {}
def find(v):
    while v != parent[v]:
        parent[v]=parent[parent[v]]
        v=parent[v]
    return v

def union(a,b):
    qa,qb=find(a),find(b)
    if qa!=qb:
        parent[qb]=qa

meshes=[]
for pr in primitives:
    att=pr['attributes']
    pos=accessor(att['POSITION'])
    pts=[tuple(map(int, np.round(p.astype('float64')*100000))) for p in pos]
    for p in pts:
        parent.setdefault(p,p)
    tri=accessor(pr['indices']).reshape((-1,3))
    for i,j,k in tri:
        union(pts[i],pts[j])
        union(pts[i],pts[k])
    meshes.append((gltf['materials'][pr['material']]['name'],pts,accessor(att['JOINTS_0']),accessor(att['WEIGHTS_0'])))
roots={}
for v in parent:
    roots.setdefault(find(v),[]).append(v[0])
sides = {q:'L' if np.median(x)>0 else 'R' for q,x in roots.items()}
assert all(np.median(x)!=0 for x in roots.values())
index = {}
for material,pts,js,ws in meshes:
    changed = 0
    for p,ji,wi in zip(pts,js,ws):
        side = sides[find(p)]
        if any(w>0 and joints[j].split('.')[0] in {'Foot','Shin','Thigh','Knee'} and not joints[j].endswith(side) for j,w in zip(ji,wi)):
            index[','.join(map(str,p))] = side
            changed += 1
    print(material,len(pts),changed)
print("welded components",len(roots),"corrected unique vertices",len(index))
assert len(index)>100
pathlib.Path('project/data/stride_skin_corrections.json').write_text(json.dumps(index,sort_keys=True,separators=(',',':'))+'\n')
