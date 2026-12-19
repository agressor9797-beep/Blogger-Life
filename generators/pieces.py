use('Noir')
def top(u,v,edge=0):
 a=tau*u;d=min(a,tau-a)
 h=1033+v*(prof([(0,1175),(.11,1198),(.45,1288),(.68,1312),(.93,1263),(1.6,1245),(pi,1285)],d)[0]-1033)
 fold=2.3*sin(h*.16+4*sin(3*a))*exp(-((h-1093)/49)**2)
 return bust(h,a,edge+2+fold)
grid(jersey,64,20,top,True)
for v in [1,.971]:tube(trim,1.38,112,lambda u:top(u,v,1))
for sg in (-1,1):
 def strap(u,v):
  x,d,h=prof([(0,74,112,1260),(.21,88,81,1321),(.38,91,39,1372),(.5,96,-22,1401),(.65,95,-83,1386),(.81,88,-112,1322),(1,81,-97,1252)],v)
  return [sg*(x+30*(u-.5)),d-(u-.5)*17*cos(v*pi),h+sin(u*pi)*2]
 grid(jersey,6,24,strap,sg<0)
 for i in [.06,.94]:tube(trim,1,24,lambda v:strap(i,v))
 tube(trim,1.05,22,lambda v:top((sg*(.088+.013*v))%1,v,1))
use('Riviera')
def panel(u,v,sg,r=0):
 a=pi*u;h=smooth((v-.68)/.32)
 end=810+42*sin(a)**2-14*u+1.6*sin(49*a+sg)
 y=(1063+10*sin(a))*(1-v)+v*end
 w,f,b=prof([(790,201,125,-137),(860,203,123,-151),(914,193,126,-148),(970,173,136,-126),(1010,155,134,-94),(1075,122,127,-65)],y)
 x=w*sin(a);z=(f+b)/2+(f-b)/2*cos(a)
 q=-1.24+(pi+2.48)*u
 x+=h*(99+100*sin(q)-x);z+=h*(-12+136*cos(q)-z)
 fold=(2.7*sin(46*v+3*cos(4*a))+1.2*sin(79*v+2*cos(5*a)))*exp(-((v-.73)/.21)**2)
 k=a+(q-a)*h
 return np.array([sg*(x+(fold+r)*sin(k)),z+(fold+r)*cos(k),y])
for sg in [-1,1]:
 grid(jean,52,24,lambda u,v:panel(u,v,sg),sg<0)
 for u in [.488,.508]:tube(seam,1.35,25,lambda v:panel(u,v,sg,1))
 for d in [0,.013]:
  tube(seam if not d else thread,1.6 if not d else .87,28,lambda q:panel(.17+.252*q,.19+.185*sqrt(q)+d,sg,1.7))
 stud(panel(.181,.231,sg,2),4,gold)
 for u in [.06,.14,.24,.34]:
  tube(ice,.77,15,lambda t:panel(u+t*.061,1,sg,1)-[0,0,random.uniform(9,11)*sin(pi*t)])
 for j in range(108):
  u=random.uniform(.02,.99);l=random.uniform(4,17)
  tube(ice,.88,2,lambda t:panel(u,1,sg,1)+[t*2,0,-t*l],3)
 for d in [1,.973]:tube(ice if d==1 else thread,2.4 if d==1 else 1,70,lambda u:panel(u,d,sg,1.4))
 for v in [.149,.166]:tube(thread,1,39,lambda u:panel(u,v,sg,1.5))
 def pocket(u,v):return panel(.63+u*.247,.253+v*(.367+.103*(1-abs(u*2-1)))+.051*u,sg,3.8)
 grid(jean,14,9,pocket,sg<0)
 for j in [0,1]:
  tube(thread,1,14,lambda u:pocket(u,j))
  tube(thread,1,11,lambda v:pocket(j,v))
 tube(thread,.95,20,lambda u:pocket(u,.28+.16*sin(pi*u)))
 for line in range(2):
  tube(seam,.85,19,lambda u:pocket(u,.03+.035*line))
 for x in [.03,.97]:stud(pocket(x,.04)+[0,-1,0],3.4,gold,-1)
 for line in range(2 if sg<0 else 1):
  for j in range(4):
   u=(.155 if sg<0 else .19)+line*.038+j*.006
   v=(.72 if sg<0 else .59)+.048*line+.008*sin(j*.64)
   tube(ice,.97,7,lambda t:panel(u+(.064-.005*j)*t,v+.004*sin(t*pi)+.006*j,sg,2),3,True)
 for j in range(18):
  tube(thread,.86,1,lambda t:panel(.17+.252*(j+t*.62)/18,.214+.185*sqrt((j+t*.62)/18),sg,2),3)
for j in [0,1]:
 def gus(u,v):
  x,z,y=panel(j,v,1);return [(2*u-1)*x,z,y]
 grid(jean,5,24,gus)
tube(seam,1.45,22,lambda t:panel(.024*(1-t**4),.15+.47*t,1,2))
stud(panel(0,.081,1,2),7,gold)
use('Jade')
hide=hide.copy();hide.name='04 | Onyx'
def belt(u,v,r=0):
 a=tau*u;return panel(2*min(u,1-u),.018+.13*v,1 if u<=.5 else -1,6+r)
grid(hide,84,5,belt,True)
for v in [.09,.91]:tube(thread,.66,96,lambda u:belt(u,v,1))
for i in [.075,.22,.38,.485,.515,.62,.78,.925]:
 grid(jean,5,9,lambda u,v:belt(i+.02*(u-.5),1.25*v-.1,2.4+sin(v*pi)*2))
def gem(u,v):
 a=tau*u;r=(22+4*cos(4*a))*v;return [r*sin(a),149+3*(1-v*v),1043+r*.91*cos(a)]
grid(green,40,4,gem)
tube(gold,2.8,48,lambda t:gem(t,1))
for i in range(4):
 a=i*pi/2
 tube(gold,1.55,16,lambda t:[8*cos(a)+6*cos(t*tau),153,1043+8*sin(a)+6*sin(t*tau)])
def tail(u,v):
 x,d,h=prof([(0,15,143,1045),(.24,23,150,970),(.64,18,137,846),(1,40,141,738)],v)
 return [x+29*(u-.5),d+2*sin(u*pi),h+5*u*v]
grid(hide,5,23,tail)
for v in [.948,.99]:tube(gold,1.9,8,lambda u:tail(u,v))
