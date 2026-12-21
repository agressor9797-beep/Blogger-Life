"""Offline-only. Blender -b -P bake.py -- receivers.bin sunset54_depth.png Atelier-Sunset-54.blend
Geometry comes from dump_receivers.gd running in real game room. No runtime rays,
screen-space filter, shadow map, quad cast, or additional mobile light is needed.
RGBA channels encode 4 stratified soft shadow distances along the shared light.
"""
from pathlib import Path
import math, struct, sys, zlib
import bpy, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
argv=sys.argv[sys.argv.index('--')+1:]
raw,out,blend=map(Path,argv)
v=np.fromfile(raw,dtype='<f4').reshape(-1,3)
verts,idx=np.unique(v,axis=0,return_inverse=True)
tri=idx.reshape(-1,3)
tree=BVHTree.FromPolygons(verts.tolist(),tri.tolist(),all_triangles=True)
w,h=800,288
x0,x1=-4.54,.79
y0,y1=.60,2.52
z0=-2.43
far=6.9
dx,dy=.73,-.60
D=Vector((dx,dy,1)).normalized()
samples=[(-.008,-.008),(.008,-.008),(-.008,.008),(.008,.008)]
buf=np.zeros((h,w,4),dtype='uint8')
for i in range(h):
    y=y0+(i+.5)*(y1-y0)/h
    for j in range(w):
        x=x0+(j+.5)*(x1-x0)/w
        if not (.67<y<2.48 and (-4.53<x<-2.11 or -1.43<x<.63)):
            continue
        for k,(sx,sy) in enumerate(samples):
            hit,_,_,_=tree.ray_cast(Vector((x+sx,y+sy,z0)),D,far/D.z)
            depth=1. if hit is None else min(1.,max(0.,(hit.z-z0)/far))
            buf[i,j,k]=round(depth*255)
def chunk(tag,b):
    return struct.pack('>I',len(b))+tag+b+struct.pack('>I',zlib.crc32(tag+b)&0xffffffff)
out.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\0'+row.tobytes() for row in buf),9))+chunk(b'IEND',b''))
# Create a relightable, metric Blender source scene with baked-ray receiver setup.
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
vs=verts[:,[0,2,1]].copy();vs[:,1]*=-1
me=bpy.data.meshes.new("Room54 evaluated receiver geometry / metre")
me.from_pydata(vs.tolist(),[],tri[:,::-1].tolist());me.update()
ob=bpy.data.objects.new("Atelier room | game-space bake receivers",me);bpy.context.collection.objects.link(ob)
ob['source_meshes']='Result of dump_receivers.gd, actual apartment. Colour, normal and wardrobe are kept in the separate original authoring masters.'
ld=bpy.data.lights.new("Golden-hour sun direction",type="SUN");ld.energy=1.1;ld.color=(1,.76,.55);ld.angle=math.radians(1.05)
sun=bpy.data.objects.new("Window sun · offline authoring reference",ld);bpy.context.collection.objects.link(sun)
sun.location=(-4.7,4.0,4);sun.rotation_euler=Vector((dx,-1,dy)).to_track_quat('-Z','Y').to_euler()
sc=bpy.context.scene
sc.world.color=(.20,.22,.29)
sc['bake_volume_m']='Projected XY bounds -4.54..0.79 / 0.60..2.52 at Z=-2.43. Four distances (RGBA), quantization <=2.71 cm; no run-time render pass.'
sc['runtime_asset']='res://data/sunset54/sun_depth.png'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
print('BAKE:',len(tri),'triangles',len(verts),'unique vertices;',w,h,'pixels;',int(np.count_nonzero(buf)),'ray hits/escapes')
