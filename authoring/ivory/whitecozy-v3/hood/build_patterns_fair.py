"""Reconstruct metric paired pattern pieces (mm, seam-line) from the garment's clean quad cage.
Blender's Least Squares Conformal Mapping unfolds each sewn side. Cotton stretch makes a purely
isometric flattening generally impossible; we report edge-strain, not manufacturing guarantees.
"""
from pathlib import Path
import bpy,math,numpy as np
from mathutils import Vector
from collections import defaultdict
here=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here/'Hood-trims-One95-FairCollar.blend'))
shell=next(o for o in bpy.data.objects if o.name.startswith('WC3 | Hood 01'))
lining=next(o for o in bpy.data.objects if o.name.startswith('WC3 | Hood 02'))
N=72;D=18;U=N+1
shell.data.uv_layers.active.name='Tailor orientation grid'
uv=shell.data.uv_layers.new(name='Sewn Hood / metric unwrap');shell.data.uv_layers.active=uv
for e in shell.data.edges:e.use_seam=all(v%U==N//2 for v in e.vertices)
for o in bpy.data.objects:o.select_set(False)
shell.select_set(True);bpy.context.view_layer.objects.active=shell
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.unwrap(method='ANGLE_BASED',fill_holes=True,correct_aspect=False,margin=.018)
bpy.ops.object.mode_set(mode='OBJECT');me=shell.data
uv=me.uv_layers['Sewn Hood / metric unwrap']
# Translate mirror panels to metric space and retain actual perimeter/cutting line. 
uvs=[{},{}]
for p in me.polygons:
 s=int(p.index%N>=N//2)
 for li in p.loop_indices:uvs[s][me.loops[li].vertex_index]=uv.data[li].uv.copy()
# Estimate metric scale minimizing panel edge length strain by robust median area-adjusted ratio
# Blender unwrap islands pack together with shared constant scale throughout.
starts=[0,N//2]
lens=[];pieces=[]
for side in range(2):
 i0=starts[side];i1=i0+N//2
 tile=uvs[side];u0=min(c.x for c in tile.values());v0=min(c.y for c in tile.values())
 ome=[q for q in me.edges if all(idx in tile for idx in q.vertices)]
 den=[]
 for e in ome:
  i,j=e.vertices;l3=(me.vertices[i].co-me.vertices[j].co).length;l2=(tile[i]-tile[j]).length
  if l2>1.e-6 and l3>.001:den.append(l3/l2)
 f=float(np.median(den));raw={i:Vector(((p.x-u0)*f,(p.y-v0)*f)) for i,p in tile.items()}
 # Align neck baseline towards right to display three useful pattern notches.
 ref=raw[i1]-raw[i0];c=math.cos(-math.atan2(ref.y,ref.x));ss=math.sin(-math.atan2(ref.y,ref.x))
 raw={i:Vector((c*q.x-ss*q.y,ss*q.x+c*q.y)) for i,q in raw.items()}
 if np.mean([p.y for p in raw.values()])<0:raw={i:Vector((p.x,-p.y)) for i,p in raw.items()}
 minx=min(p.x for p in raw.values());miny=min(p.y for p in raw.values());raw={i:Vector((p.x-minx+.02+side*.56,p.y-miny+.02)) for i,p in raw.items()};pieces.append(raw)
 inds=list(range(i0,i1+1))+[j*U+i1 for j in range(1,D+1)]+[D*U+i for i in range(i1-1,i0-1,-1)]+[j*U+i0 for j in range(D-1,0,-1)]
 lens.append(inds)
 print('Panel',side,'med edge stretch MAE %, P95',np.percentile(np.abs(np.array(den)/f-1)*100,[50,95]),'face rim 3D cm',100*sum((me.vertices[D*U+i+1].co-me.vertices[D*U+i].co).length for i in range(i0,i1)))
q=lining.data.uv_layers.new(name='Sewn Hood / metric unwrap')
for p in lining.data.polygons:
 side=int(p.index%N>=N//2)
 for li in p.loop_indices:q.data[li].uv=uvs[side][lining.data.loops[li].vertex_index]
lining.data.uv_layers.active=q
dst=bpy.data.collections.get('WC3 Hood / patterns') or bpy.data.collections.new('WC3 Hood / patterns')
if not dst.users: bpy.context.scene.collection.children.link(dst)
svgs=[]
for side,raw in enumerate(pieces):
 new=bpy.data.meshes.new('Unfolded hood draft')
 origs=sorted(raw);ixmap={k:i for i,k in enumerate(origs)}
 faces=[tuple(ixmap[i] for i in p.vertices) for p in me.polygons if int(p.index%N>=N//2)==side]
 new.from_pydata([(*raw[k],0) for k in origs],[],faces);new.update()
 ob=bpy.data.objects.new('Pattern | Hood '+('right' if side==0 else 'left')+' (no seam allowance)',new);dst.objects.link(ob)
 ob['metric']="m; sewing line without seam allowance";ob['sewn_to']="Front lap; neckline; opposite crown; folded opening"
 ids=lens[side]
 pts=[(raw[i].x*1000,raw[i].y*1000) for i in ids];d='M '+' L '.join(f'{x:.2f} {y:.2f}' for x,y in pts)+' Z'
 svgs+=['<path d="'+d+'" stroke="#333" stroke-width=".7" fill="#eaf0f2"/>']
 for raw_id in [starts[side],starts[side]+N//2,(D//2)*U+starts[side]+(N//2 if side==0 else 0),D*U+starts[side]+N//4]:
  pt=raw[raw_id]*1000;svgs+=['<circle cx="%.2f" cy="%.2f" r="1.6" fill="#168377"/>'%(pt.x,pt.y)]
dst.hide_render=True;dst.hide_viewport=True
# Actual-size vector pattern in mm and a metric scale bar; no suggestion this is production graded.
maxx=int(max(p.x for raw in pieces for p in raw.values())*1000+25);maxy=int(max(p.y for raw in pieces for p in raw.values())*1000+36)
(here/'Hood-paired-panels-FairCollar-mm.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{maxx}mm" height="{maxy}mm" viewBox="0 0 {maxx} {maxy}"><rect width="100%" height="100%" fill="white"/>'+''.join(svgs)+f'<path d="M20 {maxy-18} h100" stroke="#333" stroke-width="1"/><text x="20" y="{maxy-9}" font-size="5" font-family="sans-serif">100 mm | White Cozy III / hood seam lines only, no allowances</text></svg>')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/'Hood-editable-patterns-One95-FairCollar.blend'),compress=True)
