from scipy.interpolate import CubicSpline,PchipInterpolator
import numpy as np
from math import *
rng=np.random.default_rng(2160)
R=rng.uniform
# Right half sheet. Rows: part, ridge, crown, temple, ear and collar.
keys=[0,.09,.19,.32,.49,.68,.86,1]
stations=[
[[.6,1637,119],[.7,1655,110],[.6,1675,93],[.8,1697,65],[.9,1709,37],[.7,1711,10],[.8,1708,-24],[.0,1700,-45]],
[[12,1654,128],[15,1674,118],[19,1695,102],[23,1712,78],[23,1725,44],[22,1726,6],[14,1721,-33],[0,1713,-62]],
[[42,1652,126],[53,1670,116],[63,1687,96],[71,1696,68],[75,1700,33],[62,1704,-15],[38,1704,-64],[-1,1693,-92]],
[[77,1617,108],[86,1634,99],[98,1649,79],[108,1655,50],[109,1659,6],[91,1666,-58],[51,1668,-104],[-1,1663,-125]],
[[96,1567,87],[106,1579,78],[118,1589,58],[127,1597,26],[126,1594,-33],[99,1599,-92],[56,1604,-128],[-1,1602,-144]],
[[99,1502,77],[114,1508,69],[125,1513,46],[133,1514,8],[130,1512,-56],[99,1518,-109],[53,1525,-139],[-2,1526,-150]],
[[88,1445,81],[110,1444,71],[126,1443,42],[139,1442,-19],[132,1446,-93],[98,1448,-137],[53,1450,-154],[-2,1450,-158]]]
profile=PchipInterpolator(keys,np.array(stations),axis=1)
grid=np.array([0,.045,.112,.205,.30,.39,.47,.55,.65,.76,.87,1.])
def smooth(x):
 a=np.clip(x,0,1);return a*a*(3-2*a)
def unit(v):
 return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-10)
def xyz(v):
 return v[..., [0,2,1]]*np.array([.001,-.001,.001])
cards=[]
def lock(side,lo,hi,layer,level=0,kind=''):
 q=(lo+hi)/2
 front=q<.19
 seed=R(.02,.98)
 phase=R(0,6.28)
 wispy=kind=='fly'
 fringe=kind=='frame'
 n=46 if level==0 else (36 if level==1 else 28)
 w=5 if level==0 else (4 if level==1 else 3)
 if wispy: w=2;n=21
 count=2 if wispy else 9
 Q=np.linspace(lo,hi,count)
 C=profile(np.clip(Q,0,1))
 def section(q):
  if front:
   t=q/.19
   end=R(1150,1230) if not fringe else R(1340,1450)
   if level==0:end=1170+35*sin(phase)
   if level==2:end+=R(20,88)
   if wispy:end=R(1220,1450)
   return [[91+40*t,1388,106-47*t],[81+46*t,1324,125-48*t],[88+43*t,1267,162-44*t],[94+28*t,1228,163-26*t],[101+13*t,end,159-13*t]]
  t=(q-.19)/.81
  end=1029+96*(1-t)**2+R(-54,47)+level*29
  if wispy:end=R(1050,1430)
  return [[148*(1-t**1.45),1383,-113-58*sin(t*pi/2)],[157*(1-t**1.3),1304,-146-39*sin(t*pi/2)],[158*(1-t**1.22),1217,-133-47*sin(t*pi/2)],[149*(1-t**1.16),1129,-118-53*sin(t*pi/2)],[133*(1-t),end,-110-40*sin(t*pi/2)]]
 # Share end height and allow minor diagonal cut through the bundle.
 st=np.array([section(x) for x in Q]).transpose(1,0,2)
 end=st[-1,0,1];st[-1,:,1]=end
 if front:
  start=1445.
  f=np.clip((start-end)/280,.12,1.)
  st[:,:,1]=start+(end-start)*np.array([.20,.43,.65,.83,1.])[:,None]
  st[:,:,2]=np.array([88,115,158,174,171])[:,None]-np.array([35,44,37,29,25])[:,None]*(Q/.19)
  if end>1300:st[:,:,2]=np.array([84,89,92,102,105])[:,None]-17*Q/.19
  if fringe:
   st[:,:,0]=np.array([83,78,79,84,86])[:,None]+(Q-q)*190
   st[:,:,2]+=12
 else:
  st[:,:,1]=1450+(end-1450)*np.array([.18,.39,.60,.81,1.])[:,None]
  st[:,:,0]-=np.linspace(0,6,5)[:,None]
 K=np.concatenate([C,st])
 if fringe or wispy:
  K[1:7,:,0]-=np.array([1,4,8,7,9,10])[:,None]*(1 if front else 0)
  K[1:7,:,2]+=np.array([3,5,7,12,14,13])[:,None]*(1 if front else 0)
 t=np.linspace(0,1,n)
 p=CubicSpline(grid,K,axis=0)(t)
 mid=p.mean(1)
 d=unit(np.gradient(mid,axis=0))
 cross=p[:,-1]-p[:,0]
 nor=unit(np.cross(d,cross))
 # Orient the arch consistently through the shoulder.
 for i in range(len(nor)):
  if i and np.dot(nor[i],nor[i-1])<0:nor[i]*=-1
 if np.dot(nor[3],np.array([.4,.85,.55-q]))<0:nor*=-1
 sidevec=unit(np.cross(nor,d))
 if np.dot(sidevec[4],cross[4])<0:sidevec*=-1
 tail=smooth((t-.29)/.37)
 a=(.6+level*.44)*np.sin(phase+t*10)*tail
 ax=unit(sidevec*np.cos(a[:,None])+nor*np.sin(a[:,None]))
 normal=unit(nor*np.cos(a[:,None])-sidevec*np.sin(a[:,None]))
 width=np.maximum(1,np.linalg.norm(cross,axis=1))
 width=width*(1-tail)+(np.clip(width,9,48) if not front else np.clip(width,8,29))*tail
 if wispy:width=np.full(n,R(.38,1.55))
 if fringe:width=np.full(n,R(2.4,6.5))
 wave=tail*(1 if not front else .65)
 mid[:,0]+=wave*((10+3*level)*np.sin(t*15+side*.65+q*4)+7*np.cos(phase+t*16))
 mid[:,2]+=wave*9*np.sin(t*17+q*4+phase)
 if front and not fringe:
  mid[:,2]=np.maximum(mid[:,2],(158-12*q/.19)*smooth((1318-mid[:,1])/95))
 lift=smooth(t/.12)*(layer+1.6*np.sin(t*17+phase))
 if wispy: lift+=smooth(t/.1)*R(3,14)*np.sin(t*6+phase)
 mid+=nor*lift[:,None]
 taper=1-.993*smooth((t-(.67 if level else .77))/(.33 if level else .23))
 if level==0: taper=1-.985*smooth((t-.81)/.19)
 width*=taper
 mid[:,0]+=np.sin(t*9+phase)*smooth(t/.2)*1.6
 def sample(u):
  u=np.array(u).reshape(1,-1,1)
  pos=mid[:,None,:]+ax[:,None,:]*width[:,None,None]*u*.5
  pos+=normal[:,None,:]*(1-u*u)*width[:,None,None]*(.12 if level==0 else .19)
  pos[:,:,0]*=side
  return pos
 v=sample(np.linspace(-1,1,w))
 if not wispy and not fringe:
  # Conform proximal rows to the scalp sheet to close the part.
  alpha=(1-smooth(t/.215))[:,None,None]
  root=p[:,np.round(np.linspace(0,count-1,w)).astype(int)].copy()
  root+=nor[:,None,:]*lift[:,None,None]
  root[:,:,0]*=side
  v=v*(1-alpha)+root*alpha
 cards.append((v,1 if front else 2,seed,level,kind))
for side in [-1,1]:
 for l,h,N in [(0,.19,4),(.19,1,14)]:
  for i in range(N):
   a=l+(h-l)*i/N;b=l+(h-l)*(i+1)/N
   lock(side,max(l,a-.012),min(h,b+.012),-3,0)
   lock(side,max(l,a-.018),min(h,b+.016),3,1)
  for i in range(N+3):
   q=R(l+.006,h-.006);wid=R(.009,.025)
   lock(side,max(l,q-wid),min(h,q+wid),R(5,11),2)
  for i in range(N*2):
   q=R(l+.005,h-.005);lock(side,q-.003,q+.003,R(6,12),2,'fly')
 for i in range(5):lock(side,.01+i*.011,.024+i*.011,3+i,2,'frame')
