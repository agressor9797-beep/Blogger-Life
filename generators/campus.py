ash=mat('Melange',(.245,.251,.26),.74)
elastic=mat('Welts',(.163,.171,.188),.8)
coal=mat('Twill',(.021,.022,.035),.65)
shadow=mat('Facing',(.008,.009,.017),.78)
cord=mat('Ecru',(.73,.7,.62),.8)
use('Muse')
def skirt(u,v,pad=0):
 a=tau*u
 t=(u*24)%1
 pleat=prof([(0,2),(.125,3),(.50,6),(.625,6),(.75,-8),(.875,-7),(1,2)],t)[0]
 depth=smooth((v-.09)/.34)
 w,f,r=prof([(0,133,132,-76),(.14,154,139,-96),(.36,198,151,-154),(.55,216,157,-178),(.79,229,158,-179),(1,244,154,-172)],v)
 offset=pad+depth*pleat
 return np.array([(w+offset)*sin(a),(f+r)*.5+((f-r)*.5+offset)*cos(a),1058-343*v+v*(5*cos(3*a)-6*cos(2*a)+2*sin(7*a))])
grid(coal,192,21,skirt)
grid(shadow,192,2,lambda u,v:skirt(u,1-v*.044,-2))
for v in [0,.117,1]:grid(coal,192 if v==1 else 64,1,lambda u,t:skirt(u,v,1-t*3))
for v in [.01,.111,.98]:tube(trim,1.1,192 if v>.2 else 64,lambda u:skirt(u,v,1))
for side in [-1,1]:
 for j in range(2):stud(skirt((side*(.141+.031*j))%1,.066,2),5,silver)
use('Haze')
def sweat(u,v,pad=0):
 a=tau*u
 w,f,r=prof([(0,172,154,-126),(.095,168,152,-119),(.135,178,164,-126),(.195,177,168,-127),(.42,166,162,-112),(.66,171,162,-131),(.82,184,127,-145),(.94,188,93,-141),(1,174,66,-125)],v)
 fold=(4*sin(10*a+4*v)+2.4*sin(17*a-5*v)+3.5*sin(37*v+5*sin(3*a))*exp(-((v-.22)/.17)**2))*smooth((v-.09)/.09)
 z=1009+v*378+6*sin(3*a+.62)*sin(pi*v)+4*sin(5*a)*(1-v)
 return np.array([(w+fold+pad)*sin(a),.5*(f+r)+(.5*(f-r)+fold+pad)*cos(a),z])
grid(ash,72,37,sweat)
grid(elastic,72,4,lambda u,v:sweat(u,v*.102,2))
for v in [.002,.095,.105]:tube(elastic,1.65,78,lambda u:sweat(u,v,2.4))
grid(ash,72,1,lambda u,v:sweat(u,0,2-v*6))
def neck(u,v):
 a=tau*u
 return sweat(u,1)*(1-v)+v*np.array([73*sin(a),-20+81*cos(a),1405-30*cos(a)])+[0,0,10*sin(v*pi)]
grid(ash,72,9,neck)
def hood(u,v):
 a=tau*u
 p=neck(u,1)
 side=(1-cos(a))*.5
 bulge=sin(pi*v)
 return p+[sin(a)*(48*v+29*bulge),cos(a)*(35*v+18*bulge)-side*9*bulge,26*bulge+v*(-19-84*side)-25*side+11*sin(3*a)*v]
grid(ash,64,16,hood)
for v in [.43,.51,.98]:tube(elastic,2.3,70,lambda u:hood(u,v))
def pouch(u,v):
 radius=prof([(0,.118),(.29,.118),(.45,.095),(.8,.067),(1,.064)],v)[0]
 return sweat((u*2-1)*radius,.153+.273*v,5+5*sin(pi*v)*sin(pi*u))
grid(ash,24,12,pouch)
for j in [0,1]:
 tube(elastic,1.1,24,lambda u:pouch(u,j))
 tube(elastic,2.4,16,lambda v:pouch(j,v))
 for i in range(10):tube(cord,.55,1,lambda t:pouch(.02+.96*j,(i+.62*t)/10)+[0,1,0],3)
for sg in [-1,1]:
 def string(t):
  return np.array([sg*(41-10*sin(pi*t)+5*sin(t*7)),prof([(0,87),(.13,108),(.42,139),(.69,160),(1,172)],t)[0],1375-(172+sg*14)*t])
 tube(cord,3.3,16,string,6)
 tube(silver,3.8,2,lambda u:string(.93+.07*u),7)
 stud(string(0),7,silver)
 tube(cord,3.2,5,lambda t:(1-t)*neck((sg*.084)%1,1)+t*string(0)+[0,0,4*sin(pi*t)],6)
 for j in range(3):tube(mint,1.6,6,lambda t:sweat(.073+.008*j+.015*t,.63+.033*t,3))
body_end=len(D[group][0])
for sg in [-1,1]:
 def sleeve(u,v,pad=0):
  a=tau*u
  z=1327+7*sin(pi*v)
  r=prof([(0,73),(.088,91),(.23,85),(.53,70),(.72,72),(.855,69),(.89,62),(.904,44),(1,41)],v)[0]
  r+=pad+(3.8*sin(41*v+4*cos(a)+2*sin(12*v))+2.7*sin(71*v+3*sin(a*2))+2*cos(8*a))*smooth(v*6)*smooth((.915-v)*14)
  return [sg*(126+442*v),-55+r*cos(a),z+r*sin(a)]
 grid(ash,28,58,sleeve)
 grid(elastic,28,5,lambda u,v:sleeve(u,.91+.09*v,2))
 grid(elastic,28,1,lambda u,v:sleeve(u,1,2-6*v))
 for v in [.185,.913,.991]:tube(elastic,1.6,30,lambda u:sleeve(u,v,2))
 tube(elastic,1,50,lambda t:sleeve(.72,t*.91,1))
use('Stride')
foam=mat('Foam',(.39,.39,.383),.71)
suede=mat('Suede',(.25,.24,.22),.82)
mesh=mat('Mesh knit',(.415,.43,.455),.79)
def sp(x,p):return copysign(abs(x)**p,x)
for sg in [-1,1]:
 def last(u,v,pad=0):
  a=tau*u
  w,front,back,z=prof([(0,58,162,-122,1),(.12,62,167,-126,11),(.22,61,163,-124,30),(.29,56,158,-121,39),(.41,54,151,-117,51),(.53,50,132,-111,64),(.68,47,83,-106,82),(.84,45,38,-103,102),(1,37,5,-95,127)],v)
  x=sp(sin(a),.78)
  t=sp(cos(a),.79)
  z+=(6+6*cos(a))*smooth((.92-t)/1.9)*v+max(0,t)**6*9*(1-v)+4*cos(3*a)*sin(pi*v)
  return np.array([sg*(65+(w+pad)*x*(1+.046*t)),(front+back)*.5+((front-back)*.5+pad)*t,z])
 grid(mesh,44,21,last)
 grid(foam,44,8,lambda u,v:last(u,.294*v,2.5+sin(v*pi)))
 grid(suede,44,2,lambda u,v:last(u,0,2.5)*(1-v)+np.array([sg*65,14,1])*v)
 grid(milk,44,4,lambda u,v:last(u,.89+.11*v,2))
 grid(foam,44,3,lambda u,v:last(u,1,2-9*v)+[0,0,4*sin(v*pi)])
 for v in [.04,.21,.286,.97]:tube(milk,2,48,lambda u:last(u,v,3))
 for j in range(11):
  tube(suede,2.3,3,lambda t:last((j+.6*t)/11,.094+.06*sin(pi*t),4))
 for side in [-1,1]:
  def overlay(u,v):
   a=.092+.38*u
   y=.31+.23*u+.095*sin(3*pi*u)
   return last(side*a,y+.124*v,3)
  grid(milk,21,4,overlay)
  for v in [.08,.95]:tube(suede,.97,23,lambda t:overlay(t,v)+[sg*side,0,0])
  for i in range(5):
   v=.55+i*.068
   stud(last(.094*side,v,4),4.3,silver)
   tube(milk,2.9,10,lambda t:last(.094*side*(1-2*t),v+.06*t,6)+[0,0,2*sin(pi*t)])
 for edge in [-1,1]:
  grid(suede,5,13,lambda u,v:last(edge*(.07+.047*u),.505+.38*v,2.1))
  tube(foam,.95,13,lambda v:last(edge*.125,.53+.34*v,2.8))
 grid(suede,16,4,lambda u,v:last(.32*(u-.5),.29+.126*v,2))
 tube(mint,2.5,12,lambda t:last(.411+.178*t,.77,2))
