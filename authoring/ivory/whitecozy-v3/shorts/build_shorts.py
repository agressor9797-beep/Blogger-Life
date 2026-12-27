"""White Cozy III. Four-piece cycling-short block on One's unchanged waist/leg measurements.
Blender dimensions in meters. Two mirrored front/back panels feather into a sewn saddle.
Authoring workfile includes the quad block before cloth relaxation. Final cut uses a thin
folded finish at the two leg openings and an integrated contour-fitted 28 mm waist facing.
"""
import bpy, math, os, numpy as np, json
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
from scipy.spatial import ConvexHull
ROOT=Path.cwd()
if not (ROOT/'aster2-concept/body.bin').is_file(): ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'whitecozy-v3/shorts'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
f=open(ROOT/'aster2-concept/body.bin','rb')
def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
P=arr('f').reshape(-1,3).astype(float);F=arr('i').reshape(-1,3)[:,[0,2,1]];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);names=f.read().decode().splitlines();f.close()
VB=P[:,[0,2,1]].copy();VB[:,1]*=-1
native=BVHTree.FromPolygons(P.tolist(),F.tolist(),all_triangles=True)
# Surface of One is a collision-only object, kept hidden in the authoring file, absent in delivery.
bodytree=BVHTree.FromPolygons(VB.tolist(),F.tolist(),all_triangles=True)
def ease(a,b,x):
 q=np.clip((x-a)/(b-a),0,1);return q*q*(3-2*q)
def bell(q):return math.exp(-q*q)
def mat(name,c,r):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True;bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*c,1);bs.inputs['Roughness'].default_value=r;bs.inputs['Sheen Weight'].default_value=.19;return m
knit=mat('WC3_Knit',(.825,.822,.813),.6);band=mat('WC3_Band',(.806,.805,.8),.66);thread=mat('WC3_Thread',(.78,.773,.762),.72)
col=bpy.data.collections.new('WC3_Shorts_Final');sc.collection.children.link(col)
def new(name,vs,fs,mats,link=col):
 m=bpy.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update();o=bpy.data.objects.new(name,m);link.objects.link(o)
 for ma in mats:m.materials.append(ma)
 for p in m.polygons:p.use_smooth=True
 return o
def bvh_norm_adjust(q,gap=.0027):
 x,n,fi,_=bodytree.find_nearest(Vector(q));s=(Vector(q)-x).dot(n)
 if s<gap:q=np.array(q)+np.array(n)*min(.021,gap-s)
 return q
# Extract exact body sections; forms for left and right panels share symmetrical drafting lines.
EDGES=np.unique(np.sort(np.concatenate((F[:,[0,1]],F[:,[1,2]],F[:,[0,2]]),axis=0),axis=1),axis=0)
a=P[EDGES[:,0]];b=P[EDGES[:,1]];delta=b-a
cache={}
def cut(z):
 k=round(z,6)
 if k in cache:return cache[k]
 sel=((a[:,1]<=z)&(b[:,1]>z))|((b[:,1]<=z)&(a[:,1]>z))
 A=a[sel];D=delta[sel];p=(A+D*((z-A[:,1])/D[:,1])[:,None])[:,[0,2]]
 r=p[p[:,0]>-.0001]
 # The unsplit anatomical slice includes a narrow inside return above the rise. Lower section
 # used only beneath .817, where each leg has its own closed section.
 leg=ConvexHull(r);hip=ConvexHull(p)
 cache[k]=(leg.equations,hip.equations,np.array([(.5*(r[:,0].max()+r[:,0].min())),(r[:,1].min()+r[:,1].max())*.5]),np.array([0,(p[:,1].min()+p[:,1].max())*.5]))
 return cache[k]
def cast(eq,c,d,offs):
 n=eq[:,:2];h=n@d;valid=h>1e-8
 return c+d*min((-eq[:,2]+offs-n@c)[valid]/h[valid])
N=64;O=48
def leg_ring(z,j):
 eq,_,c,_=cut(z);a=(-.25*math.pi)+(1.5*math.pi)*j/O if j<=O else 1.25*math.pi+.5*math.pi*(j-O)/(N-O)
 d=np.array([math.sin(a),math.cos(a)]);return cast(eq,c,d,.0039)
def hip_point(z,j):
 _,eq,_,c=cut(z);a=math.pi*j/O;d=np.array([math.sin(a),math.cos(a)]);v=cast(eq,c,d,.0038)
 # Gentle relief along the rise, not an anatomical imprint. Falls smoothly into waist.
 v[1]-=np.sign(v[1]-c[1])*.0215*math.exp(-((z-.798)/.042)**2)*math.exp(-(v[0]/.059)**2)
 return v
HLOW=[.718,.7191,.7214,.7245,.7287,.736,.745,.754,.763,.772,.780,.787,.793,.798,.802]
HUP=[.807,.813,.820,.828,.836,.845,.855,.865,.876,.886,.897,.908,.919,.930,.941,.952,.963,.974,.983,.990,.996,1.000,1.0025,1.004,1.008,1.015,1.022,1.027,1.029,1.030]
VS=[];FS=[];UV=[];MIDX=[];meta=[];keyed={}
def vtx(p):
 k=tuple(np.round(p,7))
 if k in keyed:return keyed[k]
 i=len(VS);VS.append(np.array(p));keyed[k]=i;return i
def makeco(s,h,j):
 k=j%N if h<=HLOW[-1]+1e-7 else j
 if h<=HLOW[-1]+1e-7:
  t=ease(.754,.802,h);a=leg_ring(h,k)
  if k<=O:b=hip_point(h,k)
  else:
   v=(k-O)/(N-O);b=(1-v)*hip_point(h,O)+v*hip_point(h,0)
   b[0]=0
  pp=a+(b-a)*t
  # The sewn interior is a shallow saddle, not a row of opposing pinched vertices.
  dz= -.006*math.sin(math.pi*(k-O)/(N-O))**2*t if k>O else 0
 else:pp=hip_point(h,k);dz=0
 x,d=pp
 # Sculpt only restrained, stitch-directed tension on the anterior upper-thigh panels.
 if d>0 and .031<x<.156 and h<.90:
  cutline=.791+.37*(x-.033)
  feather=math.sin(math.pi*(x-.031)/.125)**1.5
  relief=.0016*bell((h-cutline)/.006)-.00045*bell((h-cutline-.006)/.007)
  d+=feather*relief
 # Waist draft is subtly higher at the side/back; folded leg opening is very slightly curved.
 endcurv=.0025*math.sin(math.pi*k/O)**2*ease(.976,1.025,h) if k<=O else 0
 z=h+dz+endcurv
 q=bvh_norm_adjust([s*x,-d,z],gap=.0035)
 if abs(x)<1e-7:q[0]=0
 return q
# UVs: separate right-front/back and left-front/back, with intact continuous grainline.
# split the inside return at its midpoint, near the actual sewn inseam.
def uv(s,j,h,segment):
 # front covers j=56..64..24; back covers j=24..56. Endpoint wrap is dealt with before here.
 front=(segment<24 or segment>=56)
 jj=j
 if front and segment<24:jj+=64
 u=(jj-56)/32 if front else (jj-24)/32
 ix=(0 if front else 1);iy=(0 if s==1 else 1)
 return (ix*.5+.024+u*.452,iy*.5+.026+(h-.712)/.325*.447)
def face(s,j,jnext,h0,h1,idx,uvj=None):
 fs=idx if s==1 else idx[::-1]
 # In Blender X-right/-Y-forward, rows from bottom to top. Cross circum direction
 # with rising follows exterior for positive-X upper leg.
 corner=[(j,h0),(jnext,h0),(jnext,h1),(j,h1)]
 if s<0:corner=corner[::-1]
 FS.append(fs);UV.append([uv(s,k,z,j) for k,z in corner])
 MIDX.append(1 if h0>=1.0025 or h0<.7245 else 0)
rows={}
for s in [-1,1]:
 for h in HLOW+HUP:
  count=N if h<=.802 else O+1
  rows[s,h]=[vtx(makeco(s,h,j)) for j in range(count)]
  if h!=HLOW[0]:
   prev=(HLOW+HUP)[(HLOW+HUP).index(h)-1];a0=rows[s,prev];a1=rows[s,h];nj=N if h<=.802 else O
   for j in range(nj):
    jn=j+1;face(s,j,jn,prev,h,[a0[j],a0[jn%len(a0)],a1[jn%len(a1)],a1[j]])
o=new('WC3_Shorts | four-panel performance knit',VS,FS,[knit,band]);m=o.data
def write_uv(obj,uvs):
 uv=obj.data.uv_layers.new(name='WC3 Panels')
 for p,coords in zip(obj.data.polygons,uvs):
  for li,co in zip(p.loop_indices,coords):uv.data[li].uv=co
write_uv(o,UV)
for p,idx in zip(m.polygons,MIDX):p.material_index=idx
# Real Blender cloth solve on the pattern block; waist, hem and inner join are guided by elastic bindings.
src=bpy.data.collections.new('WC3_Shorts_Authoring');sc.collection.children.link(src)
body=new('Collision One | original measurements',VB,F,[],src);bpy.context.view_layer.objects.active=body;body.modifiers.new('One body surface','COLLISION');body.collision.thickness_outer=.0015;body.collision.thickness_inner=.001
guide=o.vertex_groups.new(name='AUTHOR | elastic anchor')
for v in m.vertices:
 x,y,z=v.co
 anchor=.53+.44*ease(.986,1.018,z)+.25*(1-ease(.72,.74,z))+.36*(1-ease(.012,.065,abs(x)))*(1-ease(.806,.852,z))
 guide.add([v.index],min(1.,anchor),'REPLACE')
cloth=o.modifiers.new('Blender Cloth | four-way stretch','CLOTH');settings=cloth.settings;settings.quality=7;settings.mass=.20;settings.tension_stiffness=65;settings.compression_stiffness=55;settings.shear_stiffness=45;settings.bending_stiffness=.6;settings.air_damping=2;settings.vertex_group_mass=guide.name;settings.pin_stiffness=1;cloth.collision_settings.distance_min=.0012;cloth.collision_settings.collision_quality=4;cloth.collision_settings.use_self_collision=False;cloth.point_cache.frame_start=1;cloth.point_cache.frame_end=12
sc.render.fps=30;sc.frame_set(1);sc.frame_end=12;sc.gravity=(0,0,-9.81)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Shorts-Pattern-and-Cloth.blend'),compress=True)
for fr in range(1,13):
 sc.frame_set(fr);bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dg);coords=np.array([tuple(v.co) for v in ev.data.vertices])
initial=np.array(VS)
delta=coords-initial;lenD=np.linalg.norm(delta,axis=1)
assert np.isfinite(coords).all() and lenD.max()<.04,f'solver out of range {lenD.max()}'
print('Cloth evaluation: peak and median displacement (mm)',lenD.max()*1000,np.median(lenD)*1000,flush=True)
# Blend quarter-strength at opening anchor only and remove very high-frequency tessellation chatter.
adj=[set() for _ in VS]
for e in m.edges:
 i,j=e.vertices;adj[i].add(j);adj[j].add(i)
for k in range(3):
 ds=delta.copy()
 for i,ns in enumerate(adj):delta[i]=ds[i]*.55+ds[list(ns)].mean(0)*.45
solved=initial+delta
# Symmetrical four-way stretch in a neutral stance; reinstate minimal clearance only.
for i,q in enumerate(solved):
 p=bvh_norm_adjust(q,.0034)
 if abs(initial[i,0])<1e-6:p[0]=0
 solved[i]=p
for mod in list(o.modifiers):o.modifiers.remove(mod)
o.vertex_groups.remove(guide)
for i,v in enumerate(m.vertices):v.co=solved[i]
m.update()
# outward normals: one outer thigh check.
idx=rows[1,.897][24];print('outer side normal',m.vertices[idx].normal[:],flush=True)
# Rest-tested binding around each opening, tiny turned-under inside face. No fake thick rings.
def edge_strip(name,ids,upper=False):
 vs=[];fs=[];uv=[]
 for idx in ids:
  q=m.vertices[idx].co.copy();n=m.vertices[idx].normal.copy().normalized()
  for d,z in [(0,0),(-.00032, .00018 if not upper else -.00018),(-.00062,.00117 if not upper else -.00117)]:vs.append(q+n*d+Vector((0,0,z)))
 for i in range(len(ids)):
  k=(i+1)%len(ids)
  for a in range(2):
   fs.append([i*3+a,k*3+a,k*3+a+1,i*3+a+1]);uv.append([(i/len(ids),a*.002),((i+1)/len(ids),a*.002),((i+1)/len(ids),(a+1)*.002),(i/len(ids),(a+1)*.002)])
 ed=new(name,vs,fs,[band]);write_uv(ed,uv);return ed
for s in [-1,1]:
 ids=rows[s,HLOW[0]].copy();edge_strip('WC3_Shorts | folded leg edge '+str(s),ids)
ids=rows[1,HUP[-1]]+rows[-1,HUP[-1]][::-1][1:-1];edge_strip('WC3_Shorts | waist facing turn',ids,True)
# Tonal seam/tack traces use 1.1 mm flatlock, never coarse piping.
def ribbon(name,ids,width,height,material=thread,close=False):
 vs=[];fs=[];uv=[];nseg=len(ids)
 for j,idx in enumerate(ids):
  p=m.vertices[idx].co.copy();n=m.vertices[idx].normal.copy().normalized()
  p0=m.vertices[ids[(j-1)%nseg if close else max(j-1,0)]].co;p1=m.vertices[ids[(j+1)%nseg if close else min(j+1,nseg-1)]].co
  t=(p1-p0).normalized();side=t.cross(n).normalized()
  for u,hh in [(-.5,.00009),(0,height),(.5,.00009)]:vs.append(p+side*width*u+n*hh)
 for i in range(nseg if close else nseg-1):
  j=(i+1)%nseg
  for k in range(2):
   fs.append([i*3+k,j*3+k,j*3+k+1,i*3+k+1]);uv.append([(k/2,i/nseg),(k/2,(i+1)/nseg),((k+1)/2,(i+1)/nseg),((k+1)/2,i/nseg)])
 ob=new(name,vs,fs,[material]);write_uv(ob,uv);return ob
hlev=HLOW+HUP
# A single subtle centerline, ending clean at lower edge of the waistband.
cutrows=[z for z in hlev if .802<=z<=1.0025]
for k,tag in [(0,'front'),(O,'back')]:ribbon('WC3_Shorts | flatlock rise '+tag,[rows[1,z][k] for z in cutrows],.00115,.00029)
for s in [-1,1]:
 for z in [.7214,.7245]:ribbon('WC3_Shorts | twin needle '+str(s)+' '+str(z),rows[s,z],.00052,.00021,close=True)
 waistids=rows[1,1.0025]+rows[-1,1.0025][::-1][1:-1]
ribbon('WC3_Shorts | waist joining seam',waistids,.00095,.00025,close=True)
# Four weights from nearest original triangle; for lower legs constrain the nearest surface to this side.
side={1:F[np.all(P[F,0]>=-.003,axis=1)],-1:F[np.all(P[F,0]<=.003,axis=1)]}
trees={s:BVHTree.FromPolygons(P.tolist(),ff.tolist(),all_triangles=True) for s,ff in side.items()}
def skin(p):
 x,y,z=p;v=Vector((x,z,-y));ss=1 if x>=0 else -1
 def source(t,fi):
  h,n,k,_=t.find_nearest(v)
  f=fi[k];bl=poly_3d_calc([Vector(P[a]) for a in f],h);q={}
  for a,g in zip(f,bl):
   for j,ww in zip(B[a],W[a]):
    if ww*g>1e-8:q[names[j]]=q.get(names[j],0.)+ww*g
  return q
 if z<.858:
  q=source(trees[ss],side[ss])
  if abs(x)<.027 and z>.783:
   other=source(trees[-ss],side[-ss]);mix=.5*(1-ease(0,.027,abs(x)))*ease(.783,.801,z)
   q={k:(1-mix)*q.get(k,0)+mix*other.get(k,0) for k in set(q)|set(other)}
 else:q=source(native,F)
 top=sorted(q.items(),key=lambda i:-i[1])[:4];total=sum(x[1] for x in top)
 return [(b,w/total) for b,w in top]
for ob in col.objects:
 grp={}
 for v in ob.data.vertices:
  for b,w in skin(v.co):
   if b not in grp:grp[b]=ob.vertex_groups.new(name=b)
   grp[b].add([v.index],float(w),'REPLACE')
 ob['model']='Blogger Life Atelier One №95; neutral fit, unchanged body';ob['units']='metres';ob['construction']='four-way stretch jersey / four drafted panels / 28 mm facing'
 ob.modifiers.new('One | original game skeleton','ARMATURE')
bpy.data.objects.remove(body,do_unlink=True);bpy.data.collections.remove(src)
sc.frame_set(1);sc.frame_end=75
print('TOTAL',sum(len(q.data.vertices) for q in col.objects),sum(sum(p.loop_total-2 for p in q.data.polygons) for q in col.objects),'SOURCE',len(m.vertices),len(m.polygons),flush=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Shorts-V3.blend'),compress=True)
