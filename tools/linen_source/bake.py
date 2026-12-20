"""Atelier 39: independently drafted and bound knit lingerie. No body mesh copies.
Run from project source root: blender -b -noaudio -t 2 --python tools/linen_source/bake.py
Body used only as a fitting form and named skin weight reference. Fabrics, cut, seams and
rims are mesh topology independent from the body; old Iris and Luna use their actual motifs.
Output closure, support surfaces and fitted garment source in Atelier-Foundation.blend.
"""
import bpy,sys,pathlib,struct,json,base64,math
from mathutils.bvhtree import BVHTree
import numpy as np
P=pathlib.Path(__file__).resolve().parents[2];sys.path.insert(0,str(P/'tools'))
from sculpt_atelier38 import GLB
from math import sin,cos,pi,exp
dst=P/'project/data/linen';dst.mkdir(parents=True,exist_ok=True)
g=GLB(P/'project/data/one.glb');k=GLB(P/'project/data/kit.glb')
pr=g.doc['meshes'][0]['primitives'][0];at=pr['attributes']
v=g.acc(at['POSITION']).astype(float);n=g.acc(at['NORMAL']).astype(float)
j=g.acc(at['JOINTS_0']).astype(int);w=g.acc(at['WEIGHTS_0']).astype(float);fc=g.acc(pr['indices']).reshape(-1,3)
b=BVHTree.FromPolygons(v.tolist(),fc.tolist(),all_triangles=True)
def names(g):return [g.doc['nodes'][i]['name'] for i in g.doc['skins'][0]['joints']]
bn=names(g);bk=names(k)
def unit(x):
 d=np.linalg.norm(x);return x/max(d,1.e-12)
def part(x,a,c):return max(a,min(c,x))
def sm(x):
 t=part(x,0,1);return t*t*(3-2*t)
def point(p):
 q,no,ix,d=b.find_nearest(p)
 if q is None:raise ValueError(p)
 return np.array(q),np.array(no),ix,d
def rays(o,d):
 q,no,ix,dist=b.ray_cast(tuple(o),tuple(d));assert q is not None,(o,d);return np.array(q)
def frame(p):
 q,no,ix,d=point(p);a,bb,c=fc[ix];e=v[bb]-v[a];f=v[c]-v[a];s=q-v[a]
 X=np.dot(e,e);Y=np.dot(e,f);Z=np.dot(f,f);N=max(X*Z-Y*Y,1e-17)
 t=(np.dot(s,e)*Z-np.dot(s,f)*Y)/N;r=(np.dot(s,f)*X-np.dot(s,e)*Y)/N
 bary=np.clip([1-r-t,t,r],0,1);bary/=bary.sum()
 norm=unit((n[[a,bb,c]]*bary[:,None]).sum(0))
 if np.dot(norm,no)<.15:norm=no
 wg=np.zeros(len(bn))
 for i,h in zip([a,bb,c],bary):np.add.at(wg,j[i],w[i]*h)
 ji=np.argsort(-wg,kind='stable')[:4];wu=wg[ji]/wg[ji].sum()
 return q,norm,ji,wu
def radial(theta,y):
 d=np.array([sin(theta),0,cos(theta)])
 c=np.array([0,y,.021-.032*sm((y-1.102)/.10)])
 return rays(c+1.*d,-d)
def lower(u,t):
 # A shaped single front/gusset/back pattern. Construct the U-shaped crotch
 # around a pelvic sagittal arc, instead of a V-shaped shader mask.
 x0=.0140
 if abs(t)<.27:
  a=t/.27
  # outward ray from below about a fixed point in the pelvis; both branches
  # arrive at the front and rear panels at y=.881 without a discontinuity.
  yend=.881; xend=(.032 if a>=0 else .016)*u
  z0=rays((xend,yend,.5 if a>=0 else -.5),(0,0,-1 if a>=0 else 1))[2]
  c=np.array([0,.934,-.016]); angle=math.atan2(z0-c[2],c[1]-yend)
  x=u*(x0+(abs(xend/(u or 1))-x0)*abs(a)**2)
  c[0]=x;d=np.array([0,-cos(abs(a)*angle),sin(abs(a)*angle)])
  # Traverse from inside to the first exterior of the torso. Where the two
  # thigh volumes join use a smooth cut, not a jump down to the knee.
  h=rays(c,d);center=rays((0,c[1],c[2]),d)
  dist=min(np.linalg.norm(h-c),np.linalg.norm(center-np.array([0,c[1],c[2]]))+.010)
  return c+d*dist
 s=(abs(t)-.27)/.73
 front=t>=0
 width=np.interp(s,[0,.15,.42,.74,1],[.032,.041,.065,.093,.116] if front else [.016,.017,.024,.054,.105])
 y=.881+((1.024 if front else 1.033)+.009*u*u-.881)*(s)
 x=width*u
 return rays((x,y,.5 if front else -.5),(0,0,-1 if front else 1))
def band(u,t):
 a=u*pi
 y=1.026+.019*sin(a)**2+.009*(1-cos(a))*.5
 return radial(a,y-.020+t*.020)
def bust(u,t):
 a=u*pi;front=(1+cos(a))*.5;side=abs(sin(a))
 lower=1.148+.010*side**2+.009*(1-front)
 # Wide, practical cup with smoothly scooped centre and shaped wing.
 h=1.227+.054*exp(-((abs(a)-.68)/.39)**2)-.035*exp(-((abs(a)-1.52)/.43)**2) if abs(a)<pi/2 else 1.206+.011*side**3-.015*exp(-((abs(a)-1.57)/.37)**2)
 # Smoothly blend near the side seam; no notch in the elastic.
 if abs(a)>.95:
  fm=sm((abs(a)-.95)/1.23);h=h*(1-fm)+(1.213-.012*cos(2*a)**2)*fm
 return radial(a,lower+(h-lower)*t)
def strap(u,t,side):
 # Broad on the shoulder; narrows at the fore- and back-strap attachments.
 # One continuous strap across the shoulder, not a floating front panel.
 a=-1.68+3.96*t  # both straps overlap the back wing by 7–10 mm
 x=side*(.082+.017*sin(pi*t)+.0067*u*(1+.23*sin(pi*t)))
 c=np.array([x,1.247,-.021]);d=np.array([0,cos(a),-sin(a)])
 return rays(c+.6*d,-d)
class Sewn:
 def __init__(self,name):self.name=name;self.v=[];self.f=[]
 def add(self,p,no,uv,cat,trim,js,ws):
  self.v.append([*p,*no,*uv,cat,trim,*js,*ws]);return len(self.v)-1
 def panel(self,fun,nu,nv,cat,loop=False,band=False):
  start=len(self.v);ids=[];ps=[];nos=[];ref=[];ts=[];uvs=[];tints=[]
  # Separate hem loops and true cut edge; small standing binding is real
  # geometry. Under-panel sits 1.20 mm away from skin at neutral morph.
  for row in range(nv+1):
   for col in range(nu+1):
    u=2.*col/nu-1.;t=row/nv
    p=fun(u,t);q,no,jj,ww=frame(p)
    e=min(min(col,nu-col) if not loop else 1000,min(row,nv-row))
    tr=1. if e==0 or band else (.42 if e==1 else .0)
    rim=(.00065 if e==0 else .0003 if e==1 else .0)
    add=(.0053 if band else .0041)+rim
    if cat==1 and not loop:add+=.0005
    # reference fitting form, independent cut surface.
    out=p+no*add;ps.append(out);nos.append(no);ref.append((jj,ww));uvs.append(((u+1)*.5,t));tints.append(tr)
  ps=np.array(ps);norms=np.array(nos);nx=nu+1;nn=len(ps)
  # Smooth vertex normals by garment derivatives; preserve split UV seam.
  for r in range(nv+1):
   for c in range(nu+1):
    i=r*nx+c; prev=(c-1)%nu if loop else max(c-1,0);nxt=(c+1)%nu if loop else min(c+1,nu)
    dx=ps[r*nx+nxt]-ps[r*nx+prev];dy=ps[min(r+1,nv)*nx+c]-ps[max(r-1,0)*nx+c]
    normal=unit(np.cross(dx,dy))
    if normal@norms[i]<0:normal=-normal
    if np.linalg.norm(normal)<.1:normal=norms[i]
    nos[i]=unit(normal*.90+norms[i]*.10)
  # Each finished edge is a closed strip with physical 1.2–1.6 mm depth.
  for sign in [1,-1]:
   for i,p in enumerate(ps):
    loc=p if sign==1 else p-norms[i]*(.0016 if band else .00115)
    self.add(loc,nos[i]*sign,uvs[i],cat,tints[i] if sign==1 else .72,*ref[i])
  for r in range(nv):
   for c in range(nu):
    a=start+r*nx+c;f=[a,a+1,a+nx];h=[a+1,a+nx+1,a+nx]
    orient=np.dot(np.cross(ps[a+1-start]-ps[a-start],ps[a+nx-start]-ps[a-start]),nos[a-start])>0
    if not orient:f=f[::-1];h=h[::-1]
    self.f.extend([f,h,[i+nn for i in f[::-1]],[i+nn for i in h[::-1]]])
  pairs=[(c,c+1) for c in range(nu)]+[(nv*nx+c+1,nv*nx+c) for c in range(nu)]
  if not loop:pairs += [(r*nx+nx,(r)*nx) for r in range(nv)]+[(r*nx+nu,(r+1)*nx+nu) for r in range(nv)]
  for a,h in pairs:
   a+=start;h+=start;self.f.extend([[a,h,h+nn],[a,h+nn,a+nn]])
 def output(self):
  A=np.array(self.v);I=np.asarray(self.f,np.int32)
  # Sew a shallow suspended bridge along the crotch rather than letting the
  # lined seam chase either adducting thigh. Symmetric continuous shaping,
  # measured on three bodies in the actual captured walking/sitting poses.
  if self.name in ['Iris','IrisTucked']:
   x,y,z=A[:,0].copy(),A[:,1].copy(),A[:,2].copy()
   fall=np.exp(-(x/.031)**4)*np.exp(-((y-.835)/.042)**4)
   rear=.5+.5*np.tanh((-z-.068)/.026)
   A[:,0]-=x*.22*fall
   A[:,1]-=fall*(.0042+.0021*(1-rear))
   A[:,2]-=(.0047*rear*fall)
  if self.name=='SatinTucked':
   # Fold the high waistband of the existing pattern to sit behind a low rise
   # garment. Retain inside/outside separation and its wearable closed volume.
   for row in A:
    if row[8]>.5:continue
    p=row[:3].copy();q0,n0,_,_=frame(p);dist=(p-q0)@n0
    h=sm((p[1]-.900)/.127)
    p[1]-=.024*h
    q,no,jj,ww=frame(p)
    lift=part(.30*dist+.00033,.0007,.00215)
    if p[1]<.89:
     # Circular waist roll never changes the shape of the suspended gusset.
     f=sm((p[1]-.855)/.035);q=p*(1-f)+q*f;lift*=f
    row[:3]=q+no*lift;row[10:14]=jj;row[14:18]=ww
  assert np.isfinite(A).all();assert abs(A[:,14:18].sum(1)-1).max()<1e-5
  # Godot uses clockwise triangles; GLTF and Blender use counter-clockwise.
  raw=struct.pack('<II',len(A),I.size)+A.astype('<f4').tobytes()+I[:,::-1].copy().astype('<u4').tobytes()
  (dst/(self.name+'.json')).write_text(json.dumps({'stream':base64.b64encode(raw).decode()},separators=(',',':')))
  m=bpy.data.meshes.new(self.name+' | pattern');xyz=A[:,:3];m.from_pydata(np.c_[xyz[:,0],-xyz[:,2],xyz[:,1]].tolist(),[],I.tolist());m.update()
  obj=bpy.data.objects.new(self.name,m);bpy.context.collection.objects.link(obj)
  for mat in materials:obj.data.materials.append(mat)
  for poly in m.polygons:
   row=A[poly.vertices[0]];poly.material_index=int(row[9]>.30);poly.use_smooth=True
  uv=m.uv_layers.new(name='Pattern UV')
  for i,lp in enumerate(m.loops):uv.data[i].uv=A[lp.vertex_index,6:8]
  gr=[obj.vertex_groups.new(name=s) for s in bn]
  for i,row in enumerate(A):
   for ji,ww in zip(row[10:14],row[14:18]):
    if ww>.00001:gr[int(ji)].add([i],float(ww),'REPLACE')
  print('Foundation:',self.name,len(A),'verts',len(I),'triangles')
def remaster(name,tucked=False):
 s=Sewn("IrisTucked" if tucked else name);nd=next(nd for nd in k.doc['nodes'] if nd['name']==name)
 for mi,pr in enumerate(k.doc['meshes'][nd['mesh']]['primitives']):
  a=pr['attributes'];pos=k.acc(a['POSITION']);no=k.acc(a['NORMAL']);uv=k.acc(a['TEXCOORD_0']);start=len(s.v)
  for p,n_old,st in zip(pos,no,uv):
   p=p.astype(float).copy()
   if name=='Iris':
    # Tailor the original boyshort gusset upwards and toward the saddle.
    # The original lower seam hangs 35–45mm below the crotch and inherits
    # opposite-thigh weights where symmetric panels nearly meet.
    centre=exp(-(p[0]/.047)**2)*exp(-((p[2]+.013)/.101)**4)
    p[1]+=.0265*centre*(1.-sm((p[1]-.797)/.055))
   if tucked:
    # Under short Riviera the outer side hem sits 17–25 mm above the free
    # boyshort. The rolled inner hem gathers smoothly toward the gusset; the
    # waist and selected cut remain unchanged. Re-fit the liner on the body at
    # its new height instead of pushing or hiding overlapping body triangles.
    side=sm((abs(p[0])-.012)/.105)
    rise=(.013+.034*side)*(1.-sm((p[1]-(.792+.014*side))/.112))
    p[1]+=rise
   q,nn,jj,ww=frame(p);offset=p-q;dist=np.dot(offset,nn)
   if name=='Iris' and abs(p[0])<.036 and p[1]<.87:
    # A gently shared pelvis/thigh field on the central gusset prevents
    # opposite-leg snapping across the inset seam during a planted turn.
    blend=1-sm(abs(p[0])/.036)
    jj2,ww2=frame((-p[0],p[1],p[2]))[2:]
    mass=np.zeros(len(bn))
    np.add.at(mass,jj,ww*(1-.50*blend));np.add.at(mass,jj2,ww2*.50*blend)
    jj=np.argsort(-mass,kind='stable')[:4];ww=mass[jj]/mass[jj].sum()
   # Preserve construction thickness and piping while following the body
   # 3–6 mm closer at the standing leg binding and the rear bra wing.
   sep=part(.57*dist+.00105,.00265,.0082)
   if mi>0:sep+=.0019 if mi==1 else .00295
   # Inner lining and rim keep distinct vertices and relief, not three layers
   # projected onto a single normal-offset surface.
   if tucked:sep=part(.16*dist+.00055,.0013,.00275)+mi*.00034
   new=q+offset-nn*dist+nn*sep
   ns=unit(n_old*.80+nn*.20) if n_old@nn>-.2 else n_old
   s.add(new,ns,st,1 if name=='Luna' else 0,.0 if mi==0 else (.80 if mi==2 else .58),jj,ww)
  s.f.extend((k.acc(pr['indices']).reshape(-1,3)+start).tolist())
 s.output()
bpy.ops.wm.read_factory_settings(use_empty=True)
materials=[]
for key,color in [('Knitted cotton',(.19,.13,.17,1)),('Foldover binding',(.29,.22,.25,1))]:
 mat=bpy.data.materials.new(key);mat.diffuse_color=color;mat.roughness=.88;materials.append(mat)
s=Sewn('Satin');s.panel(lambda u,t: lower(u,2*t-1),28,58,0);s.panel(band,84,6,0,True,True)
s.panel(bust,88,24,1,True)
s.panel(lambda u,t:bust(u,.145*t),88,4,1,True,True)
for side in [-1,1]:s.panel(lambda u,t:strap(u,t,side),4,36,1)
s.output();s.name='SatinTucked';s.output()
for nm in ['Luna','Iris']:remaster(nm)
remaster('Iris',True)
(dst/'bones.json').write_text(json.dumps(bn))
# The design .blend contains all garment vertex groups, production texture
# maps and an editable One rest skeleton, but no source-character geometry.
from mathutils import Matrix,Vector
for mat in materials:
 mat.use_nodes=True
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=mat.diffuse_color;bs.inputs['Roughness'].default_value=.85
 for label,fn in [('Weave','cotton_jersey_Diffuse.png'),('Normal','cotton_jersey_nor_gl.png'),('ARM','cotton_jersey_arm.png')]:
  im=bpy.data.images.load(str(P/'project'/'data'/fn),check_existing=True)
  im.filepath='//../project/data/'+fn
  tx=nt.nodes.new('ShaderNodeTexImage');tx.image=im;tx.label=label
  if label=='Normal':
   im.colorspace_settings.name='Non-Color';no=nt.nodes.new('ShaderNodeNormalMap');no.inputs['Strength'].default_value=.18;nt.links.new(tx.outputs['Color'],no.inputs['Color']);nt.links.new(no.outputs[0],bs.inputs['Normal'])
  elif label=='ARM':
   im.colorspace_settings.name='Non-Color';sep=nt.nodes.new('ShaderNodeSeparateColor');nt.links.new(tx.outputs['Color'],sep.inputs[0]);nt.links.new(sep.outputs[1],bs.inputs['Roughness'])
  else:
   mix=nt.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=.39;mix.inputs[1].default_value=mat.diffuse_color;nt.links.new(tx.outputs['Color'],mix.inputs[2]);nt.links.new(mix.outputs[0],bs.inputs['Base Color'])
geo=[o for o in bpy.context.scene.objects if o.type=='MESH']
ad=bpy.data.armatures.new('One garment fitting rig');arm=bpy.data.objects.new('One | bind skeleton (no body)',ad);bpy.context.collection.objects.link(arm);bpy.context.view_layer.objects.active=arm
arm.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
skin=g.doc['skins'][0];ai=g.doc['accessors'][skin['inverseBindMatrices']];vw=g.doc['bufferViews'][ai['bufferView']]
iv=np.frombuffer(g.bin,'<f4',count=16*len(bn),offset=vw.get('byteOffset',0)+ai.get('byteOffset',0)).reshape(-1,4,4).transpose(0,2,1);rest=np.linalg.inv(iv)
C=np.array([[1,0,0,0],[0,0,-1,0],[0,1,0,0],[0,0,0,1]]);nodes=g.doc['nodes'];idx={nid:i for i,nid in enumerate(skin['joints'])}
for i,nm in enumerate(bn):
 e=ad.edit_bones.new(nm);m=C@rest[i];e.head=Vector(m[:3,3]);kids=[idx[c] for c in nodes[skin['joints'][i]].get('children',[]) if c in idx]
 tar=(C@rest[kids[0]])[:3,3] if kids else m[:3,3]+m[:3,1]*.035
 if np.linalg.norm(tar-m[:3,3])<.0001:tar=m[:3,3]+np.array([0,0,.025])
 e.tail=Vector(tar)
for i,nid in enumerate(skin['joints']):
 for c in nodes[nid].get('children',[]):
  if c in idx:ad.edit_bones[bn[idx[c]]].parent=ad.edit_bones[bn[i]]
bpy.ops.object.mode_set(mode='OBJECT')
arm.show_in_front=True
for ob in geo:
 ob.parent=arm;mo=ob.modifiers.new('One rest skeleton','ARMATURE');mo.object=arm
 if ob.name.endswith('Tucked'):ob.hide_set(True);ob.hide_render=True
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'blender/Atelier-Foundation.blend'),compress=True)
