"""White Cozy / original non-photographic textile micro-relief sources.
Blender 4.3: blender -b -t 2 -P bake_weaves.py. Independent of game data.
Real Cycles high-to-low bakes: tubular yarn paths, analytically sampled into a
periodic upper-envelope relief surface. On the high mesh, roughness is a point
attribute. Both roughness and tangent normals are baked to the target UV quad.
Large-scale clothing folds are not encoded here: only knitted yarn."""
import bpy, math, numpy as np
from pathlib import Path
from math import pi
BASE = Path(__file__).resolve().parent
from sys import argv
N=288; M=512
def loop_micro(x,y,kind,c,r):
    # x,y are modulo a repeat; the yarn may traverse one repeat boundary.
    # A knitted loop rises from a sinker arc, then returns across the previous course.
    # Evaluate a Catmull-Rom centreline. X/Y are scaled to physical wale/course widths.
    profile=[
     (-.5,.04,-.08),(-.39,.09,-.02),(-.23,.22,.07),(-.16,.43,.12),
     (-.25,.72,.10),(-.23,.86,.025),(-.115,.95,-.045),(0.,.985,-.06),
     (.115,.95,-.045),(.23,.86,.025),(.25,.72,.10),(.16,.43,.12),
     (.23,.22,.07),(.39,.09,-.02),(.5,.04,-.08)]
    # Extend loops in course direction to overlap the head and sinker from adjacent rows.
    p=np.asarray(profile,float);p[:,1]=(p[:,1]-.5)*(1.36 if kind=='cotton' else 1.33)+.5
    p=np.vstack([p[-2]-[1,0,0],p,p[1]+[1,0,0]])
    pts=[]
    for i in range(1,len(p)-2):
      a,b,d,e=p[i-1:i+3]
      for t in (np.arange(5)/5):
        h=.5*((2*b)+(-a+d)*t+(2*a-5*b+4*d-e)*t*t+(-a+3*b-3*d+e)*t*t*t)
        pts.append(h)
    pts.append(p[-2])
    aspect=c/r; rad=.169 if kind=='cotton' else .153 # in wale-width units
    x=x%1-.5;y=y%1
    height=np.zeros_like(x)-.03
    for i,pt in enumerate(pts):
      # Periodic shortest distance in the course metric. Shape the crown, don't
      # extrude a flat herringbone texture. Twist follows yarn arc length.
      dx=(x-pt[0]+.5)%1-.5;dy=((y-pt[1]+.5)%1-.5)*aspect
      d2=(dx*dx+dy*dy)/rad**2
      crown=np.sqrt(np.maximum(0,1-np.minimum(d2,1.0)))
      radius_mod= .018*np.cos(2*pi*(i/(len(pts)-1)*9.0+dx/rad*.34))
      z=np.where(d2<1,(pt[2]*.65+rad*(1+radius_mod)*crown),-.03)
      height=np.maximum(height,z)
    # Continuous underlay interlock in gaps between face loops; this keeps the
    # optical depth convincing without any opacity or silhouette perforation.
    floor=.026+.010*np.cos(2*pi*(x-.35*y))**2*np.cos(2*pi*y)**2
    field=np.maximum(height,floor)
    # Base amplitude is measured in fractions of a yarn pitch in tile space.
    disp=(.29 if kind=='cotton' else .19)*field/c
    rough=(.885 if kind=='cotton' else .61) - (.058 if kind=='cotton' else .078)*np.clip((field-.035)/.2,0,1)
    return disp,rough
def make_high(kind):
    c,r = (12,18) if kind=='cotton' else (16,22)
    # guard band bakes the tile without edge-normal black bands
    side=N+9; s=np.arange(-4,N+5)/N; u,v=np.meshgrid(s,s)
    z,rough=loop_micro(u*c,v*r,kind,c,r)
    coords=np.stack([u,v,z],axis=-1).reshape(-1,3)
    idx=np.arange(side*side).reshape(side,side)
    faces=np.stack([idx[:-1,:-1],idx[:-1,1:],idx[1:,1:],idx[1:,:-1]],axis=-1).reshape(-1,4)
    mesh=bpy.data.meshes.new(kind+' | yarn relief')
    mesh.from_pydata(coords.tolist(), [], faces.tolist());mesh.update()
    mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),dtype=bool))
    attr=mesh.attributes.new('YarnRoughness','FLOAT','POINT');attr.data.foreach_set('value',rough.astype(np.float32).ravel())
    obj=bpy.data.objects.new(kind+' | knit source',mesh);bpy.context.collection.objects.link(obj)
    mat=bpy.data.materials.new(kind+' | measured weave');mat.use_nodes=True
    attr=mat.node_tree.nodes.new('ShaderNodeAttribute');attr.attribute_name='YarnRoughness'
    bs=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(attr.outputs['Fac'],bs.inputs['Roughness'])
    obj.data.materials.append(mat);return obj
def low():
    mesh=bpy.data.meshes.new('Bake target');mesh.from_pydata([(0,0,0),(1,0,0),(1,1,0),(0,1,0)],[],[(0,1,2,3)])
    mesh.update();uv=mesh.uv_layers.new(name='Swatch');uv.data.foreach_set('uv',[0,0,1,0,1,1,0,1])
    o=bpy.data.objects.new('UV swatch',mesh);bpy.context.collection.objects.link(o)
    m=bpy.data.materials.new('Bake canvas');m.use_nodes=True;o.data.materials.append(m)
    return o,m
def run(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=4;s.cycles.device='CPU'
    s.render.threads_mode='FIXED';s.render.threads=2;s.render.bake.use_selected_to_active=True
    s.render.bake.cage_extrusion=.019;s.render.bake.max_ray_distance=.04
    s.render.bake.margin=0;s.render.bake.normal_space='TANGENT'
    source=make_high(kind);target,mat=low();node=mat.node_tree.nodes.new('ShaderNodeTexImage');mat.node_tree.nodes.active=node
    bpy.ops.object.select_all(action='DESELECT');source.select_set(True);target.select_set(True);bpy.context.view_layer.objects.active=target
    for mode,suffix in [('NORMAL','NormalGL'),('ROUGHNESS','Roughness')]:
      name='WC3_'+kind.title()+'_'+suffix
      img=bpy.data.images.new(name,M,M,alpha=False);img.colorspace_settings.name='Non-Color';node.image=img
      bpy.ops.object.bake(type=mode)
      img.filepath_raw=str(BASE/(name+'.png'));img.file_format='PNG';img.save()
      a=np.empty(M*M*4,dtype=np.float32);img.pixels.foreach_get(a);a=a.reshape(M,M,4)
      print('BAKED',name,'range',a[:,:,:3].min((0,1)).tolist(),a[:,:,:3].max((0,1)).tolist(),flush=True)
for k in ('cotton','knit'):run(k)
