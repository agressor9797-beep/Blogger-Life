indigo=mat('Stretch denim',(.045,.109,.213),.69,0,410)
cotton=mat('Cloud cotton',(.53,.515,.485),.71,0,330)
navy=mat('Blue canvas',(.016,.031,.067),.65,0,370)
src=open('pieces.py').readlines()
exec(''.join(src[15:33]+src[39:49]+src[54:62]).replace("use('Riviera')","use('Jeans')").replace('grid(jean,','grid(indigo,').replace('810+42*sin(a)**2-14*u+1.6*sin(49*a+sg)','803').replace('-1.24+(pi+2.48)*u','-pi/2+tau*u').replace('99+100*sin(q)','97+96*sin(q)').replace('-12+136*cos(q)','-4+120*cos(q)').replace(')*exp(-((v-.73)',')*(1-h)*exp(-((v-.73)'))
for sg in [-1,1]:
 def leg(u,v,pad=0):
  a=tau*u-pi/2;z=803-655*v
  c,r,d,w=prof([(148,65,35,-43,43),(179,65,38,-45,46),(194,65,44,-45,52),(215,69,44,-49,48),(310,78,56,-53,57),(385,79,59,-51,62),(471,73,55,-37,60),(525,70,62,-17,63),(610,79,69,0,78),(704,91,84,8,98),(770,95,91,6,104),(803,97,96,-4,120)],z)
  fold=(4.0*sin(z*.128+3*sin(a)+sg*.7)+1.4*sin(z*.221+4*cos(a)))*(exp(-((z-510)/75)**2)+exp(-((z-193)/54)**2))
  return [sg*(c+(r+pad+fold)*sin(a)),d+(w+pad+fold)*cos(a),z]
 grid(indigo,36,64,leg)
 for x in [.49,.508]:tube(thread,.86,48,lambda v:leg(x,v,1))
 for y in [.97,.995]:tube(thread,1.05,36,lambda u:leg(u,y,1))
 for i in range(5):
  u=[.106,.36,.549,.73,.92][i]
  grid(indigo,4,6,lambda x,y:panel(u+.034*x,.012+.16*y,sg,3+2*sin(pi*y)))
 for v in [.22,.238]:tube(thread,.86,23,lambda u:panel(.51+.49*u,v+.043*u,sg,2))
 for side in [0,1]:
  tube(thread,.92,18,lambda t:panel(.641+side*.226,.28+.324*t+.051*side,sg,5))
use('Court')
for sg in [-1,1]:
 def ankle(u,v,pad=0):
  a=tau*u
  return np.array([sg*(64+(40+6*smooth(v*2.7)+pad)*sin(a)),-42+(60+9*sin(pi*v)-v+pad)*cos(a),66+115*v+6*v*cos(a)])
 grid(navy,32,8,ankle)
 for y in [.14,.87,1]:tube(milk,1.3,32,lambda u:ankle(u,y,2))
 for j in range(3):
  for side in [-1,1]:
   tube(milk,2.4,8,lambda u:ankle(.074*side*(1-2*u),.32+.18*j+.17*u,4))
   stud(ankle(side*.074,.32+.18*j,2),4,silver)
 for edge in [-1,1]:
  grid(milk,4,9,lambda u,v:ankle(edge*(.084+u*.026),.13+.69*v,1.5))
  tube(milk,1.2,10,lambda t:ankle(edge*(.12+.22*t),.26+.26*sin(t*pi),2))
  tube(thread,1,10,lambda t:ankle(edge*(.12+.22*t),.21+.26*sin(t*pi),2))
 grid(navy,32,3,lambda u,v:ankle(u,1,-7*v))
 tube(milk,2.1,14,lambda t:ankle(.5,.8,1)+[8*cos(tau*t),-4,19*sin(tau*t)+19])
tee=B['shirt'].copy();tee.data=tee.data.copy();s.collection.objects.link(tee);tee.hide_render=False;tee.hide_set(False);tee.name='Cloud'
tee.data.materials.clear();tee.data.materials.append(cotton)
for v in tee.data.vertices:
 x,y,z=v.co;arm=smooth((abs(x)-.15)/.085);t=smooth((1.245-z)/.139)*(1-arm)
 # Redistribute lower panels along the waist and hip cross-sections
 z2=z-.103*t+arm*.09*(z-1.328)+.011*smooth((z-1.305)/.078)*(1-arm)
 u=smooth((1.242-z)/.105)*(1-arm)
 a=atan2(x,.018-y)
 width,depth,mid=prof([(985,184,147,-10),(1020,171,140,-17),(1065,159,127,-23),(1120,147,118,-23),(1170,143,120,-20),(1240,143,123,-12)],z2*1000)
 fold=.0042*sin(11*a+z2*6)+.0023*cos(18*a+z2*14)+.002*sin(6*a-z2*28)
 tx=(width*.001+fold)*sin(a)
 ty=mid*.001-(depth*.001+fold)*cos(a)
 tx+=.29*(x*1.55-tx)
 ty+=.26*((y-.012)*1.32-.008-ty)
 v.co.x=(x*1.07+arm*copysign(.005,x))*(1-u)+tx*u
 v.co.y=((y-.05)*1.13+.05)*(1-u)+ty*u
 v.co.z=z2+.005*sin(4*a)*u+.003*sin(7*a+.6)*u
 # Hem follows pelvis, without elbow influences
 if z2<1.135:
  for group in list(v.groups):tee.vertex_groups[group.group].remove([v.index])
  f=smooth((z2-.994)/.17)
  for bone,w in [('Hips',1-f),('Spine',f)]:tee.vertex_groups[bone].add([v.index],w,'REPLACE')
bm=bmesh.new();bm.from_mesh(tee.data)
bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.000004)
for _ in range(5):bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if v.co.z<1.225],factor=.48,use_axis_x=True,use_axis_y=True,use_axis_z=True)
for _ in range(6):bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if abs(v.co.x)>.23],factor=.48,use_axis_x=True,use_axis_y=True,use_axis_z=True)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(tee.data);bm.free()
tee.data.update()
normals=[]
for v in tee.data.vertices:
 x,y,z=v.co
 radial=V((x,y+.015,.022)).normalized()
 f=smooth((1.22-z)/.105)
 normals.append(v.normal.normalized().lerp(radial,.78*f).normalized())
tee.data.normals_split_custom_set_from_vertices(normals)
rib=mat('Modal rib',(.065,.057,.091),.67,0,410)
mint=mat('Mint binding',(.29,.72,.61),.65)
use('Luna')
def camisole(u,v,pad=0):
 a=tau*u;d=min(a,tau-a)
 h=1126+(prof([(0,1241),(.34,1252),(.71,1301),(1.2,1254),(1.56,1240),(2.47,1291),(pi,1256)],d)[0]-1126)*v
 return bust(h,a,3+pad+1.1*cos(11*a)*sin(pi*v))
grid(rib,76,15,camisole)
for v,r,m in [(0,2.4,rib),(.13,1.3,trim),(.045,1.05,mint),(1,1.9,trim)]:
 tube(m,r,92,lambda t:camisole(t,v,1.3))
for sg in [-1,1]:
 def ribbon(u,v):
  x,d,h=prof([(0,81,111,1268),(.2,87,77,1324),(.38,91,36,1378),(.54,94,-37,1402),(.7,91,-95,1370),(1,79,-105,1265)],v)
  return [sg*(x+23*(u-.5)),d-(u-.5)*16*cos(pi*v),h+sin(pi*u)]
 grid(rib,5,21,ribbon)
 for i in [0,1]:tube(trim,1.25,22,lambda v:ribbon(i,v))
 tube(trim,1,14,lambda v:camisole((sg*(.113+.014*sin(pi*v)))%1,v,1))
for i in range(72):tube(mint,.63,1,lambda t:camisole((i+.6*t)/72,.094,1.4),3)
grid(rib,76,2,lambda u,v:camisole(u,0,1-4*v))
use('Iris')
def brief(u,v,sg,r=0):
 a=pi*u;h=smooth((v-.7)/.3)
 z=1015*(1-v)+v*(800+26*sin(a)**2-6*u)
 w,f,b=prof([(795,191,110,-114),(860,196,111,-137),(907,190,115,-141),(958,167,128,-121),(1015,145,124,-82)],z)
 q=-pi/2+tau*u
 x=(1-h)*w*sin(a)+h*(96+95*sin(q))
 d=(1-h)*((f+b)/2+(f-b)/2*cos(a))+h*(-4+124*cos(q))
 return [sg*(x+r*sin(a+h*(q-a))),d+r*cos(a+h*(q-a)),z]
for sg in [-1,1]:
 grid(rib,48,20,lambda u,v:brief(u,v,sg))
 for v,r,m in [(0,2,rib),(.04,1.2,mint),(.105,1.45,trim),(.977,1,mint),(1,2.2,rib)]:tube(m,r,54,lambda u:brief(u,v,sg,1))
 tube(trim,1.15,20,lambda t:brief(.49,.11+.89*t,sg,1))
for sg in [-1,1]:
 grid(rib,48,3,lambda u,v:brief(u,.11*v,sg,1))
 grid(rib,48,2,lambda u,v:brief(u,1,sg,1-4*v))
 for i in range(38):tube(mint,.67,1,lambda t:brief((i+.57*t)/38,.083,sg,2),3)
