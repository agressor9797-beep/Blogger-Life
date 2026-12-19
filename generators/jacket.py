hide=b.data.materials["03 | Nappa"]
use('Rider')
for sg in [-1,1]:
 def coat(u,v,r=0):
  h=1094+v*(297-13*cos(u*pi*2))+4*cos(6*u)
  a=.48-.19*v+.036*sin(4*pi*v)
  p=bust(h,a+(pi-a)*u,23+5*cos(v*5)+r+3*sin(33*v+sin(u*19)*2)*exp(-((v-.23)/.17)**2))
  p[0]*=sg;return p
 grid(hide,38,28,coat,sg>0)
 for v in [0,.064,.94,1]:tube(trim,2,44,lambda u:coat(u,v,1))
 for u in [.0,.22,.71]:tube(trim,2,36,lambda v:coat(u,v,2))
 tube(silver,1.7,33,lambda v:coat(0,v,4))
 for i in range(64):tube(silver,1.25,1,lambda t:coat(t*.013,i/64,4),4)
 def lap(u,v):
  a=prof([(0,0),(.56,.193),(.62,.115),(.71,.21),(1,.042)],v)[0]
  return coat(a*u,.383+.617*v,6+6*u)
 grid(trim,12,25,lap)
 tube(hide,1.7,32,lambda v:lap(1,v))
 for v in [.54,.72]:stud(lap(.78,v),5)
 def zipline(t):return coat(.10+.139*t,.117+.23*t,4)
 tube(trim,6,14,zipline);tube(silver,1.6,14,lambda t:zipline(t)+[0,6,0])
 tube(silver,2.4,2,lambda t:zipline(.94)+[0,8,-20*t])
 def yoke(u,v):
  p=coat(u,1,0)
  t=u*pi
  inner=np.array([sg*(61+14*sin(t))*cos(t*.5),-28+77*cos(t),1396+14*sin(t)])
  return (1-v)*p+v*inner+[0,0,9*sin(v*pi)]
 grid(hide,38,7,yoke)
 def collar(u,v):
  p=yoke(u,1)
  return p+[sg*14*cos(u*pi*.5)*v,12*cos(u*pi)*v,v*(8+26*sin(pi*u*.64))]
 grid(hide,24,5,collar)
 tube(trim,1.8,28,lambda t:collar(t,1))
 tube(trim,1.1,28,lambda t:yoke(t,.16))
 for i in range(13):
  tube(silver,1.3,1,lambda t:zipline(.05+i*.068)+[sg*(t-.5)*5,6,0],3)
 for i in range(6):
  stud(coat(.041,.045+.045*i,3),2.3,silver)
sleeveStart=len(D[group][0])
for sg in [-1,1]:
 def arm(u,v,r=0):
  x=134+432*v;a=tau*u
  rad=prof([(134,58),(170,76),(210,73),(300,66),(360,53),(409,54),(475,51),(534,40),(540,43),(566,43)],x)[0]
  rad+=r+((1+3.1*exp(-((v-.63)/.18)**2))*sin(43*v+4*cos(a)+2*sin(v*16)) +1.25*sin(88*v+4*sin(a*2)))*sin(pi*v)**.7
  return [sg*x,-56+rad*cos(a),1328+rad*sin(a)]
 grid(hide,24,58,arm,sg<0)
 for v in [.15,.919,.936,1]:tube(trim,2,30,lambda u:arm(u,v,1))
 tube(trim,1.45,64,lambda v:arm(.31,v,1))
 tube(silver,1.35,15,lambda t:arm(.04,.77+.15*t,2))
 stud(arm(0,.965,2),5)
