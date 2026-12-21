"""Editable single-surface floor textile replacing 47 stacked co-planar inlay panels at sunset only.
In-game mesh uses old Rug's exact local transform. Y scale .030 -> top height < 1mm.
The two feathered selvages use closed tapered twisted 3D geometry, not transparent quads."""
from pathlib import Path
import bpy,math,random
from math import sin,cos,pi
P=Path(__file__).resolve().parent; root=P.parents[1]; out=root/'project/data/sunset55'
bpy.ops.wm.read_factory_settings(use_empty=True)
V=[]; F=[]; tags=[]; u2=[]; cs=[]
def v(x,d,h): V.append((x,-d,h));return len(V)-1
def face(indices,k,col):F.append(tuple(indices));tags.append(k);cs.append(tuple(n/255 for n in col)+(1.,))
W,D=2.42,1.56;xc,dc=-.431,.662
def h(x,d):return .025+.0016*cos(1.7*x)*cos(3*d)+.0007*sin(6*x+2*d)
grid=[]
for j in range(9):
 d=dc+(j/8-.5)*D
 grid.append([v(xc+(i/14-.5)*W,d,h(i/14,j/8)) for i in range(15)])
for j in range(8):
 for i in range(14):face((grid[j][i],grid[j+1][i],grid[j+1][i+1],grid[j][i+1]),55,(255,255,255))
edge=grid[0]+[r[-1] for r in grid[1:]]+list(reversed(grid[-1][:-1]))+[r[0] for r in reversed(grid[1:-1])]
for i,a in enumerate(edge):
 b=edge[(i+1)%len(edge)]; x1,y1,h1=V[a];x2,y2,h2=V[b]
 p=v(x1,-y1,.002);q=v(x2,-y2,.002);face((a,b,q,p),56,(131,103,63))
rng=random.Random(44)
for side in [-1,1]:
 for j in range(46):
  d=dc+((j+.5)/46-.5)*D
  phase=rng.uniform(-1,1);length=.057+.005*cos(j*2.7);r=.0047
  roots=[]
  for t in (0.,.28,1.):
   xm=xc+side*(W/2-.002+t*length);dm=d+t*(.004*cos(j*3.415));mid=.011+.004*(1-t)
   # Oval cord lies on same ground, no upward collision displacement.
   roots.append([v(xm,dm+r*(1-.80*t)*cos(a*2*pi/3+t*phase),mid+.006*(1-.84*t)*sin(a*2*pi/3+t*phase)) for a in range(3)])
  for aa,bb in zip(roots,roots[1:]):
   for k in range(3):
    face((aa[k],bb[k],bb[(k+1)%3],aa[(k+1)%3]) if side>0 else (aa[(k+1)%3],bb[(k+1)%3],bb[k],aa[k]),56,((217,195,152) if j%3 else (192,165,124)))
me=bpy.data.meshes.new('Warp weft and tassels');me.from_pydata(V,[],F);me.update()
ob=bpy.data.objects.new('Weave55',me);bpy.context.collection.objects.link(ob)
uv=me.uv_layers.new(name='SurfaceKind'); uvv=me.uv_layers.new(name='Loom');
col=me.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
uv=me.uv_layers['SurfaceKind'];uvv=me.uv_layers['Loom']
for poly,k,C in zip(me.polygons,tags,cs):
 for i in poly.loop_indices:
  xx,yy,z=V[me.loops[i].vertex_index]
  uv.data[i].uv=(k,0.);uvv.data[i].uv=((xx-xc)/W+.5,1-((-yy-dc)/D+.5));col.data[i].color_srgb=C
me.color_attributes.active_color=col
mat=bpy.data.materials.new('Woven wool, hand-dyed ochre on jade');mat.diffuse_color=(.12,.31,.25,1.);me.materials.append(mat)
mat.use_nodes=True;nt=mat.node_tree;tex=nt.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(out/'kilim55.png'));tex.image.pack();uvnode=nt.nodes.new('ShaderNodeUVMap');uvnode.uv_map='Loom';nt.links.new(uvnode.outputs['UV'],tex.inputs['Vector']);nt.links.new(tex.outputs['Color'],nt.nodes.get('Principled BSDF').inputs['Base Color'])
ob['usage']='Original rug footprint/metres; production .030 Y compresses warp height, leaves One/Foot IK untouched.'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Atelier-55-Jacquard.blend'),compress=True)
# Runtime shares the existing room material (uses real sun/contact); the .blend remains textured for editing.
mat.use_nodes=False
bpy.ops.export_scene.gltf(filepath=str(out/'loom55.glb'),export_materials='EXPORT',export_vertex_color='ACTIVE',export_tangents=False,export_animations=False)
print('Woven rug GLB saved.',flush=True)
