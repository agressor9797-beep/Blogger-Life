def textile(name,rough):
 mat=material(name,(.4,.4,.4),rough);nt=mat.node_tree;bs=nt.nodes['Principled BSDF']
 im=b.data.images.new(name,1024,1024,alpha=False);im.pixels.foreach_set(np.fromfile(name+'.bin','f'));im.filepath_raw=os.path.abspath(name+'.png');im.file_format='PNG';im.save();im.pack()
 tx=nt.nodes.new('ShaderNodeTexImage');tx.image=im;tx.location=(-520,260);nt.links.new(tx.outputs[0],bs.inputs[0]);bs.inputs['Specular IOR Level'].default_value=.21
 return mat
def mapping(ob,n,k):
 me=ob.data;uv=me.uv_layers.new(name='Surface')
 for l in me.loops:
  i=l.vertex_index;uv.data[l.index].uv=((i%(n+1))/n,(i//(n+1))/k)
def weld(ob):
 bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000035);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free()
def discard(ob):b.data.objects.remove(ob,do_unlink=True)
discard(B['Denim seams'])
# Remove the fused fringe and replace the old upper leg transition.
for nm in ['Skin shell','Trim shell','Denim shell','Satin shell']:
 ob=B[nm];me=ob.data;bm=bmesh.new();bm.from_mesh(me)
 if nm=='Skin shell':
  geo=[v for v in bm.verts if abs(loc(v.co)[0])<105 and 480<loc(v.co)[1]<570]
  faces=set(f for v in geo for f in v.link_faces)
  bmesh.ops.bisect_plane(bm,geom=geo+list(faces)+list({e for f in faces for e in f.edges}),plane_co=P(0,525,0),plane_no=(0,0,1),dist=.000001)
 def inside(v):
  x,t,d=loc(v.co)
  return 368<t<524.999 and abs(x)<103 or (t>=497 and t<550 and abs(x)<28 and d>35)
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if inside(v)],context='VERTS')
 if nm=='Skin shell':
  edges=[e for e in bm.edges if e.is_boundary and all(524.998<loc(v.co)[1]<525.002 and abs(loc(v.co)[0])<97 for v in e.verts)]
  print('upper thigh edges',len(edges))
  for t,scale in [(511,1.045),(497,1.038),(480,1.035),(464,1.014),(450,.978),(429,.91)]:
   new=bmesh.ops.extrude_edge_only(bm,edges=edges)['geom']
   vv=[p for p in new if isinstance(p,bmesh.types.BMVert)]
   for v in vv:
    x,_,d=loc(v.co);mid=copysign(44,x)
    dx=(x-mid)*scale;dz=(d+8)*scale
    rad=max(1,sqrt(dx*dx+dz*dz));limit=min(1,38/rad)
    v.co=P(mid+dx*limit,t,-8+dz*limit)
   edges=[e for e in new if isinstance(e,bmesh.types.BMEdge) and e.is_boundary]
   for f in new:
    if isinstance(f,bmesh.types.BMFace):f.smooth=True
  # The unwrapped continuation uses solid skin beneath the hem.
  me.materials.append(material('Upper leg',(.83,.477,.343),.68))
  for f in bm.faces:
   if 421<loc(f.calc_center_median())[1]<525 and abs(loc(f.calc_center_median())[0])<100:f.material_index=1
 bm.to_mesh(me);bm.free();me.update()
denim=textile('denim',.78)
def panel(u,v,sg,r=0):
 a=pi*u
 # Pattern transitions from a shared waist to the two curved leg openings.
 h=min(1,max(0,(v-.34)/.66));h=h*h*(3-2*h)
 end=471-20*sin(a)**2+5*u+1.15*sin(23*a+sg)+.8*sin(39*a)
 t=(1-v)*(359-10*sin(a))+v*end
 w=62+29*sin(v*pi*.62)
 dep=43+16*sin(v*pi*.8);base=-3-14*sin(v*pi*.76)
 x=w*sin(a);d=base+dep*cos(a)
 b0=-1.24+u*(pi+2.48)
 X=44.6+46.0*sin(b0);D=-10+54*cos(b0)
 x+=h*(X-x);d+=h*(D-d)
 fold=1.36*sin(42*v+3*cos(5*a)+sg)*exp(-((v-.76)/.22)**2)+.55*sin(81*v+2*cos(7*a))*sin(v*pi)
 return P(sg*(x+(fold+r)*sin(b0 if v>.74 else a)),t,d+(fold+r)*cos(b0 if v>.74 else a))
panels=[]
for sg in [-1,1]:
 ob=grid('Shorts',denim,56,26,lambda u,v:panel(u,v,sg));mapping(ob,56,26);panels.append(ob)
def bridge(u,v,back=False):
 p=panel(1 if back else 0,v,1)
 x,t,d=loc(p)
 return P((2*u-1)*x,t,d)
for back in (False,True):
 ob=grid('Gusset',denim,6,26,lambda u,v:bridge(u,v,back));mapping(ob,6,26);panels.append(ob)
shorts=combine(panels,'Shorts');weld(shorts)
paths('Seam',(.184,.254,.346),.78,0,.72)
for sg in (-1,1):
 for u in [.483,.502,.522]:line([panel(u,v,sg,.65) for v in np.linspace(0,1,24)])
 for delta in [0,.025]:
  line([panel(.136+.27*u,.016+.29*sqrt(u)+delta,sg,1) for u in np.linspace(0,1,27)])
 for delta in [0,.026]:
  line([panel(u,.078+delta,sg,1) for u in np.linspace(.035,.98,39)])
 line([panel(u,.962,sg,.79) for u in np.linspace(.01,.99,50)])
paths('Selvedge',(.81,.8,.74),.85,0,1.24)
for sg in (-1,1):
 line([panel(u,1,sg,.18) for u in np.linspace(0,1,80)])
paths('Thread',(.85,.82,.74),.77,0,.36)
random.seed(43)
for sg in (-1,1):
 for j in range(50):
  u=random.uniform(.03,.94);l=random.uniform(1.7,7.1)
  p=panel(u,1,sg,.7);line([p,p+V((.001,0,-.0012*l)),p+V((.003,.001,-.002*l))],True)
 for u,w,l in [(.11,.23,10),(.148,.17,7),(.315,.041,6),(.07,.024,7)]:
  pts=[]
  for q in np.linspace(0,1,20):
   p=panel(u+w*q,1,sg,1.17);p.z-=sin(pi*q)*l/500;pts.append(p)
  line(pts)
paths('Saddle',(.77,.61,.41),.72,0,.34)
for sg in (-1,1):
 for u in np.arange(.05,.46,.015):
  line([panel(u+k,.945,sg,.97) for k in [0,.005,.01]])
 for gap in (0,.018):
  line([panel(.635+u*.247,.335+gap+u*.06,sg,1) for u in np.linspace(0,1,16)])
 for a,b0 in [((.635,.335),(.64,.668)),((.64,.668),(.74,.77)),((.74,.77),(.872,.693)),((.872,.693),(.882,.395))]:
  line([panel(a[0]+u*(b0[0]-a[0]),a[1]+u*(b0[1]-a[1]),sg,1) for u in np.linspace(0,1,12)])
leather=material('Leather',(.016,.012,.014),.48)
def belt(u,v):
 x,t,d,w=spline([(8,361,52,10),(10,381,54,9),(8,412,48,8),(10,453,41,7.5),(16,489,42,6.9),(22,523,48,6.6)],v)
 return P(x+(u-.5)*w*2,t+3*(u-.5)*v,d+sin(u*pi)*1.3)
grid('Belt',leather,6,32,belt)
paths('Clasp',(.6,.39,.19),.29,.81,.97)
for v in (.953,.977):line([belt(u,v)+V((0,-.001,0)) for u in np.linspace(0,1,9)])
def band(u,v,r=0):
 a=tau*u
 y=cos(a)
 return P((64+6*v+r)*sin(a),347+20*v-10*sin(a)**2,(46+8*v+r)*y-2*v-2*y**7)
waist=grid('Waistband',leather,88,5,band);weld(waist)
paths('Leather edge',(.23,.135,.071),.65,.3,.44)
for j in [.1,.91]:line([band(u,j,.85) for u in np.linspace(.035,.965,90)])
for i in [.075,.222,.36,.48,.52,.64,.778,.925]:
 grid('Loop',denim,4,10,lambda u,v:band(i+.017*(u-.5),1.27*v-.09,.4+sin(pi*v)*1.8))
# Raised enamel and cast rim, set above the old central medallion
emerald=material('Jade',(.018,.158,.087),.25,.25)
def badge(u,v):
 a=tau*u;r=v*(11+1.9*cos(4*a))
 return P(r*sin(a),357+r*.94*cos(a),57+1.8*(1-v*v))
grid('Enamel',emerald,40,4,badge)
paths('Filigree',(.79,.48,.21),.24,.86,.92)
line([badge(u,1) for u in np.linspace(0,1,53)])
for j in range(4):
 line([P((4+3.1*cos(u))*cos(j*pi/2)-3.4*sin(u)*sin(j*pi/2),357+(4+3.1*cos(u))*sin(j*pi/2)+3.4*sin(u)*cos(j*pi/2),59) for u in np.linspace(0,tau,15)])
