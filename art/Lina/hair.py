group('05  •  Ink waves')
hair=material('Mulberry • ribbon','271d29',.485,paint=True)
hair.node_tree.nodes.get('Principled BSDF').inputs['Specular IOR Level'].default_value=.125
glints=[material('Silk fiber',h,.49) for h in ('53414a','281b28','352633','684844','1a1622')]
def lock(name,pts,wide,deep,axis,variation=1.,fly=4):
 p=path(pts,56);t=np.linspace(0,1,len(p))
 tangent=np.gradient(p,axis=0);tangent/=np.linalg.norm(tangent,axis=1)[:,None]
 normal=np.cross(tangent,axis);normal/=np.linalg.norm(normal,axis=1)[:,None];side=np.cross(normal,tangent)
 q=1-.993*S(.66,1,t)**1.62
 w=wide*q*(.72+.28*np.sin(t*pi))
 d=deep*q*(.62+.38*np.sin(t*pi))
 def sweep(a):
  ripple=1+.037*np.sin(7*a+t[:,None]*3)+.014*np.cos(16*a+t[:,None]*3)
  return p[:,None,:]+ripple[:,:,None]*((np.cos(a)*w[:,None])[:,:,None]*side[:,None,:]+(np.sin(a)*d[:,None])[:,:,None]*normal[:,None,:])
 a=np.linspace(0,2*pi,32,endpoint=False)[None,:]
 pts=sweep(a)
 shine=(.42+.2*np.sin(7*a+3*t[:,None])+.12*np.cos(13*a-2*t[:,None])+.13*np.sin(9*t[:,None]+a))*variation
 paint=mix(rgb('130f1b'),rgb('31222b'),shine)
 grid(name,pts,hair,True,1,paint,True)
 for j in range(fly):
  u=rng.uniform(0,2*pi)
  ang=u+.082*np.sin(t[:,None]*5+u)
  verts=sweep(ang)[:,0]
  verts=p+(verts-p)*(1.017+rng.uniform(.012,.065)*np.sin(pi*t[:,None]*2))
  line('Filament',verts,rng.uniform(.009,.021),glints[rng.integers(5)],np.sin(t*pi)**.57)
# Continuous cranial foundation under the individually shaped locks
a,t=np.meshgrid(np.linspace(-pi,pi,98,endpoint=False),np.linspace(0,1,41))
z0=np.interp(abs(a),[0,.34,.68,1.04,1.4,1.6,2.,pi],[166.18,166.85,165.41,160.4,156,152,150,149])
z=z0+(172.86-z0)*t
r,f,b=spline(head,np.maximum(155,z-.76))
x=(r+.46)*np.sin(a);y=.5*(f+b)+((f-b)*.5+.51)*np.cos(a)
grid('Scalp • parting',xyz(x,y,z),glints[1],True,1)
for s in [-1,1]:
 # Large sheets over the nape, then finer locks.
 for j in range(10):
  u=j/9
  end=101+12*u+4*sin(11*u+2*s)
  pts=[[s*.12,-9+12*u,162+9*u],[s*(1+4*u),-10.4+7*u,161+10*u],[s*(1+7*u),-10.75+5*u,153+6*u],[s*(1+9*u),-10.6+3*u,144],[s*(1.9+10*u),-12.5+3*u,133],[s*(2.5+11*u),-13+2*u,122],[s*(2+10*u),-12.9+2*u,end+4],[s*(.6+10*u),-12.7+u,end]]
  lock('Nape',pts,2.1,1.39,[1,0,0],.85+.22*sin(j),6)
 for j in range(12):
  u=j/11
  # Scalp ribbons run from crown to temples and behind the shoulders.
  phi=1.0+u*2.045
  X=sin(phi);Y=cos(phi)
  ztip=110+12*sin(2.4*j+s)
  pts=[[.12*s,-1.3+6*Y,172.4-1.42*Y*Y],[s*4.55*X,6.4*Y-.93,171.91-1.42*Y*Y],[s*7.74*X,9.42*Y-1,167.27],[s*9.1*X,10.48*Y-1,161],[s*9.39*X,10.9*Y-1,154],[s*10.4*X,8.5*Y-3.74,146],[s*11.87*X,4*Y-8.98,138],[s*12.23*X,2*Y-11.56,126],[s*11.8*X,-13+1.5*Y,ztip+2],[s*(11.24*X-.78),-13.84,ztip-2]]
  lock('Mantle',pts,1.91,1.23,[cos(phi),-s*sin(phi),0],.97,7)
 for j in range(7):
  u=j/6;free=s>0
  ztip=115+4*sin(j*1.8)+10*u
  pts=[[-.28+s*.09,7.82-6.15*u,166.6+5.24*u],[s*1.92,7.86-5.6*u,168.23+4.12*u],[s*4.68,7.76-5.1*u,167.39+3*u],[s*(6.43+u),6.35-4.1*u,164.14+2*u],[s*(7.28+u),5.63-2.89*u,158.84],[s*(8.1+1.28*u),5.16-3*u,153.3]]
  if (free and j<4) or (s<0 and j<2):
   pts.extend([[s*(9.65+2*u),5.91,146],[s*(10.3+1.4*u),8.56,139],[s*(10.37+u),12.97,133],[s*(9.54+u),12.3,126],[s*(8.4+2*u),10.18,ztip+3],[s*(7.55+2*u),11.75,ztip]])
  else:
   pts.extend([[s*(10.42+u),.74-3*u,147],[s*(12.11+u),-4.8-3*u,142],[s*(13.9+1.84*u),-9.78,136],[s*(13+2.01*u),-10.98,124],[s*(12.25+u),-11.99,ztip-5]])
  lock('Curtain',pts,1.68 if j else 1.28,1.08,[.41,1,.05],1.27,11)
 for j in range(4):
  u=j*.22
  pts=[[-.21,8.06,166.35],[s*2.7,8.45,167.25],[s*5.03,8.39,165.08],[s*(6.08+u),7.04,161.62],[s*(7.04+u),6.42,157.41],[s*(7.91+u),6.4,153.36],[s*(7.3+u),6.81,148.39],[s*(6.14+2*u),7.64,145.6-4*j]]
  lock('Temple wisp',pts,.38 if j==0 else .094,.27 if j==0 else .074,[1,0,0],1.21,2)
for s in [-1,1]:
 for j in range(5):
  u=j*.25
  lock('Crown sweep',[[-.11*s,3.4-u*6,172.29],[s*2.8,3-u*7,172.21],[s*5.71,2.52-u*7,170.56],[s*8.13,2.2-u*6,166.61],[s*8.89,1.88-u*6,161.14],[s*9.36,1-u*5,154.6],[s*10.25,-2.14-u*4,146.44]],1.54,.99,[0,1,0],.95,6)
for s in [-1,1]:
 for j in range(13):
  u=rng.uniform(-.45,.6)
  ztip=rng.uniform(126,149)
  p=path([[.15*s,7.84,166.4],[2.65*s,8.38+u*.36,167.52],[s*(5.17+u),8.06,164.46],[s*(6.61+u),6.82,159.54],[s*(7.88+u),6.59,154],[s*(7.35+u*1.35),7.21,148],[s*(7.5+u*3),8.06,ztip]])
  line('Loose silk',p,.016,glints[j%4],np.sin(np.linspace(0,pi,len(p)))**.6)
