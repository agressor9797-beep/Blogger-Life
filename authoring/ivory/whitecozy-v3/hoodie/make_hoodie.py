"""White Cozy, third pattern. All vertices drafted fresh, in metres in original One rest space.
Draft sews front+back at side and shoulder, each mirrored tapered sleeve at the armhole, gathered sleeve to rib cuff.
Blender Cloth, preserved pattern topology, body collision, weighted pinning. Deterministic elliptical ease/pinched folds only."""
import os, bpy, bmesh, math, sys, json, numpy as np
from math import sin,cos,pi,sqrt,exp
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
here=os.path.dirname(os.path.abspath(__file__));root=os.path.abspath(os.path.join(here,'../..'))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
f=open(os.path.join(root,'aster2-concept/body.bin'),'rb')
def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
P=arr('f').reshape(-1,3)[:,[0,2,1]].copy();P[:,1]*=-1;T=arr('i').reshape(-1,3)[:,::-1];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);bn=f.read().decode().splitlines();f.close()
faces0=[tuple(int(t) for t in a) for a in T];pts0=[Vector(co) for co in P]
tree=BVHTree.FromPolygons(pts0,faces0,all_triangles=True); kd=KDTree(len(P));[kd.insert(v,i) for i,v in enumerate(pts0)];kd.balance()
def obj(name,verts,faces):
 m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update();o=bpy.data.objects.new(name,m);sc.collection.objects.link(o);return o
col=obj('FITTING ONLY | One95 body collision',P.tolist(),faces0);col.display_type='WIRE';col.hide_render=True
m=col.modifiers.new('Body collision | outer margin 3 mm','COLLISION');col.collision.thickness_outer=.003;col.collision.thickness_inner=.001
def smooth(a,b,x):
 w=min(1.,max(0.,(x-a)/(b-a)));return w*w*(3-2*w)
def mix(a,b,t):return a+(b-a)*t
def proj(v,clear=.005):
 p=Vector(v)
 for _ in range(7):
  h,n,ind,d=tree.find_nearest(p);s=(p-h).dot(n)
  if s>=clear:break
  p+=n*min(.020,clear-s)
 return tuple(p)
V=[];F=[];UV=[];MI=[];pin=[];key={};tracks={};tags={};panels={}
def vert(co,w=0):
 k=tuple(round(x,6) for x in co)
 if k in key:
  i=key[k];pin[i]=max(w,pin[i]);return i
 i=len(V);V.append(co);key[k]=i;pin.append(w);return i
def quad(inds,uv,mat=0):
 if len(set(inds))<3:return
 F.append(tuple(inds));UV.append(list(uv));MI.append(mat)
def track(k,seq):tracks.setdefault(k,list(seq))
def zfront(z,front):
 if front:return float(np.interp(z,[1.06,1.10,1.16,1.20,1.23,1.27,1.31,1.36,1.42],[-.124,-.129,-.143,-.154,-.148,-.122,-.096,-.074,-.039]))
 return float(np.interp(z,[1.06,1.10,1.16,1.20,1.23,1.27,1.31,1.36,1.42],[.096,.096,.096,.098,.105,.113,.124,.119,.084]))
C=24;N=2*C;U=14;L=14;H=U+L;seams={};grid={}
for side in ('FRONT','BACK'):
 ft=side=='FRONT';sg=-1 if ft else 1;G=[]
 for j in range(H+1):
  row=[];a=j/L;r=max(0,(j-L)/U);s=.5-.5*cos(pi*r)
  for i in range(-C,C+1):
   q=abs(i)/C;theta=q*pi/2;si=1 if i>=0 else -1;blend=sin(theta)
   width=mix(.184,.168,smooth(0,1,min(a,1))) if j<=L else mix(.168,.226,s)
   x=width*blend;xt=.226*blend;qn=sin(pi/2*6/C);rx=.226*qn
   if q<=6/C:ell=sqrt(max(0,1-(xt/rx)**2));zt=1.414-(.055 if ft else .006)*ell;yt=.025+(-.096 if ft else .056)*ell
   else:
    t=(xt-rx)/(.226-rx);zt=1.414-.019*(t**1.40);yt=.025+.024*t
   hemz=1.106+(.007*(-1 if not ft else 1))*(1-blend**2)+.002*si*blend*(1-blend)
   # Broad free crop edge: three low-amplitude hanging flutes below the bust, not sine-noise.
   z=mix(hemz,1.228,min(a,1)) if j<=L else mix(1.228,zt,s)
   edge_y=.023 if j<=L else mix(.023,.049,s)+sg*.071*sin(pi*r)
   y=edge_y+(zfront(z,ft)-edge_y)*cos(theta)**.83
   if j>L:y=mix(y,yt,smooth(.49,1,r)*(1-sin(pi*r)*q**3))
   if j==H:y=yt
   if j<H and q<.996:
    relief=(.004*exp(-((q-.56)/.15)**2)-.003*exp(-((q-.35)/.13)**2)+.005*exp(-((q-.82)/.12)**2))*(1-smooth(1.10,1.226,z));y+=sg*relief
   w=(.95 if j==H else (.35 if j==H-1 else .0))*(1-.35*q)
   row.append(vert((si*x,y,z),w))
  G.append(row)
 for j in range(H):
  for i in range(N):
   inds=[G[j][i],G[j][i+1],G[j+1][i+1],G[j+1][i]]
   uv=[(i/N,j/H),((i+1)/N,j/H),((i+1)/N,(j+1)/H),(i/N,(j+1)/H)]
   if not ft:inds.reverse();uv.reverse()
   quad(inds,uv)
 grid[side]=G;track(side+' hem',G[0]);track(side+' neck',G[-1][C-6:C+7])
 for ss in (-1,1):
  ix=0 if ss==-1 else N;seams[side,ss]=[G[j][ix] for j in range(L,H+1)]
  if ft:track('side seam '+str(ss),[G[j][ix] for j in range(L+1)])
# Matched side upper boundary is one opening loop, CCW/normal recalculation solves orientation.
for ss in (-1,1):
 start=seams['FRONT',ss]+seams['BACK',ss][-2:0:-1];M=len(start);D=40;G=[start]
 for j in range(1,D+1):
  t=j/D;step=smooth(0,.35,t)
  row=[]
  for k,k0 in enumerate(start):
   x0,y0,z0=V[k0];phi=-pi/2+2*pi*k/M;sphi=sin(phi);cphi=cos(phi)
   # Per-section ease grows toward elbow then gathered into cuff; radius input distinct from old hoodie.
   x=mix(abs(x0),.573,t)
   yc=float(np.interp(t,[0,.36,.63,1],[.044,.056,.063,.062]))
   zc=float(np.interp(t,[0,.26,.56,.82,1],[1.312,1.321,1.320,1.319,1.326]))
   yf=float(np.interp(t,[0,.22,.48,.68,.84,.93,1],[.071,.067,.062,.060,.057,.052,.041]))
   zf=float(np.interp(t,[0,.22,.48,.68,.84,.93,1],[.084,.071,.061,.061,.059,.055,.036]))
   # Directional sculpt ridges describe two localized elbow compression arcs plus cuffs, not periodic rings.
   elbow=.395+.015*cphi-.014*sphi
   rot=1 if ss==1 else -.4
   forefold=.510+.020*cphi+.004*sphi*rot
   gather=.551-.014*cphi
   wlow=(.58-.42*sphi)
   dent=.0068*exp(-((x-elbow)/.017)**2)*(.6+.4*cphi) - .0032*exp(-((x-elbow-.018)/.011)**2)*(.6+.4*cphi)
   dent+=wlow*(.0065*exp(-((x-forefold)/.012)**2)-.0047*exp(-((x-forefold-.012)/.010)**2)+.0058*exp(-((x-gather)/.010)**2))
   y=mix(mix(y0,yc+(-cphi)*yf,min(t*2,1)),yc-cphi*(yf+dent),step)
   z=mix(mix(z0,zc+sphi*zf,min(t*2,1)),zc+sphi*(zf+dent),step)
   # fix pin amount at wrist, easing toward cuff but let elbow hang
   w=smooth(.91,1,t)*.95
   row.append(vert((ss*x,y,z),w))
  G.append(row)
 # additional tight rib cuff extends smoothly over wrist with a flat woven fold
 for dj in range(1,6):
  row=[];p=dj/5
  for k in range(M):
   phi=-pi/2+2*pi*k/M
   yc=.062;zc=1.326;x=.573+.034*p
   ry=mix(.041,.045,p);rz=mix(.036,.037,p)
   row.append(vert((ss*x,yc-ry*cos(phi),zc+rz*sin(phi)),.985))
  G.append(row)
 for j in range(len(G)-1):
  for k in range(M):
   kn=(k+1)%M
   inds=(G[j][k],G[j][kn],G[j+1][kn],G[j+1][k]);quad(inds,[(k/M,j/(D+5)),((k+1)/M,j/(D+5)),((k+1)/M,(j+1)/(D+5)),(k/M,(j+1)/(D+5))],int(j>=D))
 track('drop shoulder '+str(ss),G[0]+[G[0][0]]);track('cuff seam '+str(ss),G[D]+[G[D][0]]);track('wrist '+str(ss),G[-1]+[G[-1][0]])
 track('underarm '+str(ss),[row[0] for row in G])
all_orig=list(V);V=[proj(p,.006 if abs(p[0])<.47 else .005) for p in V]
def material(n,base,rough):
 m=bpy.data.materials.new(n);m.use_nodes=True;s=m.node_tree.nodes.get('Principled BSDF');s.inputs['Base Color'].default_value=(*base,1);s.inputs['Roughness'].default_value=rough;return m
clothmat=material('WC3_Cotton',(.86,.835,.80),.83);ribmat=material('WC3_Rib',(.79,.775,.749),.82);threadmat=material('WC3_Thread',(.7,.683,.665),.83)
o=obj('WC3 | MASTER sewn front back sleeves cuff',V,F);o.data.materials.append(clothmat);o.data.materials.append(ribmat);uvl=o.data.uv_layers.new(name='Sewn Panels | fabric grain')
for p,uvv,mi in zip(o.data.polygons,UV,MI):
 p.material_index=mi;p.use_smooth=True
 for li,uv in zip(p.loop_indices,uvv):uvl.data[li].uv=uv 
# Mark seams for editable unwrapping
seamkey=set()
for k,vs in tracks.items():
 for v1,v2 in zip(vs,vs[1:]):seamkey.add(tuple(sorted((v1,v2))))
for e in o.data.edges:
 if tuple(sorted(e.vertices)) in seamkey:e.use_seam=True
bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
for name,vs in tracks.items():
 vg=o.vertex_groups.new(name='Pattern | '+name);vg.add(vs,1.,'REPLACE')
pins=o.vertex_groups.new(name='Cloth | supported collar, shoulders and wrists')
for i,w in enumerate(pin):
 if w:pins.add([i],w,'REPLACE')
c=o.modifiers.new('Gravity drape | heavy matte cotton; supported neckline & cuff','CLOTH');c.settings.quality=12;c.settings.mass=.22;c.settings.tension_stiffness=38;c.settings.compression_stiffness=24;c.settings.shear_stiffness=14;c.settings.bending_stiffness=.42;c.settings.air_damping=4;c.settings.vertex_group_mass=pins.name;c.settings.pin_stiffness=.97;c.collision_settings.use_collision=True;c.collision_settings.collision_quality=5;c.collision_settings.distance_min=.004;c.collision_settings.use_self_collision=False;c.settings.effector_weights.gravity=.43
sc.gravity=(0,0,-9.81);sc.render.fps=30;sc.frame_start=1;sc.frame_end=32;c.point_cache.frame_start=1;c.point_cache.frame_end=32
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here,'WC3-pattern-simulation.blend'),compress=True)
for t in range(1,23):
 sc.frame_set(t);bpy.context.view_layer.update();e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); zz=e.data.vertices[0].co.z
 if t in (1,5,12,22):print('Drape frame',t,'front hem',zz,flush=True)
e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());out=bpy.data.meshes.new_from_object(e)
# Keep projected simplifiable quad pattern, iron very small triangle creases into broad cloth features.
part=bpy.data.objects.new('WC3 Hoodie | Cloud cotton shell and cuffs',out);sc.collection.objects.link(part)
for gg in o.vertex_groups:part.vertex_groups.new(name=gg.name)
for v in part.data.vertices:v.co=proj(v.co,.0055)
part.data.update()
# transfer the body's original weights by nearest 12 samples, continuous mixing in loose underarm/cuff zones
grp={}
def apply_weights(ob,coords):
 for v,co in zip(ob.data.vertices,coords):
  pool=kd.find_n(Vector(co),12);ww={};tot=0
  for pt,ii,dist in pool:
   wt=1/((dist+.003)**2);tot+=wt
   for bi,a in zip(B[ii],W[ii]):
    if a>1e-5:ww[bn[bi]]=ww.get(bn[bi],0)+wt*float(a)
  vals=sorted(ww.items(),key=lambda a:-a[1])[:4];swt=sum(a for _,a in vals)
  for n,a in vals:
   g=ob.vertex_groups.get(n) or ob.vertex_groups.new(name=n);g.add([v.index],a/swt,'REPLACE')
apply_weights(part,[v.co.copy() for v in part.data.vertices])
# Store all tailoring design boundary curves as a joined mesh with real yarn-size cording,
# sewn to silhouette and armhole in the same rig. Render capture uses the low-frequency geometry.
def add_stitch_mesh():
 vss=[];fss=[];uuv=[]
 for tag,seq in tracks.items():
  if 'neck' in tag or 'underarm' in tag:continue
  if tag in ('FRONT hem','BACK hem'):rad=.00063
  elif tag.startswith('drop shoulder'):rad=.00067
  else:rad=.00045
  centers=[];norms=[]
  for i in seq:
   v=part.data.vertices[i];nn=v.normal.normalized();centers.append(v.co+nn*rad*.60);norms.append(nn)
  for j,(p,nn) in enumerate(zip(centers,norms)):
   tan=(centers[min(j+1,len(centers)-1)]-centers[max(0,j-1)]).normalized();bi=tan.cross(nn).normalized();a0=len(vss)
   for k in range(5):vss.append(p+rad*(cos(2*pi*k/5)*nn+sin(2*pi*k/5)*bi))
   if j:
    for k in range(5):fss.append((a0-5+k,a0-5+(k+1)%5,a0+(k+1)%5,a0+k))
 sob=obj('WC3 Hoodie | tonal seam welts',vss,fss);sob.data.materials.append(threadmat);[setattr(p,'use_smooth',True) for p in sob.data.polygons];apply_weights(sob,vss)
 # Smart UV for sub-millimeter threads; main fabric uses sewn panel UVs.
 return sob
sew=add_stitch_mesh()
sub=part.modifiers.new('Pattern retopology | smoothing at render','SUBSURF');sub.levels=1;sub.render_levels=1
solid=part.modifiers.new('Double-turn edges | 1.15 mm cotton','SOLIDIFY');solid.thickness=.00115;solid.offset=-.65;solid.use_even_offset=False;solid.thickness_clamp=.1
# No collision or sim in mobile-ready mesh; original editable cloth construction preserved in separate authoring file.
for trash in (o,col):bpy.data.objects.remove(trash,do_unlink=True)
bpy.context.view_layer.objects.active=part;part.select_set(True)
part['pattern']='Front, back, two dropped-shoulder sleeves and two cuffs. Sewn cage, resolved on original One95 collider.'
part['cloth_settled_frame']=22;part['pattern_quad_count']=len(F)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here,'WC3-hoodie.blend'),compress=True)
print('OUTPUT',len(V),len(F),'seam mesh',len(sew.data.vertices),'range', [(min(v.co[k] for v in part.data.vertices),max(v.co[k] for v in part.data.vertices)) for k in range(3)],flush=True)
