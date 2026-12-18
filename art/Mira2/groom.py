# Sections specify distance from centre, vertical drop, depth, width and thickness.
def spline(c,u):
 f=min(len(c)-1.00001,max(0,u)*(len(c)-1));j=int(f);q=f-j
 a,b0,c0,d=[np.array(c[min(len(c)-1,max(0,i))]) for i in [j-1,j,j+1,j+2]]
 return b0+.5*q*(c0-a+q*(2*a-5*b0+4*c0-d+q*(3*(b0-c0)+d-a)))
def lock(c,sign,ma):
 def pos(u,v):
  x,t,d,w,h=spline(c,v)
  return P(sign*(x+cos(tau*u)*w),t,d+h*sin(tau*u))
 ob=grid('Silk lock',ma,8,25,pos)
 bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00008)
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free()
hairm=[material('Obsidian',(.012,.008,.012),.56),material('Indigo silk',(.019,.014,.019),.57)]
for sign in [-1,1]:
 lock([(2,36,37,.01,.01),(12,48,51,9,3),(23,76,45,7,3.8),(29,100,39,5.5,3),(32,125,30,4,2.4),(39,153,20,2.6,1.4),(37,193,23,.01,.01)],sign,hairm[0])
 lock([(6,37,32,.01,.01),(22,49,41,9,5),(36,74,34,11,6),(41,107,22,10,5),(45,141,12,9,4),(48,166,6,6,3),(55,187,6,2,1.1),(60,201,3,.01,.01)],sign,hairm[1])
 lock([(18,41,8,.01,.01),(39,68,4,7,12),(47,107,1,6,10),(48,144,0,6,8),(60,166,-10,5,6),(69,172,-31,3,4),(67,196,-45,.01,.01)],sign,hairm[0])
 for j in range(3):
  x=sign*(25+8*j)
  lock([(x,75,-31,.01,.01),(x*1.1,131,-49+j*5,9,4),(x*1.33,185,-63+j*6,10,6),(x*1.24,241,-72+j*5,9,5),(x*1.43,290,-61+j*6,7,3),(x*1.2,331-j*9,-45,3,2),(x*1.04,351-j*10,-39,.01,.01)],1,hairm[j%2])
lock([(28,92,11,.01,.01),(34,126,31,9,4),(34,163,24,11,4),(42,198,41,11,4),(50,228,58,8,5),(55,256,61,6,4),(49,279,56,4,2),(43,294,47,.01,.01)],1,hairm[0])
lock([(34,132,14,.01,.01),(45,171,17,5,3),(54,212,42,6,3),(58,242,58,4,3),(63,257,55,2,1),(60,272,46,.01,.01)],1,hairm[1])
for sign in [-1,1]:
 for j in range(3):
  lock([(5+j,40,44,.01,.01),(14+j*3,58,50-j,1.2,.77),(22+j*4,84,45-j*1.4,.84,.64),(25+j*5,110,37-j*2,.68,.34),(32+j*5,134,25-j*2,.39,.29),(30+j*6,151+j*7,20-j,.01,.01)],sign,hairm[j%2])
for sg in (-1,1):
 paths('Wisps '+str(sg),(.032,.023,.024),.52,0,.24)
 for j in range(5):
  c=[(5+j,36,39),(15+2*j,51,54-j*.83),(24+3*j,79,49-j*1.6),(30+2.7*j,106,42-j*2),(31+3*j,131,34-j*2),(34+3*j,150,25-j*2),(36+4*j,167+j*3,18-j)]
  line([P(sg*x,t,d) for x,t,d in (spline(c,u) for u in np.linspace(0,1,25))],True)
