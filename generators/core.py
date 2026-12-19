exec(open('init.py').read())
random.seed(22)
s.view_settings.look='AgX - Medium High Contrast'
s.world.color=(.055,.084,.106)
for ob in s.objects:
 if ob.type=='LIGHT':ob.data.energy*=1.24
for k in ['shirt','sneakers','shorts']:B[k].hide_render=True;B[k].hide_set(True)
def mat(name,c,r=.56,metal=0,freq=0):
 m=b.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*c,1);nt=m.node_tree;bs=nt.nodes['Principled BSDF'];bs.inputs[0].default_value=(*c,1);bs.inputs['Roughness'].default_value=r;bs.inputs['Metallic'].default_value=metal
 if freq:
  def node(n,x,y):
   q=nt.nodes.new('ShaderNode'+n);q.location=(x,y);return q
  def link(a,i,b,j):nt.links.new(a.outputs[i],b.inputs[j])
  coord=node('TexCoord',-1260,0);noise=node('TexNoise',-1020,220);noise.inputs['Scale'].default_value=freq;noise.inputs['Detail'].default_value=3;link(coord,'Object',noise,0 if False else 'Vector')
  wave=node('TexWave',-1020,-210);wave.bands_direction='DIAGONAL';wave.inputs['Scale'].default_value=freq*.19;wave.inputs['Distortion'].default_value=2.;link(coord,'UV',wave,0)
  weave=node('MixRGB',-750,0);weave.inputs[0].default_value=.31 if r>.5 else .06;link(noise,0,weave,1);link(wave,'Fac',weave,2)
  bump=node('Bump',-370,-250);bump.inputs['Strength'].default_value=.23;bump.inputs['Distance'].default_value=.00065;link(weave,0,bump,'Height');link(bump,0,bs,'Normal')
  ramp=node('ValToRGB',-470,500)
  for e,v in zip(ramp.color_ramp.elements,[.41,1.65]):e.color=(*(a*v for a in c),1)
  link(weave,0,ramp,0);link(ramp,0,bs,0)
  rr=node('MapRange',-480,100);rr.inputs[3].default_value=r-.14;rr.inputs[4].default_value=r+.14;link(noise,0,rr,0);link(rr,0,bs,'Roughness')
 return m
jersey=mat('01 | Noir rib',(.016,.013,.019),.61,0,440)
jean=mat('02 | Stone wash',(.32,.516,.71),.74,0,560)
hide=mat('03 | Nappa',(.019,.017,.024),.375,.04,370)
trim=mat('Piping',(.042,.036,.044),.45)
silver=mat('Brushed nickel',(.63,.65,.7),.24,.88)
gold=mat('Champagne',(.81,.52,.24),.28,.82)
ice=mat('Bleached cotton',(.78,.846,.91),.73)
seam=mat('Indigo',(.109,.201,.322),.75)
thread=mat('Sand thread',(.84,.683,.443),.73)
green=mat('Jade',(.026,.26,.137),.23,.41)
milk=mat('Porcelain leather',(.87,.864,.805),.46,0,330)
D={}
def use(k):
 global group
 group=k;D[k]=[[],[],[],[]]
def grid(m,n,k,f,flip=False):
 vs,fs,ms,uv=D[group];start=len(vs)
 for j in range(k+1):
  for i in range(n+1):
   vs.append(np.array(f(i/n,j/k)));uv.append((i/n,j/k))
   if i*j:
    a=len(vs)-1;p=[a-n-2,a-n-1,a,a-n-1+0] if False else [a-n-2,a-n-1,a,a-1]
    fs.append(p[::-1] if flip else p);ms.append(m)
def tube(m,r,n,f,steps=4,taper=False):
 points=[np.array(f(i/n),float) for i in range(n+1)];ax=[];prev=None
 for i,p in enumerate(points):
  t=V(points[min(i+1,n)]-points[max(i-1,0)]).normalized()
  a=t.orthogonal().normalized() if prev is None else (prev-t*prev.dot(t)).normalized()
  ax.append((np.array(a),np.array(t.cross(a))));prev=a
 def pos(u,v):
  i=round(n*v);a,d=ax[i];return points[i]+(a*cos(u*tau)+d*sin(u*tau))*r*(.16+.84*sin(pi*v)**.44 if taper else 1)
 grid(m,3 if r<1.6 else steps,n,pos)
def stud(p,r,m=silver,side=1):
 grid(m,12,4,lambda u,v:np.array(p)+[r*cos(tau*u)*v,r*(1-v**4)*.42*side,r*sin(tau*u)*v])
def smooth(a):a=max(0,min(1,a));return a*a*(3-2*a)
def prof(table,t):
 i=next((i for i in range(len(table)-1) if table[i+1][0]>=t),len(table)-2)
 a,c=table[i:i+2];u=max(0,min(1,(t-a[0])/(c[0]-a[0])))
 return [x+(y-x)*u for x,y in zip(a[1:],c[1:])]
def bust(h,a,pad):
 w,front,back=prof([(990,157,126,-104),(1040,130,114,-58),(1090,104,115,-50),(1130,106,119,-56),(1180,120,128,-79),(1230,132,137,-98),(1270,141,123,-108),(1310,151,98,-118),(1350,172,67,-121),(1380,182,32,-109),(1410,161,10,-97)],h)
 co=cos(a);si=sin(a)
 z=(front+back)*.5+(front-back)*.5*co
 z+=max(0,co)*sin(a*2)**2*13*exp(-((h-1220)/85)**2)
 return np.array([(w+pad)*si,z+pad*co,h])
