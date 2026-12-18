discard(B['Locks'])
silk=textile('silk',.49)
hairm=[silk,silk]
paths('Flyaway',(.034,.024,.021),.48,0,.26)
def lock(c,sign,ma):
 size=max(q[3] for q in c)
 n,k=(10,29) if size>4 else (5,18)
 vals=[spline(c,v) for v in np.linspace(0,1,k+1)]
 def pos(u,v):
  x,t,d,w,h=vals[round(v*k)]
  a=tau*u+.24*sin(v*6.2+x*.05)
  flute=1+.07*sin(5*a+v*4)
  return P(sign*(x+cos(a)*w*flute),t,d+h*sin(a)*flute)
 ob=grid('Silk',ma,n,k,pos);mapping(ob,n,k);weld(ob)
 if size>5:
  for j in range(2):
   line([pos((.25 if vals[k//2][2]>0 else .75)+.115*(2*j-1)+.033*sin(v*7),v)+V((.001*sign*sin(5*v),-.0011 if vals[k//2][2]>0 else .0011,0)) for v in np.linspace(0,1,k+1)],True)
src=open('../Mira2/groom.py').read().split('for sign in [-1,1]:',1)[1].split('for sg in (-1,1):')[0]
exec('for sign in [-1,1]:'+src)
for sg in [-1,1]:
 for j in range(4):
  q=j/3
  lock([(2+7*q,32+6*q,28,.01,.01),(13+14*q,50,53-7*q,5,3),(22+18*q,76,48-15*q,3.8,2.4),(27+18*q,101,41-20*q,2.7,1.6),(29+19*q,130,33-25*q,1.85,1.4),(38+13*q,155,22-18*q,1.61,.95),(34+23*q,181+11*q,22-14*q,.01,.01)],sg,silk)
 for j in range(5):
  x=sg*(6+j*11)
  lock([(x*.14,34,0,.01,.01),(x*.48,44+2*j,-37,6,3),(x*.76+3*sin(j),91,-56+j*j*.85,10,3),(x*.91+5*cos(1.7*j),150,-66+j*j*.76,11,3),(x*1.07+5*sin(j*.92),210,-77+j*j*.73,11,3),(x*1.18+6*sin(1.5*j+1),254,-75+j*j*.59,9,3),(x*1.04+4*cos(j),294+8*sin(j*4),-64+j*j*.72,6,3),(x*1.12,320-j*3+12*cos(j*3),-50+j*1.9,3,2),(x*.95,345-j*4+10*cos(j*3),-38,.01,.01)],1,silk)
 lock([(18,34,8,.01,.01),(36,55,26,6,4),(45,74,21,5,3),(50,110,8,5,3),(51,151,1,6,3),(59,176,-16,4,3),(65,191,-42,3,2),(71,227,-55,2,2),(68,248,-58,.01,.01)],sg,silk)
