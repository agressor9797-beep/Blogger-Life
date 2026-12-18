def material(name,rgb,rough=.45,met=0):
 mat=b.data.materials.new(name);mat.use_nodes=True
 sh=mat.node_tree.nodes['Principled BSDF']
 sh.inputs[0].default_value=(*rgb,1);sh.inputs['Roughness'].default_value=rough;sh.inputs['Metallic'].default_value=met
 return mat
def grid(name,mat,n,k,fn,wrap=False):
 vs=[];fs=[]
 for j in range(k+1):
  for i in range(n+1):
   vs.append(fn(i/n,j/k))
   if i*j:
    a=len(vs)-1
    fs.append((a-n-2,a-n-1,a,a-1))
 data=b.data.meshes.new(name);data.from_pydata(vs,[],fs);data.materials.append(mat);data.update()
 if data.polygons[len(fs)//2].normal.y>0:data.flip_normals()
 for f in data.polygons:f.use_smooth=True
 ob=b.data.objects.new(name,data);s.collection.objects.link(ob)
 return ob
def surface(x,t,h=0):return P(x,t,ray(x,t)+h)
white=material('Porcelain sclera',(.59,.52,.49),.41)
lash=material('Sable',(.013,.005,.006),.53)
lid=material('Rose waterline',(.56,.23,.17))
shadow=material('Lid crease',(.24,.073,.048))
brow=material('Espresso',(.054,.021,.015))
lip=material('Rosewood',(.51,.095,.086),.38)
lower=material('Petal',(.69,.17,.14),.32)
mouth=material('Velvet',(.096,.012,.014))
iris=material('Amber',(.085,.037,.019),.45)
pupil=material('Pupil',(.008,.003,.004),.4)
light=material('Catchlight',(1,.97,.92),.15)
light.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value=(1,1,1,1)
light.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=1.6
for sign in [-1,1]:
 def eye(u):
  a=u*2-1;h=max(0,1-a*a)**.73;mid=99.45-1.22*a
  return sign*(14+7.18*a),mid-2.95*h,mid+2.12*h
 def ball(x,t):
  a=(abs(x)-14)/7.18
  return max(.06,1.31*(1-a*a)-.083*(t-99.45+1.22*a)**2)+.18
 def globe(u,v):
  x,top,bot=eye(u);t=top+(bot-top)*v
  return surface(x,t,ball(x,t))
 grid('Cornea',white,28,10,globe)
 def disk(name,mat,dx,dt,r,h):
  def pt(u,v):
   x=sign*13.48+dx+cos(u*tau)*r*v;t=98.48+dt+sin(u*tau)*r*v
   _,a,z=eye((abs(x)-6.82)/14.36);t=max(a,min(z,t))
   return surface(x,t,ball(x,t)+h)
  grid(name,mat,24 if r>1 else 12,5,pt)
 disk('Limbus',lash,0,0,3.98,.07);disk('Iris',iris,0,0,3.47,.14);disk('Pupil',pupil,0,-.38,2.19,.22)
 disk('Softbox',light,-1.38,-1.03,.49,.34);disk('Glint',light,1.64,1.21,.21,.34)
 def rim(u,v,bottom,delta,width,offset):
  x,a,z=eye(u);w=sin(pi*u)**.5;t=z if bottom else a
  hh=ball(x,t)
  return surface(x,t+(delta+width*v)*w,hh*(1-v*.65)+offset*w)
 grid('Lid',lid,28,4,lambda u,v:rim(u,v,False,-.34,-1.23,.25))
 grid('Tearline',lid,28,3,lambda u,v:rim(u,v,True,-.14,.68,.19))
 grid('Kohl',lash,28,3,lambda u,v:rim(u,v,False,.23,-1.12-.72*u,.52))
 grid('Crease',shadow,24,1,lambda u,v:rim(u,v,False,-2.16,-.31,.04))
 grid('Lower liner',brow,24,1,lambda u,v:rim(u,v,True,.02,.34,.31))
 for j in range(9):
  x,t,_=eye(.55+j*.052)
  def flick(u,v):
   return P(x+sign*(v*(1.26+j*.18)+u*.70*(1-v)),t-v*(2.3-.073*j),ray(x,t)+ball(x,t)+v*1.6+.3)
  grid('Lashes',lash,1,3,flick)
 def arch(u,v):
  x=sign*(6.1+14.4*u);t=90.7-2.85*sin(u*2.7)+(v-.52)*2.24*(1-u**2)**.71*min(1,.48+u*5)
  return surface(x,t,.11+.14*sin(v*pi))
 grid('Brow',brow,24,3,arch)
def lips(u,v,side):
 a=2*u-1;x=a*8.97;w=max(0,1-a*a)**.78
 t=120.05-.76*a*a+.14*cos(a*8)
 if side==0:return surface(x,t+(v-.5)*.81*w,.87*w+.07)
 t+=side*w*(.26+v*(2.68 if side>0 else 1.94+.9*exp(-((abs(a)-.31)/.22)**2)))
 return surface(x,t,w*(.70*(1-v)+.51*sin(pi*v))+.05)
for i,ma in [(-1,lip),(0,mouth),(1,lower)]:grid('Lips',ma,32,5,lambda u,v:lips(u,v,i))
for ma in (white,iris,pupil,lash):
 ma.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value=.16
