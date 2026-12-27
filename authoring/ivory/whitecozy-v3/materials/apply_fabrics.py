"""White Cozy III — Blender lookdev and metric UV calibration.
Run in assembled scene:
 import sys; sys.path.insert(0,".../whitecozy-v3/materials")
 from apply_fabrics import make_fabrics, apply_all
 fabrics=make_fabrics(); print(apply_all(objects=garment_objects,fabrics=fabrics))
Does not edit the One mesh; pass garment objects. Only known textile placeholders
are replaced. Trims and hardware keep their assigned materials; primary UV is
never rewritten. Secondary WC3_Grain carries repeat scale in metres.
"""
from pathlib import Path
import math
import bpy
import numpy as np
from mathutils import Vector
BASE=Path(__file__).resolve().parent
GRAIN='WC3_Grain'
# Explicit linear-light white values. A knit's identity is not a colour trick:
# different yarn scales, micro-normal, roughness, slight fibre sheen, no coat.
STYLES={
 'cotton':('WC3_Cotton','cotton',(.82,.813,.8),.0144,.54,.27,.39),
 'lining':('WC3_Lining','cotton',(.743,.744,.746),.012,.38,.20,.38),
 'rib':('WC3_Rib','cotton',(.779,.78,.775),.0144,.73,.23,.39),
 'knit':('WC3_Knit','knit',(.792,.80,.809),.0136,.43,.16,.40),
 'band':('WC3_Band','knit',(.70,.71,.72),.0136,.40,.12,.40)}
def image_for(kind,suffix):
 stem='WC3_'+kind.title()+'_'+suffix
 img=bpy.data.images.get(stem)
 if img is None:
    img=bpy.data.images.load(str(BASE/(stem+'.png')),check_existing=True);img.name=stem
 img.colorspace_settings.name='Non-Color'
 if not img.packed_file:img.pack()
 return img
def make_fabrics():
 result={}
 for role,(name,kind,color,pitch,strength,sheen,spec) in STYLES.items():
    # A suffix keeps placeholders available for unprocessed mesh references.
    matname=name+' · Yarn'
    m=bpy.data.materials.get(matname) or bpy.data.materials.new(matname)
    m.use_nodes=True;m.diffuse_color=(*color,1);m.roughness=(.86 if kind=='cotton' else .58)
    m.use_fake_user=True
    m['WC3_family']=role;m['WC3_tile_metres']=pitch;m['WC3_normal_convention']='OpenGL +Y';m['WC3_surface']='Cycles baked woven yarn relief; opaque matte fabric'
    nt=m.node_tree;nt.nodes.clear();link=nt.links.new
    uv=nt.nodes.new('ShaderNodeUVMap');uv.uv_map=GRAIN;uv.name='Physical garment UV';uv.label='WC3 grain in metres';uv.location=(-880,30)
    scale=nt.nodes.new('ShaderNodeVectorMath');scale.operation='MULTIPLY';scale.name='Physical repeat';scale.label='Knit repeat: %.1f mm'%(pitch*1000);scale.location=(-670,30)
    scale.inputs[1].default_value=(1/pitch*(.75 if role=='rib' else 1),1/pitch*(1.55 if role=='rib' else 1),1)
    link(uv.outputs['UV'],scale.inputs[0])
    bs=nt.nodes.new('ShaderNodeBsdfPrincipled');bs.label='Cotton / matte' if kind=='cotton' else 'Opaque stretch jersey';bs.location=(120,130)
    bs.inputs['Base Color'].default_value=(*color,1);bs.inputs['Specular IOR Level'].default_value=spec
    bs.inputs['IOR'].default_value=1.46;bs.inputs['Sheen Weight'].default_value=sheen;bs.inputs['Sheen Roughness'].default_value=.79 if kind=='cotton' else .65
    bs.inputs['Metallic'].default_value=0.;bs.inputs['Transmission Weight'].default_value=0.;bs.inputs['Alpha'].default_value=1.
    for suffix in ('NormalGL','Roughness'):
       tex=nt.nodes.new('ShaderNodeTexImage');tex.image=image_for(kind,suffix);tex.interpolation='Linear';tex.extension='REPEAT';tex.location=(-420,160 if suffix=='Roughness' else -115);tex.label=suffix+' • Cycles bake'
       link(scale.outputs[0],tex.inputs['Vector'])
       if suffix=='NormalGL':
         n=nt.nodes.new('ShaderNodeNormalMap');n.space='TANGENT';n.uv_map=GRAIN;n.inputs['Strength'].default_value=strength;n.location=(-145,-80)
         link(tex.outputs['Color'],n.inputs['Color']);link(n.outputs['Normal'],bs.inputs['Normal'])
       else:link(tex.outputs['Color'],bs.inputs['Roughness'])
    out=nt.nodes.new('ShaderNodeOutputMaterial');out.location=(455,120);link(bs.outputs['BSDF'],out.inputs['Surface'])
    result[role]=m
 return result
def role_for(name):
 if not name:return None
 n=name.casefold().replace(' ','_')
 for k,(stem,*_) in STYLES.items():
    if n.startswith(stem.casefold()):return k
 return None
def calibrate_grain(obj,source_uv=None):
 """Compute metric grain density per contiguous UV chart from world surface.
 UV orientation is preserved. Typical islands are metres/unit; for hand-trim
 charts, scale factors remain local and don't depend on atlas packing.
 """
 if obj.type!='MESH':return False
 me=obj.data
 if not len(me.uv_layers):return False
 base=(me.uv_layers.get(source_uv) if source_uv else None) or next((m for m in me.uv_layers if m.name!=GRAIN),None)
 if not base:return False
 uvname=base.name;active=me.uv_layers.active.name if me.uv_layers.active else uvname
 if me.uv_layers.get(GRAIN):me.uv_layers.remove(me.uv_layers[GRAIN])
 # Adding a UV map invalidates some bpy collections/references.
 grain=me.uv_layers.new(name=GRAIN,do_init=False);base=me.uv_layers[uvname]
 uv=np.empty(len(me.loops)*2,np.float32);base.data.foreach_get('uv',uv);uv=uv.reshape(-1,2).astype(float)
 # Group polygons by matching both ends of a shared edge in UV space.
 parent=list(range(len(me.polygons)))
 def root(a):
    while parent[a]!=a:parent[a]=parent[parent[a]];a=parent[a]
    return a
 def merge(a,b):
    a=root(a);b=root(b)
    if a!=b:parent[max(a,b)]=min(a,b)
 edges={}
 vis=[l.vertex_index for l in me.loops]
 uvkey=np.round(uv*1e6).astype(int)
 for poly in me.polygons:
    loops=list(poly.loop_indices)
    for i,j in zip(loops,loops[1:]+loops[:1]):
       a=(vis[i],int(uvkey[i,0]),int(uvkey[i,1]))
       b=(vis[j],int(uvkey[j,0]),int(uvkey[j,1]))
       key=(a,b) if a<b else (b,a)
       if key in edges:merge(poly.index,edges[key])
       else:edges[key]=poly.index
 me.calc_loop_triangles()
 verts=np.array([tuple(obj.matrix_world@v.co) for v in me.vertices])
 acc={} # world area, uv area; exclude degenerate UV triangles
 for tri in me.loop_triangles:
    i,j,k=tri.loops;d1=uv[j]-uv[i];d2=uv[k]-uv[i];au=abs(d1[0]*d2[1]-d1[1]*d2[0])*.5
    if au<1e-15:continue
    a,b,c=verts[list(tri.vertices)];aw=np.linalg.norm(np.cross(b-a,c-a))*.5
    bucket=acc.setdefault(root(tri.polygon_index),[0.,0.]);bucket[0]+=aw;bucket[1]+=au
 grain_uv=uv.copy()
 for poly in me.polygons:
    ar=acc.get(root(poly.index));scale=min(4.,max(.0001,math.sqrt(ar[0]/ar[1]))) if ar else 1.
    ids=list(poly.loop_indices);grain_uv[ids]*=scale
 grain.data.foreach_set('uv',grain_uv.astype(np.float32).ravel())
 # Never replace the active primary (e.g. packed garment atlas).
 me.uv_layers.active=me.uv_layers.get(active) or me.uv_layers[uvname];me.uv_layers[uvname].active_render=True
 me.update();return True
def apply_all(objects=None,fabrics=None):
 fabrics=fabrics or make_fabrics();report={}
 for o in list(objects if objects is not None else bpy.context.scene.objects):
    if o.type!='MESH':continue
    # Explicit name roles only; never alter body/head/hair/skin materials.
    chosen={i:role_for(m.name) for i,m in enumerate(o.data.materials) if m and role_for(m.name)}
    if not chosen:continue
    has_uv=calibrate_grain(o)
    for i,k in chosen.items():o.data.materials[i]=fabrics[k]
    report[o.name]=dict(roles=list(chosen.values()),metricUV=has_uv)
 return report
