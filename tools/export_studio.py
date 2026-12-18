"""blender -b build/studio/Head.blend -P tools/export_studio.py"""
import bpy,json,struct
from mathutils import Vector,kdtree
from pathlib import Path
src=Path('www/female.glb').read_bytes()
end=20+struct.unpack_from('<I',src,12)[0]
glb=json.loads(src[20:end])
idx=next(m for m in glb['meshes'] if m['name']=='skin')['primitives'][0]['attributes']['POSITION']
acc=glb['accessors'][idx]
start=end+8+glb['bufferViews'][acc['bufferView']].get('byteOffset',0)+acc.get('byteOffset',0)
blocks=bpy.data.objects['skin'].data.shape_keys.key_blocks
basis=blocks['Basis'].data
tree=kdtree.KDTree(len(basis))
for i,v in enumerate(basis):tree.insert(v.co,i)
tree.balance()
names=['Jaw taper','Cheek arch','Nose bridge','Lip bow']
keys=[blocks[n].data for n in names]
delta=[]
for i in range(acc['count']):
    x,y,z=struct.unpack_from('<fff',src,start+i*12)
    if y<1.35:continue
    co,k,d=tree.find(Vector((x,-z,y)))
    assert d<.00001,d
    changes=sum((key[k].co-basis[k].co for key in keys),Vector())
    v=[round(f*100000) for f in (changes.x,changes.z,-changes.y)]
    if any(v):delta.append([i,*v])
curves=[]
for j in range(3):
    for i,sp in enumerate(bpy.data.objects['Fringe '+str(j)].data.splines):
        points=sp.bezier_points
        if len(points)<5 or i%3:continue
        row=[j]
        for p in points:
            x,y,z=p.co
            row.extend([round(f*10000) for f in (x,z,-y)]+[round(100*p.radius)])
        curves.append(row)
print('Studio export:',len(delta),len(curves))
Path('www/studio.json').write_text(json.dumps(dict(delta=delta,curves=curves),separators=(',',':')))
