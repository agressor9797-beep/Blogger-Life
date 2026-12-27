"""Approved White Cozy V3 → Ivory #96 mobile rest-space skin + metrically UV-mapped PBR.
Outputs a standalone authoring blend and raw arrays for Godot (existing One skin bind order).
Build from actual authored geometry; never changes the actor or any baseline source.
"""
import bpy,math,os,sys,struct,json
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
HERE=Path(__file__).resolve().parent
STAGE=HERE.parents[1];ROOT=STAGE.parent;V3=ROOT/'whitecozy-v3'
if not V3.is_dir():V3=STAGE/'authoring/ivory/whitecozy-v3'
ASSET=STAGE/'project/data/ivory96'
def readblocks():
 with open(STAGE/'body.bin','rb') as f:
  a=[]
  for t in (np.float32,np.int32,np.int32,np.float32):
   a.append(np.frombuffer(f.read(struct.unpack('<I',f.read(4))[0]),dtype=t))
  P,F,B,W=a
  names=f.read().decode().splitlines()
 return P.reshape(-1,3),F.reshape(-1,3),B.reshape(-1,4),W.reshape(-1,4),names
P,F,B,W,BONENAMES=readblocks();bi={n:i for i,n in enumerate(BONENAMES)}
PBL=np.column_stack([P[:,0],-P[:,2],P[:,1]])
# Godot's body triangles are clockwise. Nearest triangle is unaffected by reversal,
# and the interpolation references preserve the exact body table order.
bodytree=BVHTree.FromPolygons(PBL.tolist(),F[:,[0,2,1]].tolist(),all_triangles=True)
master=Path(os.environ.get('IVORY_PREVIEW_SOURCE',str(V3/'assembly/White-Cozy-V3-One95-FairCollar.blend')))
bpy.ops.wm.open_mainfile(filepath=str(master));sc=bpy.context.scene
rig=next(o for o in sc.objects if o.type=='ARMATURE')
for ob in list(sc.objects):
 if not ob.name.startswith('One95 Reference | ') and ob!=rig:bpy.data.objects.remove(ob,do_unlink=True)
coll=bpy.data.collections.new('Айвори 96 | мобильная модель');sc.collection.children.link(coll)
initial=set(bpy.data.objects)
parts={
 'IvoryTop':[(V3/'hoodie/WC3-hoodie-mobile.blend','WC3 | mobile hoodie'),(STAGE/'hood/Ivory96-Hood.blend','WC3 | Hood LoD1'),(V3/'hoodie/WC3-hoodie-fair.blend','WC3 Hoodie | tonal seam welts')],
 'IvoryShort':[(V3/'shorts/Shorts-V3-Finished.blend','WC3_Shorts')]
}
# Author's actual cotton shell was fitted and independently collision-tested over Walk02.
# The separate seam welt from the same corrected cage retains the detailed approved seams.
groups={}
for item,files in parts.items():
 obs=[]
 for source,pfx in files:
  with bpy.data.libraries.load(str(source),link=False) as (fr,to):
   to.objects=[s for s in fr.objects if s.startswith(pfx)]
  for o in to.objects:
   if not o or o.type!='MESH':continue
   coll.objects.link(o);o.hide_render=False;o.hide_set(False);o.hide_viewport=False
   wm=o.matrix_world.copy();o.parent=None;o.matrix_world=wm
   for m in list(o.modifiers):o.modifiers.remove(m)
   assert len(o.vertex_groups),'unweighted garment '+o.name
   o['ivory_slot']=item
   obs.append(o)
 for o in list(bpy.data.objects):
  if o.type=='ARMATURE' and o not in initial:bpy.data.objects.remove(o,do_unlink=True)
 groups[item]=obs
sys.path.insert(0,str(V3/'materials'))
from apply_fabrics import make_fabrics,apply_all,STYLES
print('FABRIC',apply_all([ob for obs in groups.values() for ob in obs],make_fabrics()),flush=True)
matids={'cotton':0,'rib':1,'lining':2,'knit':3,'band':4}
def mat_zone(m,item):
 family=m.get('WC3_family','') if m else ''
 if family in matids:return matids[family]
 n=m.name.lower() if m else ''
 if 'shadow' in n or 'bore' in n:return 9
 if 'eyelet' in n:return 8
 if 'aglet' in n:return 10
 if 'braid' in n or 'cord' in n or 'lace' in n:return 7
 return 6 if item=='IvoryShort' else 5
def physical_uv(m,zone):
 if zone>=5:return 1.,1.
 role=[k for k,v in matids.items() if v==zone][0]
 pitch=STYLES[role][3]
 return ((.75 if role=='rib' else 1.)/pitch,(1.55 if role=='rib' else 1.)/pitch)
def conv(v):return (float(v[0]),float(v[2]),-float(v[1]))
def skin(o,vert):
 ws={}
 for g in vert.groups:
  n=o.vertex_groups[g.group].name
  if n in bi and g.weight>1e-6:ws[bi[n]]=float(g.weight)
 p=sorted(ws.items(),key=lambda x:-x[1])[:4]
 assert sum(x[1] for x in p)>.98,(o.name,vert.index,p)
 total=sum(x[1] for x in p);ls=[i for i,w in p];wt=[w/total for i,w in p]
 return (ls+[0]*4)[:4]+(wt+[0.]*4)[:4]
def ref(v):
 h,n,i,d=bodytree.find_nearest(v)
 ids=F[i]
 bary=np.array(poly_3d_calc([Vector(PBL[k]) for k in ids],h))
 bary=np.maximum(0,bary);bary=bary/bary.sum()
 return [int(j) for j in ids]+bary.tolist()+[float(d)]
report={}
for item,obs in groups.items():
 rows=[];inds=[];pieces=[]
 for o in obs:
  m=o.data;m.calc_loop_triangles()
  grain='WC3_Grain' if m.uv_layers.get('WC3_Grain') else (m.uv_layers.active.name if len(m.uv_layers) else '')
  if not grain:
   # Thread-only trim uses a flat color, so trivial safe UV fallback.
   uvmap=m.uv_layers.new(name='Trim | neutral')
   for p in m.polygons:
    for li in p.loop_indices:
     v=m.vertices[m.loops[li].vertex_index]
     uvmap.data[li].uv=(v.co.x+v.co.y,v.co.z)
   grain=uvmap.name
  native_tangent=all(len(p.vertices)<=4 for p in m.polygons)
  if native_tangent:m.calc_tangents(uvmap=grain)
  uvs=m.uv_layers[grain].data
  rm=o.matrix_world.to_3x3();nm=rm.inverted().transposed()
  attrs={v.index:(conv(o.matrix_world@v.co),skin(o,v),ref(o.matrix_world@v.co)) for v in m.vertices}
  registry={};start=len(rows);n0=len(inds)
  for tri in m.loop_triangles:
   poly=m.polygons[tri.polygon_index];z=mat_zone(m.materials[poly.material_index] if len(m.materials) else None,item);sx,sy=physical_uv(None,z)
   # Blender CCW -> Godot CW; actual normal sign preserved.
   lidx=tuple(tri.loops)
   x,y,t=[o.matrix_world@m.vertices[m.loops[li].vertex_index].co for li in lidx]
   assert (y-x).cross(t-x).length>1e-13,(o.name,tri.index,'degenerate')
   for li in (lidx[0],lidx[2],lidx[1]):
    l=m.loops[li];vi=l.vertex_index;pp,ww,rr=attrs[vi];n=conv((nm@m.corner_normals[li].vector).normalized())
    tc=conv((rm@l.tangent).normalized()) if native_tangent else (0.,0.,0.)
    if sum(t*t for t in tc)<.5:
     q=Vector(n);a=q.cross(Vector((0,1,0))) if abs(q.y)<.8 else q.cross(Vector((1,0,0)));tc=tuple(a.normalized())
    # UV in texture image top-left space; tangent handedness flips with V.
    uv=(uvs[li].uv.x*sx,1.-uvs[li].uv.y*sy)
    ts=tc+(-float(l.bitangent_sign) if native_tangent and abs(l.bitangent_sign)>.5 else 1.,)
    key=(vi,z)+tuple(round(a,6) for a in n+ts+uv)
    if key not in registry:
     registry[key]=len(rows)
     rows.append(list(pp+n+ts+uv)+[float(z),0.]+ww+rr)
    inds.append(registry[key])
  if native_tangent:m.free_tangents()
  pieces.append([o.name,len(rows)-start,(len(inds)-n0)//3])
 ar=np.array(rows,np.float32);assert ar.shape[1]==29 and np.isfinite(ar).all(),ar.shape
 out=HERE/(item+'.bin')
 with out.open('wb') as f:
  f.write(struct.pack('<II',len(ar),len(inds)));f.write(ar.astype('<f4').tobytes());f.write(np.asarray(inds,dtype='<u4').tobytes())
 report[item]={'vertices':len(rows),'triangles':len(inds)//3,'pieces':pieces,'byte_stride':116}
 for o in obs:
  mod=o.modifiers.new('One95 | existing game skin','ARMATURE');mod.object=rig
  assert len(o.data.uv_layers)
sc.frame_set(11);sc['Build']="Blogger Life Atelier 96 / Айвори";sc['Notes']="Approved cloth, same original One95 body/hair and named skeleton skin. Low-poly geometry is exported before armature evaluation. Authoring primary UV layout retained."
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(STAGE/'authoring/ivory/Ivory96-Mobile.blend'),compress=True)
(HERE/'mesh-export.json').write_text(json.dumps(report,indent=2,ensure_ascii=False))
print(json.dumps(report,ensure_ascii=False),flush=True)
