"""Tailored finishing: slightly broader high waistband and leg-edge stitches,
following existing grade seam. Original verified shell dimensions preserved.
Only tonal fabric/stitch distinction and exterior 1.0–1.2 mm welts added.
"""
import bpy,math,os,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
rt=Path.cwd();base=rt/'whitecozy-v3/shorts'
bpy.ops.wm.open_mainfile(filepath=str(base/'Shorts-V3.blend'))
sc=bpy.context.scene
col=bpy.data.collections['WC3_Shorts_Final']
o=next(a for a in col.objects if 'four-panel' in a.name);m=o.data
with bpy.data.libraries.load(str(base/'Shorts-Pattern-and-Cloth.blend')) as (src,dst):
 dst.meshes=[q for q in src.meshes if 'four-panel' in q]
orig=dst.meshes[0]
assert len(orig.vertices)==len(m.vertices)
init=np.array([v.co[:] for v in orig.vertices])
pats={v.index:i for i,v in enumerate(m.vertices)}
# Mark the entire 40mm facing in its original material slot by pre-sim row.
for p in m.polygons:
 if np.mean(init[list(p.vertices),2])>.990:p.material_index=1
# Create flat narrow welts on top of existing seam lines. Each profile is only
# 2.5mm wide × 0.8mm tall. Ends roll down smoothly into the garment shell.
th=bpy.data.materials.get('WC3_Thread');bs=th.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.645,.66,.68,1);bs.inputs['Roughness'].default_value=.73
th.diffuse_color=(.645,.66,.68,1)
band=bpy.data.materials.get('WC3_Band');bs=band.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.70,.72,.74,1);band.diffuse_color=(.70,.72,.74,1)
# Original stitch is below visible threshold. Move to seam and widen.
for q in list(col.objects):
 if any(a in q.name for a in ['waist joining seam','twin needle']):bpy.data.objects.remove(q,do_unlink=True)
def sorted_ring(ids,sign=None):
 p=init[ids]
 cx=0 if sign is None else .5*(p[:,0].min()+p[:,0].max())
 cy=.5*(p[:,1].min()+p[:,1].max())
 ang=np.arctan2(p[:,0]-cx,-(p[:,1]-cy))
 return [int(ids[i]) for i in np.argsort(ang)]
def vgs(obj,ids,nv):
 # Use exact underlying vertex influences on each section, ensuring welt remains sewn.
 mapping={}
 for a,g in enumerate(o.vertex_groups):mapping[a]=obj.vertex_groups.new(name=g.name)
 for j,idx in enumerate(ids):
  for g in m.vertices[idx].groups:mapping[g.group].add(list(range(j*nv,(j+1)*nv)),g.weight,'REPLACE')
 obj.modifiers.new('One | original game skeleton','ARMATURE')
def newwelt(name,ids,width,height,material,rounds=False):
 vs=[];fs=[];uv=[];nseg=len(ids)
 prof=[(-.5,.00025),(-.28,height*.65),(0,height),(.28,height*.65),(.5,.00025)]
 kmax=len(prof)
 for j,idx in enumerate(ids):
  p=m.vertices[idx].co.copy();n=m.vertices[idx].normal.copy().normalized()
  t=(m.vertices[ids[(j+1)%nseg]].co-m.vertices[ids[(j-1)%nseg]].co).normalized()
  side=t.cross(n).normalized()
  for a,h in prof:vs.append(p+side*a*width+n*h)
 for i in range(nseg):
  j=(i+1)%nseg
  for a in range(kmax-1):
   fs.append([i*kmax+a,j*kmax+a,j*kmax+a+1,i*kmax+a+1][::-1]);uv.append([(a/(kmax-1),i/nseg),(a/(kmax-1),(i+1)/nseg),((a+1)/(kmax-1),(i+1)/nseg),((a+1)/(kmax-1),i/nseg)][::-1])
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs);mesh.update()
 q=bpy.data.objects.new(name,mesh);col.objects.link(q);mesh.materials.append(material)
 for p in mesh.polygons:p.use_smooth=True
 uvmap=mesh.uv_layers.new(name='WC3 trim')
 for p,coords in zip(mesh.polygons,uv):
  for li,co in zip(p.loop_indices,coords):uvmap.data[li].uv=co
 vgs(q,ids,kmax)
 q['purpose']='Tailored folded trim, following original skinned seam ring. Zero-thickness game-visible face only.'
 return q
ids=np.where((init[:,2]>=.98999)&(init[:,2]<=.99251))[0];assert len(ids)==96,len(ids);ids=sorted_ring(ids)
newwelt('WC3_Shorts | 40mm waistband flatlock',ids,.0025,.0012,th)
# Leg edges are already folded; surround their finishing lines with a slightly raised soft welt.
for s in [-1,1]:
 for j,(z,wi,he) in enumerate([(.7214,.00145,.00092),(.7245,.0008,.0006)]):
  # Each side was drafted bottom-up in 64-vertex sections until the leg/gusset join.
  first=np.where(init[:,0]*s>1e-5)[0][0]
  ids=list(range(first+64*(j+2),first+64*(j+3)))
  assert all(init[i,0]*s>0 and abs(init[i,2]-z)<.001 for i in ids),(first,j,init[ids].min(0),init[ids].max(0))
  ids=sorted_ring(ids,s)
  newwelt(f'WC3_Shorts | leg {s} twin stitch {j+1}',ids,wi,he,th)
# Existing center seam remains subtle: it's not designed to dominate silhouette.
# No other surfaces are changed.
bpy.data.meshes.remove(orig)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Shorts-V3-Finished.blend'),compress=True)
print('final shorts',sum(len(q.data.vertices) for q in col.objects),sum(sum(p.loop_total-2 for p in q.data.polygons) for q in col.objects))
