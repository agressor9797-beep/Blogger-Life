import os,bpy
from pathlib import Path
from mathutils.bvhtree import BVHTree
p=Path(__file__).parent
bpy.ops.wm.open_mainfile(filepath=str(p/'Ivory96-Hood.blend'))
o=next(o for o in bpy.data.objects if "Fabric and stitching" in o.name)
m=o.data;N=44;D=10;F=(D+1)*(N+1);L=N*D
# Ensure exact pairing for GLTF triangles: quad diagonal is the same on both fabric surfaces.
verts=[v.co.copy() for v in m.vertices]
weights=[[(g.group,g.weight) for g in v.groups] for v in m.vertices]
gnames=[g.name for g in o.vertex_groups];mats=list(m.materials);uvnames=[u.name for u in m.uv_layers]
faces=[];sources=[];attrs=[]
for poly in m.polygons:
 ids=tuple(poly.vertices)
 if poly.index<L:
  sub=[ids[:3],(ids[0],ids[2],ids[3])]
 elif poly.index<2*L:
  s=tuple(v+F for v in m.polygons[poly.index-L].vertices)
  sub=[(s[2],s[1],s[0]),(s[3],s[2],s[0])]
 else:sub=[ids] # preserve all accessory geometry
 d={v:l for v,l in zip(poly.vertices,poly.loop_indices)}
 for ff in sub:
  faces.append(ff);sources.append([d[v] for v in ff]);attrs.append((poly.material_index,poly.use_smooth))
new=bpy.data.meshes.new("Ivory 96 | triangulated double-layer hood / exact mapped UVs")
new.from_pydata(verts,[],faces);new.update()
for mat in mats:new.materials.append(mat)
for poly,(mat,smooth) in zip(new.polygons,attrs):poly.material_index=mat;poly.use_smooth=smooth
for name in uvnames:
 src=m.uv_layers[name];lay=new.uv_layers.new(name=name)
 for poly,loopids in zip(new.polygons,sources):
  for li,old in zip(poly.loop_indices,loopids):lay.data[li].uv=src.data[old].uv
o.data=new
o.vertex_groups.clear()
for name in gnames:o.vertex_groups.new(name=name)
for k,raw in enumerate(weights):
 for g,w in raw:o.vertex_groups[g].add([k],w,'REPLACE')
assert all(len(poly.vertices)==3 for poly in new.polygons[:4*L])
assert all(set(v-F for v in f.vertices)==set(a.vertices) for a,f in zip(new.polygons[:2*L],new.polygons[2*L:4*L]))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(p/'Ivory96-Hood.blend'),compress=True)
