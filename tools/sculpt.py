"""Rebuild both CC0 MakeHuman heads with Blender and refit the expression library.
blender -b --factory-startup --threads 2 --python-exit-code 1 --python tools/sculpt.py -- old/www www
"""
import sys
import json
import struct
from pathlib import Path
import bpy
import bmesh
import numpy as np


def smooth(a, b, x):
    u = np.clip((x - a) / (b - a), 0., 1.)
    return u * u * (3 - 2 * u)


def sculpt(points, male):
    """Continuous deformation in head space (mm), also applied to lashes and eye sockets."""
    center = np.array([0, 1.601, .047] if male else [0, 1.469, .041])
    p = (points - center) * 1000
    x, y, z = p.T
    r = abs(x)
    side = np.sign(x)
    front = smooth(24, 77, z) * smooth(-110, -74, y) * smooth(118, 76, y)
    def brush(cx, cy, rx, ry):
        return np.exp(-(((r-cx)/rx)**2 + ((y-cy)/ry)**2))
    # Mandibular angle, chin projection, malar pads and nasolabial plane.
    jaw = smooth(7, -56, y) * smooth(-93, -72, y)
    cheek = brush(43, 0, 24, 21)
    dx = r * jaw * (.055 if male else -.155) + (2.1 if male else 2.8) * cheek
    dx -= r * brush(0, -63, 39, 19) * (.02 if male else .067)
    dy = (2. if male else 7.) * smooth(3, -69, y) + 2.6 * cheek
    dz = (2.2 if male else 2.2)*cheek + (2 if male else -2)*brush(0,-65,30,16)
    dz += (1.7 if male else 3.)*brush(31,-26,14,19)
    # A shorter bridge, rounded tip and finer alae.
    nose = brush(0, -1, 21, 21)
    dx -= (0.10 if male else .145)*r*nose
    dy += (1.3 if male else 4.)*nose
    dz -= (3. if male else 4.2) * brush(0, 9, 14, 24)
    dz += 1.4*brush(0,-1,7,6)
    # Cupid's bow, volume of the vermilion and mouth corners.
    v = y + (36 if male else 35)
    lip = np.exp(-((r/29)**4 + (v/14)**2))
    dx += (.061 if male else -.046) * r*lip
    dy += (.14 if male else .24)*v*lip + (2.9 if male else 1.7)*brush(24,-35,7,8)
    dz += (1.5 if male else 2.85)*lip + .94*brush(6,-30,4,3.8)
    # Open the lids around the globe, lift outer canthi, soften the glabella.
    cx, cy = (32,40) if male else (30,30)
    ex, ey = r-cx, y-cy
    orbit = smooth(0, 13, r)*smooth(40, 16, abs(ex))*smooth(46, 9, abs(ey))
    dx += orbit * ((.158 if male else .175)*ex + (1. if male else 2.25))
    dy += orbit * ((.23 if male else .255)*ey + ex*(.066 if male else .105) - (3 if male else 1.35))
    dz += orbit * (1.6 if male else 1.3)
    dy += (2.6 if male else 2.3)*brush(16,cy+14,11,7)
    dz -= (2.5 if male else 3.2)*brush(19,cy+16,22,10)
    offset = np.stack((side*dx, dy, dz),axis=1)*front[:,None]
    return (points + offset*.001).astype('f')


def remesh(old, tri, day, layers):
    """Blender interpolates per-point UV, occlusion and relative shape key data.
    Mark preview triangles before subdivision so the DCC scene stays dressed."""
    mesh = bpy.data.meshes.new('Portrait')
    mesh.from_pydata(old.tolist(), [], tri.tolist())
    selected = {tuple(t) for t in day}
    mesh.polygons.foreach_set('material_index',np.array([tuple(t) in selected for t in tri], 'i'))
    assert sum(poly.material_index for poly in mesh.polygons) == len(day)
    for k, data in layers.items():
        attr = mesh.attributes.new(str(k), 'FLOAT_VECTOR', 'POINT')
        vec = np.zeros_like(old)
        vec[:, :data.shape[1]] = data
        attr.data.foreach_set('vector', vec.ravel())
    bm = bmesh.new()
    bm.from_mesh(mesh)
    def detail(v):
        x,y,z = v.co
        return eye_y - .093 < y < eye_y + .093 and z > eye_z + .034
    edges = [e for e in bm.edges if all(detail(v) for v in e.verts)]
    bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts)>3])
    bm.to_mesh(mesh)
    bm.free()
    n = len(mesh.vertices)
    pos = np.zeros((n,3),'f')
    mesh.vertices.foreach_get('co',pos.ravel())
    assert np.allclose(old,pos[:len(old)])
    tri = np.zeros((len(mesh.polygons),3),'i')
    mesh.loops.foreach_get('vertex_index',tri.ravel())
    visible = np.zeros(len(tri),'i')
    mesh.polygons.foreach_get('material_index',visible)
    for k, a in layers.items():
        v = np.empty_like(pos)
        mesh.attributes[str(k)].data.foreach_get('vector',v.ravel())
        layers[k] = v[:, :a.shape[1]]
        assert np.allclose(a,layers[k][:len(a)])
    bpy.data.meshes.remove(mesh)
    return pos, tri, tri[visible==1]


def welded(positions,tri):
    _, remap = np.unique(positions,axis=0,return_inverse=True)
    remap = remap.ravel()
    return remap,remap[tri]


def relax(reference,tri):
    remap, faces = welded(reference,tri)
    i,j = faces.ravel(),np.roll(faces,1,axis=1).ravel()
    n = np.bincount(i,minlength=int(remap.max()+1)).clip(1)
    x,y,z = reference.T
    # Lower the influence on the lip seam and eyelid rim, pin the open neckline.
    amount = smooth(.093,.066,abs(y-eye_y))*smooth(.034,.056,z)
    amount *= .43 - .29*smooth(.012,.002,abs(y-eye_y-.033)) - .24*smooth(.011,.002,abs(y-eye_y+.033))
    def soften(p):
        coords = np.zeros((len(n),3))
        coords[remap] = p
        for _ in range(2):
            avg = np.stack([np.bincount(i,c[j],minlength=len(n)) for c in coords.T],axis=1)/n[:,None]
            coords[remap] += ((avg-coords)[remap]*amount[:,None])
        return coords[remap].astype('f')
    return soften


def normals(p,tri,original):
    remap, faces = welded(p,tri)
    a,b,c = p[tri].transpose(1,0,2)
    fn = np.cross(b-a,c-a)
    out = np.zeros_like(p)
    for col in faces.T:
        np.add.at(out,col,fn)
    out = out[remap]
    length = np.linalg.norm(out,axis=1)
    ok = length > 1e-12
    out[ok] /= length[ok,None]
    out[~ok] = original[~ok]
    return out


class File:
    def __init__(self,path):
        data = path.read_bytes()
        count = struct.unpack_from('<I',data,12)[0]
        self.g = json.loads(data[20:20+count])
        self.chunks = [data[28+count+v.get('byteOffset',0):28+count+v.get('byteOffset',0)+v['byteLength']]
                       for v in self.g['bufferViews']]
        self.parts = {m['name']:m['primitives'][0] for m in self.g['meshes']}

    def array(self,k,update=None):
        a = self.g['accessors'][k]
        dtype = {5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
        b = a['bufferView']
        if update is None:
            return np.frombuffer(self.chunks[b],dtype).reshape(a['count'],-1)
        if dtype=='<u2':
            assert update.max()<65535
        v = np.array(update,dtype=dtype)
        assert np.isfinite(v).all()
        self.chunks[b]=v.tobytes()
        a['count']=len(v)
        if 'min' in a:
            a['min']=v.reshape(len(v),-1).min(axis=0).tolist()
            a['max']=v.reshape(len(v),-1).max(axis=0).tolist()

    def save(self,path):
        blob = bytearray()
        for v,chunk in zip(self.g['bufferViews'],self.chunks):
            v.update(byteOffset=len(blob),byteLength=len(chunk))
            blob.extend(chunk)
            blob.extend(b'\0'*(-len(blob)%4))
        self.g['buffers'][0]['byteLength']=len(blob)
        self.g['asset']['generator']='Blogger Life • Blender portrait sculpt 0.6'
        js=json.dumps(self.g,separators=(',',':')).encode()
        js+=b' '*(-len(js)%4)
        path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(blob),len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob)


source,destination = map(Path,sys.argv[sys.argv.index('--')+1:])
assert source.resolve()!=destination.resolve()
for male,name in enumerate(('female.glb',)):
    eye_y,eye_z = (1.601,.047) if male else (1.469,.041)
    asset = File(source/name)
    io = asset.array
    for part in ('skin','eyes','lashes','brows'):
        mesh = asset.parts[part]
        at = mesh['attributes']
        old = io(at['POSITION'])
        tri = io(mesh['indices']).reshape(-1,3)
        targets = {t['POSITION']:io(t['POSITION']) for t in mesh['targets']}
        norm = io(at['NORMAL'])
        soften = lambda x:x
        if part=='skin':
            day = asset.parts['DayLook']['indices']
            layers = {k:io(k) for k in [at['NORMAL'],at['COLOR_0'],at['TEXCOORD_0'],*targets]}
            n = len(old)
            old,tri,preview = remesh(old,tri,io(day).reshape(-1,3),layers)
            print(name,n,'->',len(old),'verts',len(tri),'triangles')
            norm = layers[at['NORMAL']]
            for k in ('COLOR_0','TEXCOORD_0'):
                io(at[k],layers[at[k]])
            targets = {k:layers[k] for k in targets}
            io(mesh['indices'],tri.ravel())
            io(day,preview.ravel())
            head = next(i for i,j in enumerate(asset.g['skins'][0]['joints']) if asset.g['nodes'][j]['name']=='head')
            for k,bone in [('JOINTS_0',head),('WEIGHTS_0',1)]:
                extra = np.zeros((len(old)-n,4))
                extra[:,0]=bone
                io(at[k],np.vstack([io(at[k]),extra]))
            soften = relax(old,tri)
        new = soften(sculpt(old,male))
        io(at['POSITION'],new)
        io(at['NORMAL'],normals(new,tri,norm) if part in ('skin','eyes') else norm)
        for k,delta in targets.items():
            io(k,soften(sculpt(old+delta,male))-new)
    asset.g["scenes"] = [asset.g["scenes"][1]]
    asset.g["scene"] = 0
    asset.save(destination/name)
