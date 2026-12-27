import bpy,json,sys
from mathutils.bvhtree import BVHTree
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);parts=[next(o for o in bpy.context.scene.objects if o.name.startswith('WC3 | Hood '+x+' ')) for x in ('01','02')];trees=[];result={}
for o in parts:
 v=[(o.matrix_world@q.co).copy() for q in o.data.vertices];f=[tuple(q.vertices) for q in o.data.polygons];fs=list(map(set,f));tree=BVHTree.FromPolygons(v,f);trees.append(tree)
 res=[(i,j) for i,j in tree.overlap(tree) if i<j and not fs[i]&fs[j] and abs(i%72-j%72)<=70];result[o.name]=len(res)
res=[(i,j) for i,j in trees[0].overlap(trees[1]) if abs(i%72-j%72)<=70];result['shell_lining_crossings_rest']=len(res);out.write_text(json.dumps(result,ensure_ascii=False,indent=2));print(result)
