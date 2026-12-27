"""Generate companion mobile geometry using only the already posed/fitted 5208-quad canonical cage.
No render subdivision. Two-turn edge ribbons thread into openings instead of a duplicate hidden interior shell."""
import bpy,bmesh,numpy as np,os
from mathutils import Vector
here=os.path.dirname(os.path.abspath(__file__))
src=os.path.join(here,'WC3-hoodie-fair.blend');bpy.ops.wm.open_mainfile(filepath=src);sc=bpy.context.scene
o=next(o for o in bpy.data.objects if 'shell and cuffs' in o.name)
for ck in list(o.modifiers):o.modifiers.remove(ck)
for other in list(bpy.data.objects):
 if other!=o:bpy.data.objects.remove(other,do_unlink=True)
m=o.data;bm=bmesh.new();bm.from_mesh(m);bm.normal_update();deform=bm.verts.layers.deform.verify();uv=bm.loops.layers.uv.verify()
# Keep primary pattern charts. Two folded bands, per opening: outer (1 mm thick), inner (4 mm deep).
bedges=[e for e in bm.edges if e.is_boundary];base={v for e in bedges for v in e.verts}
def asdict(v):return {g:x for g,x in v[deform].items()}
dupes={}
for v in base:
 nr=v.normal.normalized();inside=sum((e.other_vert(v).co-v.co for e in v.link_edges if not e.is_boundary),Vector()).normalized()
 c1=v.co-nr*.00110+inside*.00035;c2=v.co-nr*.00135+inside*.0040;p=bm.verts.new(c1);q=bm.verts.new(c2);weights=asdict(v)
 for vv in (p,q):
  for g,a in weights.items():vv[deform][g]=a
 dupes[v]=(p,q)
for e in bedges:
 loop=e.link_loops[0];v0=loop.vert;v1=loop.link_loop_next.vert;f0=loop.face
 p0,q0=dupes[v0];p1,q1=dupes[v1]
 for strip,st,shift in [((v1,v0,p0,p1),.0,.00115),((p1,p0,q0,q1),.00115,.006)]:
  f=bm.faces.new(strip);f.smooth=True;f.material_index=f0.material_index
  u0=loop[uv].uv.copy();u1=loop.link_loop_next[uv].uv.copy();perp=(u1-u0).normalized();perp.rotate(__import__('mathutils').Matrix.Rotation(1.57079632679,2))
  for li,xx in zip(f.loops,[u1+perp*st,u0+perp*st,u0+perp*shift,u1+perp*shift]):li[uv].uv=xx
bm.normal_update();bm.to_mesh(m);bm.free();m.update();m.calc_loop_triangles()
o.name='WC3 | mobile hoodie : shell, cuffs and 1 mm edge turns'
bpy.context.preferences.filepaths.save_version=0
o['render_subdivision']=False;o['mobile_mesh_triangle_count']=len(m.loop_triangles)
print('mobile shell',len(m.vertices),'vertices',len(m.loop_triangles),'triangles',len(m.materials),'slots')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here,'WC3-hoodie-mobile.blend'),compress=True)
