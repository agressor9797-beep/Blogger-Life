"""White Cozy III. Two sewn darted panels, cotton facing, braided cord and riveted eyelets.
Local coordinates in metres on original One95 in bind pose; clothing only.
Draft centre-back from neck round to fall and return up the inside; mirrored pattern
pieces graded at the overlap, rather than rings obtained from a body shrinkwrap.
Optional WC3_BODICE context .blend: fit real drawcord clearance to settled mesh.
"""
import bpy, math, os, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
from math import sin,cos,pi
from pathlib import Path
out=Path(__file__).resolve().parent
LOD=os.environ.get("WC3_HOOD_LOD")== "1"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
coll=bpy.data.collections.new("WC3 Hood / render"); sc.collection.children.link(coll)
src=bpy.data.collections.new("WC3 Hood / patterns"); sc.collection.children.link(src)
def mt(n,c,r,m=0,sh=0):
 a=bpy.data.materials.new(n);a.use_nodes=True;a.diffuse_color=(*c,1);p=a.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=m;p.inputs['Sheen Weight'].default_value=sh;return a
outer=mt("WC3_Cotton",(.83,.812,.795),.83,0,.2)
lining=mt("WC3_Lining",(.68,.675,.667),.88,0,.17)
thread=mt("WC3_casing_thread",(.73,.71,.67),.77,0,.25)
cord=mt("WC3_braid",(.55,.53,.50),.73,0,.15)
metal=mt("WC3_eyelet",(.166,.175,.183),.255,.92)
aglet=mt("WC3_aglet",(.52,.535,.53),.31,.86)
dark=mt("WC3_eyelet_shadow",(.035,.032,.030),.93)
def vec(x):return Vector(x)
def clamp(v,a=0,b=1):return min(b,max(a,v))
def mesh(n,v,faces,mat,uv=None,dst=coll):
 me=bpy.data.meshes.new(n);me.from_pydata(v,[],faces);me.update(); ob=bpy.data.objects.new(n,me);dst.objects.link(ob)
 me.materials.append(mat)
 for p in me.polygons:p.use_smooth=True
 if uv is not None:
  l=me.uv_layers.new(name="Tailor UV")
  for face in me.polygons:
   for j,li in enumerate(face.loop_indices):l.data[li].uv=uv(face.index,j,me.loops[li].vertex_index)
 return ob
def cat(points,t):
 n=len(points);q=clamp(t)*(n-1);i=min(n-2,int(q));f=q-i
 p0,p1,p2,p3=[vec(points[max(0,min(n-1,j))]) for j in (i-1,i,i+1,i+2)]
 return ((2*p1)+(-p0+p2)*f+(2*p0-5*p1+4*p2-p3)*f*f+(-p0+3*p1-3*p2+p3)*f**3)*.5
# Each cross-draft station is a curve on the flat pattern after folding; from neckline, 
# through bottom of pocket and back to the open face. y postive is back (m).
# angles (CF, front dart, side neck, side-back seam, half back, CB) sample garment balance.
neck=[(0,-.0715,1.359),(.044,-.054,1.377),(.072,-.021,1.401),(.081,.025,1.414),(.070,.053,1.413),(.042,.073,1.410),(0,.081,1.408)]
# At front ends hood falls towards the sharp lap, not a tubular stand-up collar.
quarter=[(0,-.074,1.362),(.051,-.063,1.377),(.088,-.032,1.405),(.107,.023,1.408),(.105,.078,1.396),(.078,.110,1.365),(0,.116,1.346)]
fall=[(0,-.077,1.365),(.059,-.069,1.377),(.100,-.039,1.405),(.131,.019,1.405),(.135,.094,1.374),(.110,.129,1.311),(0,.139,1.266)]
turn=[(0,-.079,1.367),(.057,-.071,1.383),(.100,-.041,1.414),(.129,.025,1.422),(.134,.097,1.391),(.106,.151,1.321),(0,.169,1.270)]
facing=[(0,-.080,1.369),(.048,-.068,1.388),(.089,-.038,1.428),(.112,.030,1.447),(.113,.091,1.417),(.097,.154,1.365),(0,.170,1.332)]
rim=[(0,-.080,1.3695),(.048,-.069,1.391),(.087,-.038,1.430),(.109,.033,1.445),(.110,.093,1.417),(.091,.153,1.375),(0,.170,1.345)]
layers=[neck,quarter,fall,turn,facing,rim]
trees=[]
bodice=os.environ.get('WC3_BODICE',str(out.parent/'hoodie/WC3-hoodie-fit.blend') if (out.parent/'hoodie/WC3-hoodie-fit.blend').exists() else str(out.parent/'hoodie/WC3-hoodie.blend'))
front_bodice=os.environ.get('WC3_DRAWSTRING_BODICE',str(out.parent/'hoodie/WC3-hoodie-fair.blend') if (out.parent/'hoodie/WC3-hoodie-fair.blend').exists() else bodice)
if bodice and Path(bodice).is_file():
 with bpy.data.libraries.load(str(Path(bodice).resolve()),link=False) as (fi,fo):
  spec=os.environ.get('WC3_BODICE_OBJECT','Cloud cotton shell'); fo.objects=[n for n in fi.objects if spec in n and (spec or any(w in n.lower() for w in ('bodice','hoodie','body','sleeve','sweatshirt')))]
 for ob in fo.objects:
  if not ob or ob.type!='MESH':continue
  # Body export in bind space. Mesh only, avoiding armature deformation.
  if not ob.data.polygons:continue
  pts=[ob.matrix_world@v.co for v in ob.data.vertices]
  trees.append(BVHTree.FromPolygons(pts,[list(p.vertices) for p in ob.data.polygons]))
 print("Hood bodice BVH:",[ob.name for ob in fo.objects if ob and ob.type=='MESH'])

# Match the garment seam to the evaluated body's neckline edge, not its bounding box.
neckedge=[]; hoodie=None; bonepool=None
if trees:
 hoodie=next((ob for ob in fo.objects if ob and ob.type=='MESH'),None)
 bonepool=KDTree(len(hoodie.data.vertices))
 for vt0 in hoodie.data.vertices:bonepool.insert(hoodie.matrix_world@vt0.co,vt0.index)
 bonepool.balance()
 for vg0 in hoodie.vertex_groups:
  if vg0.name in ('Pattern | FRONT neck','Pattern | BACK neck'):
   for vt0 in hoodie.data.vertices:
    if any(w.group==vg0.index and w.weight>.1 for w in vt0.groups):
     p=hoodie.matrix_world@vt0.co
     phi=math.atan2(p.x/.086,-(p.y-.025)/(.096 if p.y<.025 else .056))%(2*pi)
     neckedge.append((phi,p))
 neckedge.sort(key=lambda t:t[0])
 # Include angular wrap. Near CF the original mesh has two crossing ends of lap.
 if neckedge:neckedge=[(neckedge[-1][0]-2*pi,neckedge[-1][1])]+neckedge+[(neckedge[0][0]+2*pi,neckedge[0][1])]
def nfit(a):
 if not neckedge:return None
 j=max(1,min(len(neckedge)-1,int(np.searchsorted([v[0] for v in neckedge],a))))
 af,va=neckedge[j-1];ab,vb=neckedge[j]
 return va.lerp(vb,clamp((a-af)/max(1e-8,ab-af)))
def draft(a,t):
 # Wrap front with left/right terminals and center-back sewing. Soft centre-back crown shaping,
 # with one shallow lower return fold and a small asymmetric drop on wearer's left.
 sign=1 if a<=pi else -1
 f=(a if a<=pi else 2*pi-a)/pi
 p=cat([cat(lev,f) for lev in layers],t)
 p.x*=sign
 # Crossover varies only on fronts and only above seam. It gives the two tabs a true overlap.
 front=math.exp(-(f/.185)**2)
 p.x+=sign*(-.009*front*t)
 p.y+=sign*.0018*front*t
 p.z+=sign*.0007*front*t
 # biased back grain (shoulder support against centre-back weight)
 p.z+=sign*.0065*sin(pi*f)**2*max(0,f-.35)*sin(pi*t)
 if neckedge:
  fit=nfit(a);base=cat(neck,f);base.x*=sign
  p+=(fit-base)*(1-t)**3.0
 # Long, unchanged One hair rests on the back of the sweatshirt. Compress the hood's 
 # natural sack thickness where the hair covers it. Saturated ease preserves ordering of
 # lining/rim/outer folds, without a hard clipping plane or a loose patch through the hair.
 if trees and p.y>.040 and f>.40:
  hh=trees[0].ray_cast(vec((p.x,.28,p.z)),vec((0,-1,0)),.38)[0]
  valid=hh is not None and hh.y>.005
  back=hh.y if valid else float(np.interp(p.z,[1.34,1.39,1.415,1.45],[.111,.092,.080,.067]))
  # At a neck-edge ray, back may jump to inner rollback; zero at sewn neckline.
  clearance=p.y-back
  if clearance>.003:
   lim=.015
   mapped=.003+lim*(1-math.exp(-(clearance-.003)/lim))
   k=clamp((f-.39)/.28)*clamp(t/.26)
   p.y-=max(0.,clearance-mapped)*k
 return p
# Fit broad double layer over the sweatshirt's shoulder and back. The normal-displacement
# field is solved on the pattern, smoothed with its neighbors, then sampled for every thread.
# This leaves the seam line sewn, rather than displacing individual surface verts randomly.
Nc,Dc=96,24
fitfield=[[vec((0,0,0)) for i in range(Nc+1)] for j in range(Dc+1)]
if trees:
 flat=[[draft(2*pi*i/Nc,j/Dc) for i in range(Nc+1)] for j in range(Dc+1)]
 for rep in range(19):
  new=[]
  for j in range(Dc+1):
   row=[]
   for i in range(Nc+1):
    p=flat[j][i];d=fitfield[j][i].copy()
    if j>0 and j<Dc and i>0 and i<Nc:
     avg=sum((fitfield[jj][ii] for jj,ii in ((j-1,i),(j+1,i),(j,i-1),(j,i+1))),vec((0,0,0)))/4
     d=d*.4+avg*.6
    pt=p+d
    # True hood starts at shoulder seam; next two rows get gradual clearance.
    margin=.00055+.00385*min(1,j/3)
    if j:
     hit,n,fi,delta=trees[0].find_nearest(pt)
     if hit is not None:
      sd=(pt-hit).dot(n)
      # Avoid fictitious closure by the open neck; use signed distance to triangle plane
      # only within a few cm, where the normal has a well-defined cloth side.
      if sd<margin and delta<.026:d+=n*min(.012,margin-sd)
    row.append(d)
   new.append(row)
  fitfield=new
def surf_raw(a,t):
 u=clamp(a/(2*pi))*Nc;v=clamp(t)*Dc
 i=min(Nc-1,int(u));j=min(Dc-1,int(v));du=u-i;dv=v-j
 d=fitfield[j][i].lerp(fitfield[j][i+1],du).lerp(fitfield[j+1][i].lerp(fitfield[j+1][i+1],du),dv)
 return draft(a,t)+d
# Fair the hood's lateral folds where collar transitions into the compressed sack.
# Smooth the sewn shape as a connected tensor surface (not independent random vertices).
Ns,Ds=144,40
fairgrid=[[surf_raw(2*pi*i/Ns,j/Ds) for i in range(Ns+1)] for j in range(Ds+1)]
original=[[p.copy() for p in row] for row in fairgrid]
for rep in range(24):
 new=[[p.copy() for p in row] for row in fairgrid]
 for j in range(1,Ds+1):
  t=j/Ds
  for i in range(1,Ns):
   f=min(i/Ns,1-i/Ns)*2
   w=math.exp(-((f-.59)/.177)**4)*clamp(t/.14)
   if w<.002:continue
   p=fairgrid[j][i]
   left=fairgrid[j][i-1];right=fairgrid[j][i+1]
   if j==Ds:
    # Rolled edge only averages longitudinally, not pulling down into opening.
    n=(left+right)*.5
   else:
    bottom=fairgrid[j-1][i];top=fairgrid[j+1][i]
    n=(left+right)*.32+(bottom+top)*.18
   new[j][i]=p.lerp(n,w*.75).lerp(original[j][i],w*.013)
 fairgrid=new
def surf(a,t):
 u=clamp(a/(2*pi))*Ns;v=clamp(t)*Ds
 i=min(Ns-1,int(u));j=min(Ds-1,int(v));du=u-i;dv=v-j
 return fairgrid[j][i].lerp(fairgrid[j][i+1],du).lerp(fairgrid[j+1][i].lerp(fairgrid[j+1][i+1],du),dv)
def norm(a,t):
 # Product direction is piecewise for turns, always consistent around folded bag profile.
 da=.029;dt=.018
 s=(surf(clamp(a+da,0,2*pi),t)-surf(clamp(a-da,0,2*pi),t)).normalized()
 v=(surf(a,clamp(t+dt))-surf(a,clamp(t-dt))).normalized()
 return s.cross(v).normalized()
def wphys(p):
 if bonepool:
  bn={'Hips','Spine','Chest','Neck','Shoulder.L','Shoulder.R','UpperArm.L','UpperArm.R','Head'}
  ww={}
  for _,idx,dd in bonepool.find_n(p,8):
   w=1/(.003+dd)**2
   for refw in hoodie.data.vertices[idx].groups:
    name=hoodie.vertex_groups[refw.group].name
    if name in bn:ww[name]=ww.get(name,0)+w*refw.weight
  vals=sorted(ww.items(),key=lambda x:-x[1])[:4]
  if vals:
   tot=sum(w for n,w in vals)
   return {n:w/tot for n,w in vals}
 x,y,z=p
 # Bilateral chest support, garment not bound to head or free body. Through hem use Spine blend.
 n=clamp((z-1.397)/.09)*.15*clamp(1-abs(x)/.17)
 s=clamp((abs(x)-.046)/.103)*clamp((z-1.35)/.09)*.37
 sp=clamp((1.278-z)/.22)*.28
 return {'Chest':1-s-n-sp,'Shoulder.L' if x>=0 else 'Shoulder.R':s,'Neck':n,'Spine':sp}
def weights(ob):
 gr={}
 for v in ob.data.vertices:
  for name,w in wphys(v.co).items():
   if w>1e-6:
    if name not in gr:gr[name]=ob.vertex_groups.new(name=name)
    gr[name].add([v.index],w,'REPLACE')
 ob['One95_rest_space']=True
 return ob
# Shell/lining share terminal welds on a separate clean seam strip. Face rim folded under;
# no expensive runtime subdivision. All shell topology flows with panel warp.
N=44 if LOD else 72; D=10 if LOD else 18;U=N+1
def gidx(j,i):return j*U+i
grid=[surf(2*pi*i/N,j/D) for j in range(D+1) for i in range(U)]
gn=[norm(2*pi*i/N,j/D) for j in range(D+1) for i in range(U)]
# Dot norm at side/back expected to point outside exposed outer panel; for shell and lining
# positions choose the geometric centre of the cotton as +/- thickness.
faces=[(gidx(j,i),gidx(j,i+1),gidx(j+1,i+1),gidx(j+1,i)) for j in range(D) for i in range(N)]
def uvfun(face,j,k):
 row=k//U;col=k%U;side=0 if (face%N)<N//2 else 1
 v=row/D
 # two panels in one tile with gutter, not overlapping or mirrored
 xi=(col/(N/2)) if side==0 else ((col-N/2)/(N/2))
 # Draft length and crown taper affect pack; ample clearance all quadrants.
 return (.018+.49*side+(.456-.045*(1-v))*xi+.021*(1-v), .028+.94*v)
# Front overlap and compact back crease tolerate local thickness compression when 
# cloth folds sharply. Estimate curvature radius from adjacent surface tangents; clamp
# the liner's inward offset; keep mouth and seam thickness comfortably rounded.
smoothing_norms=[]
inside_offset=[]
for j in range(D+1):
 for i in range(U):
  q=gidx(j,i);n=gn[q];a=2*pi*i/N;t=j/D
  # Preserve true direction from the sewn surface, but let a few tenths of a mm 
  # squeeze at a tight turn instead of letting the facing invert.
  radius=.003
  for k in (gidx(j,i-1) if i else q,gidx(j,i+1) if i<N else q,gidx(j-1,i) if j else q,gidx(j+1,i) if j<D else q):
   if k==q:continue
   ang=math.acos(clamp(n.dot(gn[k]),-1,1))
   if ang>1.e-4:radius=min(radius,(grid[k]-grid[q]).length/(ang+.0001))
  compact=.00056*clamp((abs(2*(min(i,N-i)/N))-0.54)/.45)*(math.sin(pi*t)**2)
  inside_offset.append(max(.00014,min(.00144-compact,radius*.32)))
outer_grid=[p+n*.00072 for p,n in zip(grid,gn)]
shell=weights(mesh("WC3 | Hood 01 — shell • paired crown panels",outer_grid,faces,outer,uvfun))
inner=weights(mesh("WC3 | Hood 02 — brushed inner facing",[p-n*d for p,n,d in zip(outer_grid,gn,inside_offset)],[tuple(reversed(f)) for f in faces],lining,uvfun))
shell['thickness_mm']=1.44;shell['construction']="2-panel soft hood, center-back crown seam, two crossover ends, folded 7 mm cord casing"
# choose thinner return strip and manually rounded rim. Use tube helper for topstitched details;
# a flat crown seam folded into the panel is outlined with two fine raised seam lines.
def tube(n,centers,rad,mat,K=6,ellipse=1):
 if LOD:
  K=min(6,K)
  stride=2 if len(centers)>40 else (2 if len(centers)>12 else 1)
  inds=list(range(0,len(centers),stride))
  if inds[-1]!=len(centers)-1:inds.append(len(centers)-1)
  centers=[centers[i] for i in inds]
  if isinstance(rad,list):rad=[rad[i] for i in inds]
 v=[];fs=[];uvlist=[];last=None;ref=vec((1,0,0))
 for j,pt in enumerate(centers):
  pt=vec(pt);t=(vec(centers[min(j+1,len(centers)-1)])-vec(centers[max(0,j-1)])).normalized()
  if last is None: e=t.cross(ref if abs(t.dot(ref))<.87 else vec((0,1,0))).normalized()
  else:e=(last-t*t.dot(last)).normalized()
  h=t.cross(e);last=e.copy()
  r=rad[j] if isinstance(rad,list) else rad
  for i in range(K):
   a=2*pi*i/K;v.append(pt+e*(cos(a)*r)+h*(sin(a)*r*ellipse))
  if j:
   for i in range(K):fs.append(((j-1)*K+i,(j-1)*K+(i+1)%K,j*K+(i+1)%K,j*K+i))
 fs.append(tuple(reversed(range(K))));fs.append(tuple(range((len(centers)-1)*K,len(centers)*K)))
 def uvf(face,j,k):
  jj,ii=divmod(k,K)
  if face<(len(centers)-1)*K:
   ix=face%K;u=(ix+(1 if j in (1,2) else 0))/K
  else:u=.5+.4*cos(2*pi*ii/K)
  return (u*.98+.01,jj/(len(centers)-1)*.98+.01)
 return weights(mesh(n,v,fs,mat,uvf))
# Bind convex rolled lip, independently around each lap/front seam.
rimpts=[surf(2*pi*i/102,1) for i in range(103)]
tube("WC3 | Hood 03 — enclosed rim",rimpts,.00122,outer,8)
# Locate outside line a physical 4 mm from the rim by arc length. Offset towards viewer a fraction.
def inset(a,dist):
 prev=surf(a,1);tot=0
 for k in range(1,151):
  t=1-k/150;q=surf(a,t);d=(q-prev).length
  if tot+d>=dist:
   f=(dist-tot)/max(.000001,d);return (prev.lerp(q,f),t+(1-f)/150)
  tot+=d;prev=q
 return surf(a,0),0
# Twin front casing track, omit 3mm to avoid enveloping each returning rim near CF.
for w in (.0048,):
 pts=[]
 for i in range(121):
  a=.035+(2*pi-.07)*i/120;q,t=inset(a,w);n=norm(a,t);pts.append(q+n*.00092)
 tube("WC3 | Hood 04 — casing stitch",pts,.00030,thread,5)
# Hood center back visible seam follows the weight-bearing crown. Thread offset almost flat.
for j,theta in enumerate((pi-.017,pi+.017)):
 pts=[surf(theta,t/28)+norm(theta,t/28)*.00084 for t in range(29)]
 tube(f"WC3 | Hood 05{j} — centre back topstitch",pts,.00029,thread,5)
# Drawcord eyelets with crimped flange, inset rim and central bore. Mesh obtained by revolving
# a manufactured rivet profile; dark inner line kept visibly distinct from pale cotton.
def ring(n,c,axis,profile,mat,K=18):
 if LOD:K=min(K,12)
 nn=axis.normalized();ex=(vec((1,0,0))-nn*nn.x).normalized();ey=nn.cross(ex);v=[];fs=[]
 for z,r in profile:
  for k in range(K):
   a=2*pi*k/K;v.append(c+nn*z+(ex*cos(a)+ey*sin(a))*r)
 for j in range(len(profile)-1):
  for i in range(K):fs.append((j*K+i,j*K+(i+1)%K,(j+1)*K+(i+1)%K,(j+1)*K+i))
 def uvf(f,j,k):
  row,col=divmod(k,K);u=((f%K)+(j in (1,2)))/K;return (.01+.98*u,.01+.98*row/(len(profile)-1))
 return weights(mesh(n,v,fs,mat,uvf))
# Optional final bodice surface; world-space coordinates, unposed. Select only render body shell
# supplied by hoodie agent. Do not query original shorts or hood accessory.
# Update only the laces when tailoring the chest: earlier hood/hair fit stays untouched.
front_trees=trees
front_hoodie=hoodie
if front_bodice and Path(front_bodice).is_file() and front_bodice!=bodice:
 before=set(bpy.data.objects);front_trees=[]
 with bpy.data.libraries.load(str(Path(front_bodice).resolve()),link=False) as (fi,fo2):
  spec=os.environ.get('WC3_BODICE_OBJECT','Cloud cotton shell')
  fo2.objects=[n for n in fi.objects if spec in n]
 for ob in fo2.objects:
  if not ob or ob.type!='MESH':continue
  sc.collection.objects.link(ob)
  front_hoodie=ob
  bpy.context.view_layer.update()
  ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());pts=[ev.matrix_world@v.co for v in ev.data.vertices]
  front_trees.append(BVHTree.FromPolygons(pts,[list(p.vertices) for p in ev.data.polygons]))
 print("Hood laces against latest evaluated bodice:",front_bodice)
def fy(x,z):
 d=[(1.165,-.150),(1.205,-.149),(1.245,-.133),(1.270,-.116),(1.300,-.098),(1.330,-.084),(1.360,-.075),(1.385,-.066)]
 val=np.interp(z,[t[0] for t in d],[t[1] for t in d])
 if front_trees:
  hits=[b.ray_cast(vec((x,-.45,z)),vec((0,1,0)),.52)[0] for b in front_trees];hits=[p for p in hits if p is not None]
  if hits:val=min(p.y for p in hits)
 return val
stats=[]
for side in [-1,1]:
 a=(.315 if side==1 else 2*pi-.332)
 # Lower half of casing crossing. Ring should face out/front and slightly up.
 p,vt=inset(a,.0039);ax=norm(a,vt)
 if ax.y>0:ax=-ax
 # The terminal is a compact zone. Place against most forward adjacent fabric at eyelet centre.
 pn=vec((ax.x*.34,-.88, .37)).normalized()
 c=p-vec((0,.00115,0))
 label="L" if side==1 else "R"
 ring(f"WC3 | Hood 06 {label} — antique nickel eyelet",c,pn,[(-.00025,.00315),(-.00005,.0041),(.00035,.0044),(.00070,.00422),(.00075,.00305),(.00045,.00245),(-.0001,.00240)],metal,24)
 ring(f"WC3 | Hood 07 {label} — recessed bore",c,pn,[(.00015,.00252),(.00016,.00008)],dark,20)
 # Curve from punched terminal to gravity plumb, constrained by real sweater surface. 
 # Filter stations to remove mesh-scale bumps. Cord returns to the fabric rather than tracing
 # every bust contour; detached sections retain a continuous tension line.
 z0=c.z;end=(1.190 if side==1 else 1.203);dx=(.012 if side==1 else .018)
 pts=[]
 for k in range(39):
  t=k/38;z=z0-(z0-end)*t;x=c.x+side*(dx*t+.0032*sin(1.6*pi*t)*sin(pi*t))
  y=fy(x,z)-.0065-.002*sin(pi*t)**2
  if t<.24:
   tt=t/.24;sm=tt*tt*(3-2*tt)
   y=(c.y-.0013-.010*(1-math.exp(-t*36)))*(1-sm)+y*sm
  pts.append(vec((x,y,z)))
 # gravity-convex envelope: only short lower return and gentle finished tip
 for _ in range(11):
  y0=[p.y for p in pts]
  for k in range(2,len(pts)-1):
   w=k/(len(pts)-1);p=pts[k];relax=.86
   yavg=y0[k]*.22+.39*(y0[k-1]+y0[k+1]);p.y=min(y0[k]*(1-relax)+yavg*relax,fy(p.x,p.z)-.0060) if w>.19 else y0[k]*(1-relax)+yavg*relax
 pts[0]=c+pn*.00082
 tube(f"WC3 | Hood 08 {label} — plaited cord",pts,.00142,cord,8)
 t=(pts[-1]-pts[-2]).normalized();base=pts[-1]-t*.0009
 cs=[base+t*r for r in (0,.00048,.001,.0061,.0076,.0081)]
 tube(f"WC3 | Hood 09 {label} — tipped lace",cs,[.00148,.00175,.00181,.00168,.00158,.00128],aglet,10)
 for j,d in enumerate((.00095,.00205)):
  tc=[base+t*(d+v) for v in (-.00019,0,.00018)]
  tube(f"WC3 | Hood 10{j} {label} — crimp",tc,[.00175,.00188,.00175],metal,10)
 stats.append((label,tuple(round(x,4) for x in c),round((z0-end)*100,1)))
# Isolated construction outlines 1:1, no visual geometry or body modifications.
# Hide drafting collection in production; keep measured draft stations as metadata.
shell['side_grain']="rim-to-neck warp; crown seam follows centre back"
shell['hood_face_opening_m']=round(sum((rimpts[i]-rimpts[i-1]).length for i in range(1,len(rimpts))),5)
shell['garment']='White Cozy III'
# clear accidental secondary data used *only* for raycasting, preserving output collection
for ob in list(bpy.data.objects):
 if coll not in ob.users_collection:bpy.data.objects.remove(ob,do_unlink=True)
sc['components']="hood shell + lining (1.44 mm double layer), folded rim, twin center back seam, drawcords & nickel eyelets"
sc['draft_neck']='front: z=1.359 / y=-.0715; side: (+/-.081,.025,1.414); back: (0,.081,1.408)'
sc['documentation']="This source contains just the new hood construction. Objects in bind pose, suitable for append and bind to One95 rig."
print('HOOD',len(coll.objects),'V',sum(len(o.data.vertices) for o in coll.objects),'TRIS',sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in coll.objects))
print('LACES',stats)
bpy.context.preferences.filepaths.save_version=0
if LOD:
 # LOD uses three geometry batches (all cloth and thread, nickel hardware, eyelet recess),
 # preserving material subslots / UVs for atlasing at integration.
 groupings=[("Fabric and stitching",[o for o in coll.objects if any(x in o.name for x in ('shell','facing','enclosed','stitch','plaited'))]),
            ("Hardware",[o for o in coll.objects if any(x in o.name for x in ('nickel','tipped','crimp'))]),
            ("Eyelet bore",[o for o in coll.objects if "recessed" in o.name])]
 for label,obs in groupings:
  if not obs:continue
  bpy.ops.object.select_all(action="DESELECT")
  for ob in obs:ob.select_set(True)
  bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join()
  bpy.context.object.name='WC3 | Hood LoD1 — '+label
 print("LOD1 batches",len(coll.objects),"triangles",sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in coll.objects))
bpy.ops.wm.save_as_mainfile(filepath=str(out/("Hood-trims-One95-FairCollar2-LOD1.blend" if LOD else "Hood-trims-One95-FairCollar2.blend")),compress=True)
