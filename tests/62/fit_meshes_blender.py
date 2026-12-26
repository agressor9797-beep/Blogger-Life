"""Measure as-authored garment vs source One mesh in common glTF coordinates; supplementary, not a visual test."""
import bpy, sys, json, statistics, math
from mathutils.bvhtree import BVHTree
from mathutils import Vector
from pathlib import Path
src=Path(sys.argv[sys.argv.index('--')+1]);bpy.ops.wm.read_factory_settings(use_empty=True)
def load(p):
 b=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(p));return [o for o in bpy.data.objects if o not in b]
base=load(src/'data/one.glb');out=load(src/'data/rehearsal62/outfit.glb')
body=next(o for o in base if o.name=='body');b=body.data;b.calc_loop_triangles()
BV=BVHTree.FromPolygons([body.matrix_world@v.co for v in b.vertices],[tuple(f.vertices) for f in b.loop_triangles],all_triangles=True)
rep={}
for o in sorted(out+[next(o for o in base if o.name=='sneakers')],key=lambda o:o.name):
 if o.type!='MESH' or o.name not in ['RehearsalTop','RehearsalLeggings','RehearsalShoes','sneakers']:continue
 wt=[];ips=[0,0,0,0,0];d=[];worst=[];others=[];strand_verts=0
 for v in o.data.vertices:
  groups=[g.weight for g in v.groups if g.weight>.00001]; ips[min(len(groups),4)]+=1;wt.append(abs(sum(groups)-1))
  pos=o.matrix_world@v.co; point,norm,idx,dist=BV.find_nearest(pos)
  if not point:continue
  # The nearest body face normal is an orientation-based point test (not proof of surface intersections).
  signed=(pos-point).dot(norm)*1000.;d.append(signed)
  if signed<-2:worst.append([round(x,3) for x in pos])
 d.sort();n=len(d)
 rep[o.name]={'v':n,'4influences_max':ips,'weights_error':max(wt),'rest_signed_mm_p01/p05/p50':[round(d[int(x*(n-1))],2) for x in [.01,.05,.5]],'v_under_-2mm':len(worst),'deepest':round(d[0],2),'sample_under_2mm':worst[::max(1,len(worst)//5)][:5]}
print('REST_GARMENT_FIT',json.dumps(rep,ensure_ascii=False))
