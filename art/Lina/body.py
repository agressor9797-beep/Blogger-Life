group('02  •  Figure')
graphite=material('Onyx • satin','231f2d',.38,bump=.19)
seamgray=material('Piping','52434f',.57)
gold=material('Champagne','ebc899',.25,.84)
leather=material('Ink • nappa','251d24',.41,bump=.18)
nail=material('Almond varnish','be6962',.29)
denim=material('Blue • acid wash','92a8bd',.78,paint=True,bump=.48)
thread=material('Chalk stitch','eee1c5',.69)
canvas=material('Ivory canvas','f9f2e9',.65,bump=.32)
rubber=material('Sole','d1c2b9',.69)
# Vertical sections: z, lateral offset, sagittal offset, half-width, depth.
def rings(table,n=48,m=52):
 a,z=np.meshgrid(np.linspace(-pi,pi,n,endpoint=False),np.linspace(table[0][0],table[-1][0],m))
 x,y,w,d=spline(table,z)
 return a,x+w*np.sin(a),y+d*np.cos(a),z
body=[(85,0,-1,12,8),(89,0,-1,15,10.4),(96,0,-1.8,16.3,11.8),(102,0,-1.05,14.2,10.6),(108,0,-.8,11.5,8.67),(113,0,-1,11.3,8.3),(119,0,-1.3,12.65,8.78),(125,0,-1.22,14.1,9.3),(130,0,-1.05,14.78,9.72),(134,0,-1.08,15.7,9.1),(137.8,0,-1.42,18.48,7.77),(139.9,0,-1.62,18.1,6.44),(141,0,-1.66,16,5.96),(142.2,0,-1.74,10.3,5.51),(144,0,-1.66,6.62,5.1),(146,0,-1.19,5.12,4.85),(149,0,-.95,4.28,4.45),(152,0,.15,4.46,4.5),(155.9,0,.4,4.72,5.15)]
def chest(x,y,z,a):
 r=abs(x);front=S(0,.66,np.cos(a))
 y+=front*(4.42*G(r,z,7.1,126.8,6.6,5.6)+.52*G(r,z,0,104,6,5))
 y+=front*(.69*np.exp(-((z-137.34-.18*r-.5*np.sin(r*.37))/.56)**2)*S(1,3,r)*S(15,9,r)-.69*G(r,z,0,137.9,1.34,1))
 y+=front*.31*np.exp(-((r-2.65-.22*(z-140))/.74)**2)*S(139,144,z)*S(153,149,z)
 return y
a,x,y,z=rings(body,96,126);y=chest(x,y,z,a)
pig=mix(base,rgb('c68267'),.28*G(abs(x),z,1,138,4,1.2)+.18*G(abs(x),z,5,147,4,4))
grid('Neck • clavicular ridges • torso',xyz(x,y,z),tints,True,1,pig)
arm=[(84,26.35,1.53,2.45,1.92),(86.2,26.03,1.1,2.29,1.91),(88.1,25.9,.53,2.6,2.22),(95,25.2,-1.42,3.14,2.8),(101,24.38,-2.61,3.97,3.72),(105.4,23.61,-3,4.03,3.81),(109.1,22.94,-3.36,3.65,3.56),(111.9,22.12,-3.47,3.95,3.76),(119,20.87,-2.36,4.23,4.38),(126.5,19.29,-1.47,4.88,4.83),(131,18.2,-1.25,5.19,5.38),(135.5,16.8,-1.37,5.41,5.7),(138.65,15.66,-1.51,4.58,4.84),(140.38,14.39,-1.63,2.4,3.54),(140.98,13.04,-1.6,.02,.03)]
leg=[(3,10.7,-1,3.7,4.1),(6.6,10.6,-1.4,3.39,3.94),(9,10.5,-1.7,3.07,3.37),(12.3,10.32,-1.96,2.87,3.3),(16,10.09,-2.2,3.34,4.05),(24,9.79,-2.61,4.99,5.67),(32.4,9.11,-2.01,6.01,6.43),(36,8.78,-1.33,5.83,6.22),(42.5,8.49,.05,4.96,5.2),(46.5,8.36,.98,5.09,5.67),(49,8.36,1.27,5.02,5.76),(54,8.56,.95,6.14,6.53),(62,9.49,.5,7.26,8.43),(70,9.72,-.39,8.72,10.61),(78,9.37,-1.19,9.51,11.5),(85,8.55,-1.69,9.77,12.77),(91,7.9,-1.53,8.48,12.11),(95,7.12,-1.21,6.58,9)]
def shift(z):return 2.45*S(81,6,z)
for s in [-1,1]:
 a,x,y,z=rings(leg)
 x-=.59*G(x,z,3.3,52.4,3.3,4.5)
 y+=S(0,.83,np.cos(a))*(.89*G(x,z,8.42,47.79,3.07,2.73)+.46*G(x,z,8.55,34,1.88,10))
 y-=.56*G(x,z,11,32,3.2,6)*S(.05,-.7,np.cos(a))
 x+=.66*G(x,z,13.95,8.9,2,1.76)
 y-=S(82,90,z)*(y+1.5)*.34
 x*=1-.14*S(82,91,z)
 x=10.4+(x-10.4)*(1-.2*S(18,16.9,z))
 y=-1.98+(y+1.98)*(1-.2*S(18,16.9,z))
 if s<0:x+=shift(z)
 pig=mix(base,rgb('c37c68'),.46*G(x,z,8.55,47.8,8,4.8)+.22*G(x,z,11,10,5,3))
 grid('Leg • patella and tibial crest',xyz(s*x,y,z),tints,True,1,pig,s<0)
 a,x,y,z=rings(arm);y-=.53*G(x,z,23,109.7,2.8,2.1)*S(0,-.74,np.cos(a))
 pig=mix(base,rgb('c77a68'),.42*G(x,z,23,109,6,3)+.19*G(x,z,17,136,6,4))
 forearm=xyz(s*x,y,z)
 # An oblique palm frame, local u points towards the thumb.
 def hand(u,d,h):
  return xyz(s*(26.1+.858*u+.514*d),1.26+.514*u-.858*d,h)
 # The palm connects to the forearm with the same 48-vertex ring.
 a,h=np.meshgrid(np.linspace(-pi,pi,48,endpoint=False),np.linspace(76.03,83.5,16))
 u,d,rw,rd=spline([(76.03,0,0,1.42,.4),(76.7,.3,.04,3.16,1.19),(78.5,.23,.15,3.56,1.49),(81.5,.12,.19,3.31,1.66),(84.6,.04,.05,2.4,1.89)],h)
 theta=pi-.54-a
 palm=hand(u+rw*np.sin(theta),d+rd*np.cos(theta),h)
 transition=xyz(s*(26.35+2.45*np.sin(a)),1.53+1.92*np.cos(a),h)
 palm=mix(palm,transition,S(81.2,84,h))
 tint=mix(base,rgb('db8773'),.25*G(u,h,0,77.5,5,1.12))
 grid('Arm • deltoid to metacarpals',np.vstack((palm,forearm)),tints,True,1,np.vstack((tint,pig)),s<0)
 for j,(u0,L,w) in enumerate([(2.63,7.15,.85),(.91,7.86,.89),(-.86,7.36,.81),(-2.51,5.91,.714),(2.6,5.66,1.04)]):
  def finger(t):
   if j==4:return 2.62+2.66*t, -.12-1.11*t,82.36-L*t
   return u0*(1+.235*t),.36-.18*t-1.56*t*t+.115*j,77.96-L*t-.22*abs(j-1)
  t,a=np.meshgrid(np.linspace(0,1,19),np.linspace(0,2*pi,14,endpoint=False),indexing='ij')
  u,d,h=finger(t);rad=w*(1-.31*t+.094*np.exp(-((t-.52)/.092)**2))*np.sqrt(np.clip(1-((np.maximum(t-.87,0))/.1301)**2,0,1))
  grid('Digit %d'%j,hand(u+rad*np.sin(a),d+rad*np.cos(a),h),skin,True,1,flip=s<0)
  t,b=np.meshgrid(np.linspace(.775,.976,10),np.linspace(-1,1,9),indexing='ij')
  u,d,h=finger(t);q=b*np.sqrt(1-((t-.877)/.108)**2)
  grid('Nail',hand(u+.44*w*q,d+w*(.787-.14*q*q-.17*S(.916,.978,t)),h),nail,False,1,flip=s<0)
group('03  •  Pattern cutting')
# Straps and plunge on front, high back. Offset garment from underlying anatomy.
a,t=np.meshgrid(np.linspace(-pi,pi,144,endpoint=False),np.linspace(0,1,65))
A=abs(a);front=S(0,.25,np.cos(a))
neck=np.interp(A,[0,.36,.52,.67,.78,1.06,1.51,2.02,2.33,2.54,2.76,3.15],[119,133,138,141,140.7,133,128,134,140.9,141,137,133])
z=95+(neck-95)*t
_,yc,w,d=spline(body,z);x=(w+.31)*np.sin(a)
y=chest(x,yc+d*np.cos(a),z,a)+.71*np.cos(a)
fold=np.sin(1.23*z+6*a+np.sin(2*a))*.15*G(abs(x),z,10,106,5,6)
y+=fold+.44*front*G(abs(x),z,1.4,126,6,5)
top=grid('Bias-cut bodysuit',xyz(x,y,z),graphite,True,1)
top.modifiers.new('Facing','SOLIDIFY').thickness=.11
line('Bound edge',xyz(x,y,z)[-1],.113,leather)
for s in [-1,1]:
 p=path([[s*10.47,5.96,136.83],[s*10.56,4.18,140.15],[s*10.51,-1,142.42],[s*10.35,-5.69,141.33],[s*8.94,-7.2,137]])
 v=np.linspace(-1,1,11)[None,:]
 grid('Satin strap',xyz(s*(abs(p[:,0:1])+1.33*v),p[:,1:2],p[:,2:]+.25*(1-v*v)),graphite,False,1)
# Shaped shorts, separate inseams, belt loops and twin stitching.
def wash(x,y,z):
 weave=.5+.24*np.sin(9*x+14*z)*np.cos(8*y-11*z)+.08*np.sin(3*x+z)
 return mix(rgb('476383'),rgb('c2d7e8'),weave)
for s in [-1,1]:
 a,x,y,z=rings([(74.8,9.61,-.79,10.14,12.05),(78,9.58,-1.03,10.32,12.58),(84.3,9,-1.57,10.36,13.63),(89.1,8.66,-1.56,9.76,13.23)],80,42)
 y+=.35*np.sin(1.47*z+.58*x)*S(4,11,abs(y))*S(87,78,z)
 z-=1.69*np.cos(a)+.11*np.sin(a*14)
 x=np.maximum(.035,x);y-=.078*(s+1)
 grid('Denim • leg',xyz(s*x,y,z),denim,True,1,wash(x,y,z),s<0)
 P=xyz(s*x,y,z)
 for k in [0,2]:
  line('Selvedge',P[k],.105 if not k else .046,thread)
 for i in range(23):
  p=P[0,rng.integers(16,65)]
  line('Fray',[p,p+[.06,.04,-rng.uniform(.43,1.49)]],.023,thread)
a,x,y,z=rings([(81.4,0,-1.4,18.38,13.8),(86.5,0,-1.38,19.11,14.28),(90,0,-1.49,18.41,13.82),(95,0,-1.51,16.83,12.48),(99,0,-1.39,15.65,11.94)],128,55)
z-=2.22*np.cos(a)
y-=1.75*S(87,81,z)*S(7,11,y)
grid('Denim • yoke',xyz(x,y,z),denim,True,1,wash(x,y,z))
for i in [47,53]:line('Topstitch',xyz(x,y,z)[i],.048,thread)
for s in [-1,1]:
 p=path([[s*5,10.84,94],[s*8,10.1,90],[s*13,8.64,87],[s*17,4.8,87]])
 line('Pocket facing',p,.17,thread)
a,x,y,z=rings([(94,0,-1.44,17.63,13.67),(94.4,0,-1.44,17.66,13.7),(97.25,0,-1.44,16.94,12.98),(97.7,0,-1.44,16.91,12.88)],96,10)
z-=2.2*np.cos(a)
grid('Belt',xyz(x,y,z),leather,True,1)
for i in [1,8]:line('Belt welt',xyz(x,y,z)[i],.066,seamgray)
a=np.linspace(-pi,pi,80);x=3.12*np.sign(np.cos(a))*abs(np.cos(a))**.45;z=93.61+1.79*np.sign(np.sin(a))*abs(np.sin(a))**.45
line('Buckle',xyz(x,12.12-.135*(z-94),z),.208,gold)
line('Pin',[(-3,12.39,93.58),(.56,12.4,93.6)],.164,gold)
for s in [-1,1]:
 # Footwear sections run from heel to toe.
 def shoe(x,y,z):return xyz(s*(10.65+(2.45 if s<0 else 0)+x+.092*y),y,z)
 a,x,z,y=rings([(-7.3,0,5,.1,.1),(-6.34,0,5.3,3.07,4.46),(-3,0,5.56,4.07,4.91),(2,0,5.56,4.23,4.69),(6.4,0,4.83,4.55,3.6),(11,0,3.92,4.8,2.71),(15.5,-.3,3.65,4.1,2.14),(18,-.43,3.09,1.73,1.49),(18.31,-.5,3.18,.05,.05)],48,48)
 z=np.maximum(z,1.05)
 grid('Court trainer',shoe(x,y,z),canvas,True,1,flip=s>0)
 a,x,y,z=rings([(.12,0,5.16,4.36,12.36),(.34,0,5.23,4.91,12.94),(.88,0,5.23,4.94,13.),(1.84,0,5.23,4.97,13.),(2.33,0,5.23,5,13),(2.84,0,5.23,4.91,12.87),(3.14,0,5.23,3.94,11.43)],64,28)
 x=np.sign(x)*abs(x/5)**.63*5.16
 y=5.23+np.sign(y-5.23)*abs((y-5.23)/13.)**.69*13.32
 sole=shoe(x,y,z)
 sole=np.concatenate([sole[:1].mean(axis=1,keepdims=True)+.001*(sole[:1]-sole[:1].mean(axis=1,keepdims=True)),sole])
 grid('Outsole',sole,rubber,True,1,flip=s<0)
 for i in [3,23]:line('Foxing',shoe(x,y,z)[i],.128,canvas)
 for i in range(6):
  y0=3.5+i*1.54;z0=10.14-i*.624
  for side in [1,-1]:
   p=path([[side*2.39,y0,z0-.75],[0,y0+.73,z0+.14],[-side*2.39,y0+1.48,z0-1.12]])
   line('Laces',shoe(*p.T),.155,thread)
 a,x,y,z=rings([(6,0,-1.54,4.1,4.6),(11,0,-1.92,3.88,4.12),(16,0,-2.2,3.78,4.51),(17,0,-2.31,4,4.69)],60,25)
 for i in [21,23,24]:
  line('Cuff ribbing',shoe(x,y,z)[i],.117,canvas)
 grid('Rib sock',shoe(x,y,z),canvas,True,1,flip=s<0)
group('04  •  Jewellery')
a,x,y,z=rings([(144.2,0,-1.6,6.54,5.39),(145.6,0,-1.21,5.79,5.23)],64,8)
grid('Choker',xyz(x,y,z),leather,True,1)
for i in range(2):
 p=path([[-6,-1,144],[-6,4.6,140],[-4,9.33,135+i],[0,12.6-i*1.77,128+i*5],[4,9.33,135+i],[6,4.6,140],[6,-1,144]],90)
 line('Chain',p,.111,gold)
line('Pendant',[(0,12.6,128),(0,13.07,124.4)],.22,gold)
line('Pendant crossbar',[(-1.22,12.79,126.77),(1.22,12.79,126.77)],.17,gold)
# Chain fittings, bracelet stacks, fly, contrast denim stitching.
spot('Clasp',[0,4.068,144.95],[.56,.19,.61],gold)
spot('Garnet',[0,4.23,144.95],[.36,.1,.414],inside)
for i in range(3):
 t=np.linspace(0,2*pi,70)
 line('Cuff',xyz(-25.91+2.75*np.cos(t),.71+2.38*np.sin(t),86.26+.71*i+.16*np.sin(t)),.342,gold if i==1 else leather)
for s in [-1,1]:
 p=path([[s*6,11.23,96.2],[s*6.43,11.49,94],[s*6.77,12.02,91.42]])
 a=np.linspace(-.57,.57,8)[None,:]
 grid('Denim tab',xyz(p[:,0:1]+a,p[:,1:2]-.32*s*a,p[:,2:]),rubber,False,1)
 for i in [0,1,2]:spot('Rivet',[s*(7.9+1.45*i),10.4-.414*i,90.88-1.6*i],[.19,.18,.19],gold)
line('Fly welt',path([[1.68,12.59,91.6],[1.73,12.86,87],[1.4,12.98,83.8],[.13,13.03,82.51]]),.068,thread)
