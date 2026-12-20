"""Blogger Life Atelier: Le Passage des Ormes — original miniature architecture.
Run: python tools/build_quartier.py [output.glb]. No dependencies or downloaded models.
Coordinates in metres, Godot +Y up, +Z toward the apartment. The city has no collision.
"""
from pathlib import Path
import struct, math, random, sys, json, collections
from math import sin,cos,pi
rng=random.Random(61538)
v=[]; norm=[]; col=[]; uv=[];uv2=[]; indices=[]; cache={}; count=collections.Counter()
def plus(p,q):return tuple(a+b for a,b in zip(p,q))
def minus(p,q):return tuple(a-b for a,b in zip(p,q))
def times(p,t):return tuple(a*t for a in p)
def dot(p,q):return sum(a*b for a,b in zip(p,q))
def cross(p,q):return (p[1]*q[2]-p[2]*q[1],p[2]*q[0]-p[0]*q[2],p[0]*q[1]-p[1]*q[0])
def unit(p):return times(p,1/max(1e-12,math.sqrt(dot(p,p))))
def mix(p,q,t):return plus(times(p,1-t),times(q,t))
def paint(hex,vary=1):
    if isinstance(hex,tuple):return hex
    return tuple(max(0,min(255,round(int(hex[i:i+2],16)*vary))) for i in [0,2,4])+(255,)
def face(pts,c,tag=0,shade=1,ns=None):
    n=unit(cross(minus(pts[1],pts[0]),minus(pts[2],pts[0])))
    if dot(n,n)<.5:return
    c=paint(c,shade)
    ids=[]
    mid=[sum(q[k] for q in pts)/len(pts) for k in (0,1,2)]
    window_seed=(.5+.49*sin(mid[0]*5.12+mid[1]*13.24+mid[2]*2.31)) if tag==1 else 0.
    x0=min(a[0] for a in pts);x1=max(a[0] for a in pts)
    y0=min(a[1] for a in pts);y1=max(a[1] for a in pts)
    for i,p in enumerate(pts):
        no=ns[i] if ns else n
        detail=(round((p[0]-x0)/max(.0001,x1-x0),4),round((p[1]-y0)/max(.0001,y1-y0),4)) if tag in [1,4,5] else (0,0)
        t=(tuple(round(a,5) for a in p),tuple(round(a,4) for a in no),c,tag,detail,window_seed)
        if t not in cache:
            cache[t]=len(v);v.append(t[0]);norm.append(t[1]);col.append(c);uv.append((tag,window_seed));uv2.append(detail)
        ids.append(cache[t])
    for i in range(1,len(ids)-1):indices.extend([ids[0],ids[i],ids[i+1]])
def slab(x,y,z,w,h,d,c,tag=0, bevel=0):
    if min(w,h,d)<=0:raise ValueError((w,h,d))
    a,b,e=w/2,d/2,min(w/4,d/4,bevel); lo=y-h/2; hi=y+h/2
    # bevel vertical corners in plan; clockwise viewed from above gives outward side normals.
    sh=[(-a,-b),(-a,b),(a,b),(a,-b)] if not bevel else [(-a+e,-b),(-a,-b+e),(-a,b-e),(-a+e,b),(a-e,b),(a,b-e),(a,-b+e),(a-e,-b)]
    ring=[(x+i,lo,z+j) for i,j in sh];top=[(x+i,hi,z+j) for i,j in sh]
    for i in range(len(sh)):j=(i+1)%len(sh);face([ring[i],ring[j],top[j],top[i]],c,tag)
    face(top,c,tag);face(list(reversed(ring)),c,tag,.93)
def beam(p,q,r,s,c,n=7,tag=0):
    axis=unit(minus(q,p));u=unit(cross(axis,(1,0,0) if abs(axis[0])<.8 else (0,1,0)));w=cross(axis,u)
    a=[];b=[]
    for i in range(n):
        d=plus(times(u,cos(2*pi*i/n)),times(w,sin(2*pi*i/n)))
        a.append(plus(p,times(d,r)));b.append(plus(q,times(d,s)))
    for i in range(n):
        j=(i+1)%n;face((a[i],a[j],b[j],b[i]),c,tag)
    face(b,c,tag);face(a[::-1],c,tag)
def roof(x,z,y,w,d,rise,slate,kind):
    # A mansard has an actual sloping hem, knee, seam ribs, top ridge and gable end caps.
    sh=[(x-w*.5,y,z-d),(x-w*.5,y,z),(x+w*.5,y,z),(x+w*.5,y,z-d)]
    k=[(x-w*.5+.39,y+rise*.71,z-d+.35),(x-w*.5+.39,y+rise*.71,z-.50),(x+w*.5-.39,y+rise*.71,z-.50),(x+w*.5-.39,y+rise*.71,z-d+.35)]
    a=(x-w*.5+.62,y+rise,z-d*.50);b=(x+w*.5-.62,y+rise,z-d*.50)
    for j in range(4):i=(j+1)%4;face((sh[j],sh[i],k[i],k[j]),slate,shade=(.86,1,.95,.89)[j])
    face((k[1],k[2],b,a),slate,shade=1.07);face((k[3],k[0],a,b),slate,shade=.9);face((k[0],k[1],a),slate);face((k[2],k[3],b),slate)
    beam(a,b,.045,.045,'9d9d89',7)
    for j in range(1,int(w/.7)):
        t=j/int(w/.7);beam(mix(sh[1],sh[2],t),mix(k[1],k[2],t),.013,.015,'899792',5)
def arcade(x,base,z,w,h,stone,gl):
    # Sculpted arch window: paired reveal strips, elliptical crown, raised keystone & sill.
    rad=w*.5; spring=base+h-min(.45,w*.40); ry=base+h-spring; ridge=.075
    inner=[(x+rad*cos(t*pi/14),spring+ry*sin(t*pi/14),z) for t in range(15)]
    outer=[(x+(rad+ridge)*cos(t*pi/14),spring+(ry+ridge)*sin(t*pi/14),z+.038) for t in range(15)]
    # Broad chamfer, carved reveal, recessed glass rather than flush paint. The reveal
    # has four profiles: foot on wall -> bevel -> inner return -> glazing bead.
    def outline(dx,dy,zz):
        ring=[(x+(rad+dx)*cos(t*pi/14),spring+(ry+dy)*sin(t*pi/14),zz) for t in range(15)]
        return [(x-rad-dx,base-dx,zz),(x+rad+dx,base-dx,zz)]+ring
    aa=outline(.095,.10,z+.011);bb=outline(.068,.083,z+.100);cc=outline(.002,.006,z+.088);dd=outline(-.057,-.048,z+.029)
    # shadow of moulding and upper head; a small real ledge casts a darker return under the sill
    shade=[(a+.057,b-.07,c-.01) for a,b,c in aa];face(shade,'ab9d91')
    for a,b,ccol in [(aa,bb,'d3c2a6'),(bb,cc,'efdcbb'),(cc,dd,'918d83')]:
        for k in range(len(a)):
            l=(k+1)%len(a);face((a[k],a[l],b[l],b[k]),ccol)
    face(dd,gl,1)
    for j in range(14):face((inner[j],outer[j],outer[j+1],inner[j+1]),stone)
    for side in (-1,1):slab(x+side*(rad+.036),(base+spring)/2,z+.011,.072,spring-base,.086,stone)
    slab(x,spring-.03,z+.043,w+.13,.053,.085,stone);slab(x,base+.06,z+.068,w+.22,.105,.20,stone)
    slab(x,(base+spring)/2,z+.045,.047,spring-base,.059,'bbc2b9')
    slab(x,spring+ry+.05,z+.064,.13,.18,.13,stone,bevel=.014)
def awning(x,y,z,w,cloth):
    # Canvas stretches over curved ribs; scalloped front hem and actual fabric depth.
    n=12
    for j in range(n):
        left=x-w/2+w*j/n;right=x-w/2+w*(j+1)/n;c=cloth if j%2 else 'f1ddbc'
        arc=[(z-.02,y+.02),(z+.18,y+.003),(z+.43,y-.075),(z+.68,y-.205),(z+.78,y-.31)]
        for k in range(4):
            z1,y1=arc[k];z2,y2=arc[k+1];face(((left,y1,z1),(left,y2,z2),(right,y2,z2),(right,y1,z1)),c)
        z1,y1=arc[-1]
        face([(left,y1,z1),(left,y1-.13,z1),(left+(right-left)*.28,y1-.18,z1+.016),(right-(right-left)*.28,y1-.18,z1+.016),(right,y1-.13,z1),(right,y1,z1)],c)
    for side in (-1,1):beam((x+side*w*.47,y-.68,z),(x+side*w*.47,y-.31,z+.78),.026,.026,'596a67')
def bloom(x,y,z,sz,c,seed):
    # Rounded nonperiodic leaf clusters, softly blended normals with broad painted planes.
    rnd=random.Random(seed); rows=[]; normals=[];n,m=((6,3) if max(sz)<.3 else (9,5));angle=rnd.random()*pi
    for j in range(m+1):
        a=pi*j/m;row=[];ns=[]
        for i in range(n):
            b=2*pi*i/n+(.16 if j%2 else 0)+angle
            rr=1+.070*sin(3*b+a*1.6)+.062*cos(a*4-b*2)
            no=(sin(a)*cos(b),cos(a),sin(a)*sin(b))
            row.append((x+sz[0]*no[0]*rr,y+sz[1]*no[1]*rr,z+sz[2]*no[2]*rr))
            ns.append(unit((no[0]/sz[0],no[1]/sz[1],no[2]/sz[2])))
        rows.append(row);normals.append(ns)
    for j in range(m):
        for i in range(n):
            t=(i+1)%n; ids=[(j,i),(j,t),(j+1,t),(j+1,i)]
            if j==0:ids=ids[1:]
            if j==m-1:ids=ids[:3]
            face([rows[a][b] for a,b in ids],c,2,.975+.030*rnd.random(),[normals[a][b] for a,b in ids])
    if max(sz)>.5:
        # Paired leafy tips on the rounded crown. These are small solid silhouettes
        # with a raised central vein, not alpha cards or an overhead noise texture.
        for j in range(43):
            a=rnd.uniform(.19,2.30);b=rnd.uniform(0,2*pi)
            d=(sin(a)*cos(b),cos(a),sin(a)*sin(b))
            rr=1+.070*sin(3*b+a*1.6)+.062*cos(a*4-b*2)
            anchor=(x+sz[0]*d[0]*rr,y+sz[1]*d[1]*rr,z+sz[2]*d[2]*rr)
            for k in range(2):
                a1=b+rnd.uniform(-.66,.66);height=rnd.uniform(.45,1.30)
                advance=times(unit((cos(a1),height,sin(a1))),.155*max(sz))
                across=times(unit((-sin(a1),.14,cos(a1))),.055*max(sz))
                root=plus(anchor,times(advance,-.11));tip=plus(anchor,advance);mid=plus(mix(root,tip,.49),times(d,.016))
                left=minus(mid,across);right=plus(mid,across)
                tone=paint(c,rnd.uniform(.95,1.12));veinn=unit((d[0],max(.22,d[1]),d[2]))
                face((root,mid,left),tone,2,ns=[veinn]*3);face((left,mid,tip),tone,2,ns=[veinn]*3)
                no=unit(plus(veinn,(-.13,.08,.04)))
                face((root,right,mid),tone,2,ns=[no]*3);face((right,tip,mid),tone,2,ns=[no]*3)
def tree(x,z,y,r,seed):
    q=random.Random(seed);beam((x,y,z),(x+.07,y+r*2.25,z),r*.125,r*.055,'837866')
    for j in range(7):
        a=2*pi*j/6+.41;dist=r*(.60 if j<6 else .04);up=r*(2.12+.21*q.random() if j<6 else 2.86)
        tx=x+dist*cos(a);tz=z+dist*sin(a)
        beam((x+.06,y+r*(1+.14*q.random()),z),(tx, y+up-.04,tz),r*.055,.025,'827d67')
        leaf=q.choice(['8fa686','a8b492','94aa8c','abc3a1','829f87']) if seed%4 else q.choice(['adc39b','c5cd9e','a2b798'])
        bloom(tx,y+up,tz,(r*.70,r*(.64+.09*q.random()),r*.70),leaf,seed*20+j)
DARK='475e62';stone='e9d7b8';base_y=-5.2
def building(x,z,w,d,stories,h,body,top,kind):
    count['houses']+=1;y=base_y;hi=y+stories*h
    slab(x,(y+hi)/2,z-d/2,w,hi-y,d,body,4,bevel=.12)
    # Layered cornices, entablature, banded rusticated ground floor and pilasters.
    for dy,thick,over,co in [(-.14,.16,.04,'b79e89'),(0,.13,.14,stone),(.09,.076,.20,'ece1c9')]:slab(x,hi+dy,z-d/2,w+2*over,thick,d+2*over,co,bevel=.11)
    # Separate relief courses get a recess/contact under each overhang.
    for jj in range(1,stories+1):
        slab(x,y+jj*h-.177,z+.018,w-.05,.075,.055,'b3a28f')
    for j in range(1,stories):slab(x,y+j*h-.08,z-d/2+.03,w+.09,.104,d+.11,'d9c3a6',bevel=.07)
    for s in (-1,1):
        xx=x+s*(w/2-.16);slab(xx,(hi+y)/2,z+.025,.18,hi-y,.095,stone)
        for i in range(1,stories*3):slab(xx,y+i*h/3,z+.072,.25,.090,.085,'d7c6ab')
    bays=max(2,round(w/2.07))
    for j in range(stories):
        for i in range(bays):
            xx=x-w/2+(i+.5)*w/bays;by=y+j*h+.47 if j else y+.13
            win_w=min(1.31,w/bays*.55) if j else w/bays*.70
            ht=h*.64 if j else h*.83; gl=['718e93','7e9291','7f8e95','71838c','8baba8'][(i*3+j+kind)%5]
            arcade(xx,by,z+.026,win_w,ht,stone,gl)
            if j>0 and (i+2*kind)%3==0 and j==stories-1:
                slab(xx,by-.10,z+.24,win_w+.45,.14,.58,'e2cfad',bevel=.065)
                for a in [-.235,.235]:
                    for side in (-1,1):beam((xx+side*(win_w/2+.12),by,z+.23+a),(xx+side*(win_w/2+.12),by+.63,z+.23+a),.024,.024,DARK)
                beam((xx-win_w/2-.12,by+.63,z+.47),(xx+win_w/2+.12,by+.63,z+.47),.035,.035,DARK)
                for ii in range(6):
                    xxx=xx+(ii/5-.5)*(win_w+.22);beam((xxx,by,z+.47),(xxx,by+.61,z+.47),.016,.016,DARK,5)
            elif j>0 and i%3==1:
                slab(xx,by+.04,z+.16,win_w*.77,.20,.31,'a97159',bevel=.035)
                # Three color masses rather than tiny aliased leaves.
                for k in [-1,0,1]:bloom(xx+k*win_w*.23,by+.20+.025*(k%2),z+.17,(.16,.13,.14),'7f967c',i*19+j*3+k)
    # Genuine projecting two-storey oriel on the centre house. The front window
    # and two facets meet at pilasters; it has its own support brackets and copper cap.
    if kind in [3,4,7]:
        xx=x-w*.21; b=y+h-.1; depth=.62
        # Position away from the surrounding bay line.
        shell=[(-.86,0),(-.55,depth),(.55,depth),(.86,0)]
        for jj in range(2):
            floor=b+jj*h
            for k in range(3):
                aa=(xx+shell[k][0],floor,z+.11+shell[k][1]);bb=(xx+shell[k+1][0],floor,z+.11+shell[k+1][1])
                span=minus(bb,aa);normal=unit((-span[2],0,span[0]))
                def surface(u,vv,off=0):
                    return plus(plus(plus(aa,times(span,u)),(0,vv*h,0)),times(normal,off))
                face([surface(0,0),surface(1,0),surface(1,1),surface(0,1)],'95a79e',4)
                face([surface(.09,.20,.026),surface(.91,.20,.026),surface(.91,.83,.026),surface(.09,.83,.026)],'739399',1)
                for t in [.1,.5,.90]:beam(surface(t,.2,.04),surface(t,.84,.04),.025,.025,'c5c6af',5)
                beam(surface(.055,.71,.047),surface(.945,.71,.047),.031,.031,'b9c1ad',6)
                beam(surface(.01,.17,.04),surface(.99,.17,.04),.053,.053,'c6c6aa',6)
                beam(surface(.0,.95,.06),surface(1,.95,.06),.075,.075,'d6d1b2',6)
                beam(surface(.0,.01,.036),surface(.0,.99,.036),.055,.055,'c5c7ac',6)
                cap=(xx,b+2*h+.46,z+.14)
                face([surface(0,1,.08),surface(1,1,.08),cap],'687f80')
        for g in [-.56,.56]:beam((xx+g,b-.55,z+.13),(xx+g,b,z+.57),.095,.085,'928e77',6)
    if kind%2==0:awning(x,y+h-.20,z+.13,w*.83,['b77a63','6d9994','bb9967'][kind%3])
    if kind in [1,4,5,6]:
        # Suspended oval shop crest, with a forged bracket and sunburst emblem.
        sx=x+w*.32;y1=y+h-.01
        beam((sx,y1+.17,z+.08),(sx,y1+.17,z+.83),.035,.035,'536962')
        beam((sx,y1-.18,z+.15),(sx,y1+.17,z+.81),.025,.025,'536962')
        beam((sx,y1+.12,z+.73),(sx,y1-.18,z+.73),.019,.019,'6a756a')
        beam((sx,y1-.37,z+.72),(sx,y1-.37,z+.81),.235,.235,'c2a46f',20)
        beam((sx,y1-.37,z+.815),(sx,y1-.37,z+.836),.201,.201,'677e74',20)
        for ang in range(4):
            theta=ang*pi/2+pi/4
            beam((sx,y1-.37,z+.846),(sx+.12*cos(theta),y1-.37+.12*sin(theta),z+.846),.025,.012,'dbca9e',5)
    rise=1.1+.15*(kind%3)
    roof(x,z+.14,hi+.1,w+.40,d+.25,rise,top,kind)
    for k in range(1 if w<6.6 else 2):
        dx=x+(.5-k)*(w*.43) if w>=6.6 else x
        dy=hi+.45;dz=z+.005
        slab(dx,dy+.22,dz-.03,.75,.50,.63,body,bevel=.02)
        facade=((dx-.45,dy+.43,dz+.35),(dx+.45,dy+.43,dz+.35),(dx,dy+.80,dz+.35))
        face(facade,stone); face([(i,j,k-.52) for i,j,k in reversed(facade)],stone)
        for side in [-1,1]:
            a=(dx+.49*side,dy+.42,dz+.37);b=(dx,dy+.82,dz+.37)
            face((a,b,plus(b,(0,0,-.72)),plus(a,(0,0,-.72))),top)
        slab(dx,dy+.19,dz+.297,.29,.39,.03,'708b94',1)
    slab(x-w*.32,hi+rise+.21,z-d*.54,.39,.89,.45,'b38f7a',bevel=.024)
    slab(x-w*.32,hi+rise+.65,z-d*.54,.51,.10,.56,'ead4b1',bevel=.035)
# At 3 depths: near shop-lined passage, distant roof ridges, skyline and bell pavilion.
for i,(x,w,z,n) in enumerate([(-28,6,-16,3),(-21.8,6.6,-15,3),(-15.1,6.4,-15.7,3),(-8.9,5.45,-16.4,3),(-2.6,6.1,-17.4,3),(4.2,6.9,-18,3),(11.3,6.65,-16.35,3),(17.9,5.65,-16.6,3),(24.1,6.1,-17.4,3)]):
    building(x,z,w,4.3,n,2.15+(.12 if i%3==0 else -.08 if i%3==2 else 0),['c9ac9c','e1b9a3','d8c6a4','c8ccbc','dbc3a8','d2ada0'][i%6],['6f8587','6d8490','778b8d','7e8896'][i%4],i)
for i,x in enumerate(range(-43,46,8)):
    z=-27-(i%3)*1.7;hi=base_y+2.05*(4 if i%3 else 5);co=['b1bfbd','b5bdbb','c7bcb7'][i%3]
    slab(x,(base_y+hi)/2,z-2.05,7.2,hi-base_y,4.1,co,bevel=.10)
    slab(x,hi,z-2.05,7.39,.12,4.27,'c8c4b5',bevel=.10)
    roof(x,z+.10,hi+.066,7.45,4.36,1.28,['819299','7e939b','939aa3'][i%3],i+9)
    slab(x+1.57,hi+1.48,z-2.11,.49,.99,.53,co)
    for a in [-2.4,-.8,.8,2.4]:
        for b in [hi-.97,hi-2.95,hi-4.95]:
            slab(x+a,b,z+.025,.67,1.10,.07,'8b9fa3',1)
            slab(x+a,b-.59,z+.085,.87,.095,.17,'c8c9bd')
    count['houses']+=1
# A small corner clock pavilion: scalloped roof lantern, dial and hands, finial and ridge caps.
x,z=-8.2,-26.0;by=3.55
slab(x,by+.68,z,1.72,1.5,1.65,'d1c2a5',bevel=.13)
for y,w in [(by,1.95),(by+1.31,1.81),(by+1.48,1.96)]:slab(x,y,z,w,.14,w,'e7d5b7',bevel=.12)
for radius,zz,co in [(.46,.84,'727d79'),(.386,.87,'e7d5ad')]:beam((x,by+.74,z+zz),(x,by+.74,z+zz+.04),radius,radius,co,24)
beam((x,by+.74,z+.93),(x-.08,by+.97,z+.93),.028,.021,DARK,6);beam((x,by+.74,z+.93),(x+.20,by+.68,z+.93),.026,.020,DARK,6)
for ya,yb,r,s in [(1.53,1.70,1.22,1.02),(1.70,2.18,1.02,.72),(2.18,2.51,.72,.37),(2.51,2.65,.37,.25),(2.65,2.83,.25,.27),(2.83,3.18,.27,.015)]:beam((x,by+ya,z),(x,by+yb,z),r,s,'70888b',16)
# Depth below the atelier window: paved passage, steps, raised planting beds and city lamps.
slab(0,base_y-.19,-19,110,.32,80,'c2beb1',5)
for z,w,h,co in [(-10,1.9,.11,'d8cdb7'),(-11.22,.42,.08,'b5beb6'),(-13.1,2.8,.07,'b8bbb1'),(-15.0,1.1,.12,'ddcfb8')]:
    slab(0,base_y-.035+h*.5,z,90,h,w,co,5)
for i in range(-11,12):
    for z in [-9.10,-11.05,-14.48]:
        slab(i*2.5,base_y+.095,z,2.47,.073,.15,'e2d6c2',bevel=.025)
for i,(x,z,r) in enumerate([(-16,-8.9,1.35),(-9.6,-10.25,1.22),(-4.1,-8.9,1.04),(2.7,-9.75,1.5),(8.7,-10.2,1.36),(16,-9.3,1.4),(22,-10.2,1.5)]):
    slab(x,base_y+.15,z,2.05,.33,1.65,'c0ad94',bevel=.19);slab(x,base_y+.32,z,2.14,.11,1.74,'dfccb0',bevel=.19)
    slab(x,base_y+.394,z,1.73,.06,1.32,'80977f',bevel=.18)
    tree(x,z,base_y+.40,r,3220+i)
for x in [-17.5,-11,-3,5,12.5,20]:
    z=-13.6;y=base_y+.06;beam((x,y,z),(x,y+.28,z),.14,.12,'657774');beam((x,y+.18,z),(x,y+2.85,z),.07,.043,'687774')
    for side in (-1,1):
        beam((x,y+2.52,z),(x+side*.30,y+2.84,z),.031,.027,DARK)
        beam((x+side*.30,y+2.84,z),(x+side*.30,y+3.10,z),.11,.14,'e7cc9d',7,3)
        beam((x+side*.30,y+3.10,z),(x+side*.30,y+3.21,z),.164,.035,DARK,7)
def make_glb(path):
    buf=bytearray(); views=[];acc=[]
    def add(items,fmt,n,kind,code,target,normalized=False,bounds=False):
        while len(buf)%4:buf.append(0)
        off=len(buf);pack=struct.Struct('<'+fmt)
        for d in items:buf.extend(pack.pack(*d))
        views.append(dict(buffer=0,byteOffset=off,byteLength=len(buf)-off,target=target));a=dict(bufferView=len(views)-1,componentType=code,count=len(items),type=kind)
        if normalized:a['normalized']=True
        if bounds:a.update(min=[min(q[j] for q in items) for j in range(n)],max=[max(q[j] for q in items) for j in range(n)])
        acc.append(a);return len(acc)-1
    p=add(v,'3f',3,'VEC3',5126,34962,bounds=True);no=add(norm,'3f',3,'VEC3',5126,34962)
    # Encode palette as linear data as glTF 2.0 specifies; shader restores sRGB on GLES.
    color=[tuple(round(255*(((ch/255+.055)/1.055)**2.4 if ch>10 else ch/255/12.92)) for ch in c[:3])+(255,) for c in col]
    co=add(color,'4B',4,'VEC4',5121,34962,True);tx=add(uv,'2f',2,'VEC2',5126,34962)
    light_uv=add(uv2,'2f',2,'VEC2',5126,34962)
    ic=add([(i,) for i in indices],'I',1,'SCALAR',5125,34963)
    mat=dict(name='Original_palette',doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.88))
    doc=dict(asset=dict(version='2.0',generator='Atelier / build_quartier.py'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(name='Passage_des_Ormes',mesh=0)],meshes=[dict(name='Original_courtyard',primitives=[dict(attributes=dict(POSITION=p,NORMAL=no,COLOR_0=co,TEXCOORD_0=tx,TEXCOORD_1=light_uv),indices=ic,material=0)])],materials=[mat],buffers=[dict(byteLength=len(buf))],bufferViews=views,accessors=acc)
    j=json.dumps(doc,separators=(',',':')).encode('utf8');j+=b' '*(-len(j)%4);buf.extend(b'\0'*(-len(buf)%4));out=struct.pack('<4sII',b'glTF',2,28+len(j)+len(buf))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(buf),b'BIN\0')+buf
    path.write_bytes(out);print(path,len(v),'vertices',len(indices)//3,'triangles',count,len(out),'bytes')
make_glb(Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'project/data/canal/ormes.glb')
