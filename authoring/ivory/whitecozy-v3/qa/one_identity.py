"""Read-only mesh/camera provenance. Compare world-space rest mesh vertex multisets vs direct original GLB import."""
import bpy,sys,numpy as np, pathlib,json,hashlib
args=sys.argv[sys.argv.index('--')+1:];glb,out=args
def digest(o):
 m=o.data;v=np.empty(len(m.vertices)*3,np.float32);m.vertices.foreach_get('co',v);mw=np.asarray(o.matrix_world);v=np.round((v.reshape(-1,3)@mw[:3,:3].T+mw[:3,3])*1e5).astype('<i4');v=v[np.lexsort(v.T[::-1])];return (len(v),len(m.polygons),hashlib.sha256(v.tobytes()).hexdigest()[:20])
def cls(n):
 n=n.lower()
 if 'studio' in n or 'simulation' in n:return 'studio_or_sim'
 if 'hair' in n:return 'hair'
 if 'fingernail' in n:return 'nails'
 if 'mouth' in n:return 'mouth'
 if 'body' in n:return 'body'
 return 'other'
keep={x:list() for x in ('hair','nails','mouth','body','studio_or_sim','other')}
for o in bpy.context.scene.objects:
 if o.type=='MESH' and cls(o.name) in ('body','mouth','nails','hair'):
  keep[cls(o.name)].append([o.name,o.hide_render,digest(o)])
src={}
old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(pathlib.Path(glb).resolve()));bpy.context.view_layer.update()
for o in set(bpy.data.objects)-old:
 if o.type=='MESH' and cls(o.name) not in ('studio_or_sim','other'):src[cls(o.name)]=digest(o)
res={k:{'source':v,'candidate':[(n,h,d,d==v) for n,h,d in keep[k]]} for k,v in src.items()}
pathlib.Path(out).write_text(json.dumps(res,indent=2));print(json.dumps(res,indent=2))
