p='jacket.py'
s=open(p).read().replace('sleeveStart=', ''' def yoke(u,v):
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
sleeveStart=''').replace('170,81','170,76').replace('210,78','210,73').replace('409,59','409,54').replace('475,54','475,51').replace('3*sin(47*v+3*cos(a*2)+1.4*sin(v*19))+1.8*sin(98*v+3*sin(a))','(1+3.1*exp(-((v-.63)/.18)**2))*sin(43*v+4*cos(a)+2*sin(v*16)) +1.25*sin(88*v+4*sin(a*2))')
open(p,'w').write(s)
p='pieces.py'
s=open(p).read().replace('1.8*sin(h','2.3*sin(h').replace('edge+3+fold','edge+2+fold').replace('random.uniform(3,14)','random.uniform(4,17)').replace('tube(ice,.62','tube(ice,.88').replace('range(80)','range(108)').replace('for j in [0,1]:\n def gus',''' for line in range(2):
  tube(seam,.85,19,lambda u:pocket(u,.03+.035*line))
 for x in [.03,.97]:stud(pocket(x,.04)+[0,-1,0],3.4,gold,-1)
 for line in range(3):
  for j in range(4):
   u=.112+line*.066+j*.011
   v=.60+.085*line+.047*sin(j*.64)
   tube(ice,.97,7,lambda t:panel(u+.052*t,v+.009*sin(t*pi)+.006*j,sg,2),3,True)
 for j in range(18):
  tube(thread,.86,1,lambda t:panel(.17+.252*(j+t*.62)/18,.214+.185*sqrt((j+t*.62)/18),sg,2),3)
for j in [0,1]:
 def gus''')
open(p,'w').write(s)
