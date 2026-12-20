"""Atelier: Alcove study, #38. Original mesh design, dimensions in metres.
Rebuild: blender -b -t 2 --python blender/room_atelier38.py
Inputs apartment.py (existing lamp/laptop/stationery) and room_craft.py (existing joinery).
Writes one GLB with 5 draw batches and prints its mesh census. No geometry, PBR scans, or
material from any reference videogame is copied. Object picking stays in starter.glb.
"""
from pathlib import Path
from math import exp, copysign
import json
D=Path(__file__).resolve().parent
sa=(D/'apartment.py').read_text()
sb=(D/'room_craft.py').read_text()
exec(compile(sa.split("slot('Floor')")[0],str(D/'apartment.py'),'exec'))
exec(compile(sb[sb.index('def curved_tube'):sb.index("slot('Joinery')")],str(D/'room_craft.py'),'exec'))
def clamp(t,lo=0.,hi=1.):return max(lo,min(hi,t))
def sm(t):
    t=clamp(t);return t*t*(3-2*t)
def blend(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def sign(v):return 1 if v>=0 else -1

# Bidirectional panelled textile surfaces. Both layers share topology, every bound is
# bridged (a sewn envelope, not a view-dependent one-sided normal displacement).
def envelope(nx,ny,fn,colors):
    m=bmesh.new();grid={}
    for side in (1,-1):
        for j in range(ny+1):
            for i in range(nx+1):
                grid[i,j,side]=m.verts.new(xyz(*fn(2*i/nx-1,j/ny,side)))
    # All use a single cloth, save a modest color gradient towards real side hems.
    for j in range(ny):
        for i in range(nx):
            for s in (1,-1):
                ring=[grid[i,j,s],grid[i,j+1,s],grid[i+1,j+1,s],grid[i+1,j,s]]
                f=m.faces.new(ring if s>0 else ring[::-1]);f.smooth=True
    rim=[(i,0) for i in range(nx)]+[(nx,j) for j in range(ny)]+[(i,ny) for i in range(nx,0,-1)]+[(0,j) for j in range(ny,0,-1)]
    for j,(x,y) in enumerate(rim):
        u,v=rim[(j+1)%len(rim)];f=m.faces.new([grid[x,y,-1],grid[u,v,-1],grid[u,v,1],grid[x,y,1]]);f.smooth=True
    bmesh.ops.recalc_face_normals(m,faces=list(m.faces));stamp(m,colors,7)

# Multi-section edge profiles. Curve radius is in plan, not faked by flat 45° strips.
def rim_xy(w,d,r,n=7):
    out=[]; r=min(r,w/2-.0005,d/2-.0005)
    for dx,dy,a in [(1,1,0),(-1,1,pi*.5),(-1,-1,pi),(1,-1,1.5*pi)]:
        for i in range(n+1):
            th=a+i*pi*.5/n
            out.append((dx*(w/2-r)+r*cos(th),dy*(d/2-r)+r*sin(th)))
    return out
def slab(x,z,y,w,d,rad,sections,col,k=1):
    m=bmesh.new(); rings=[]
    for inset,h in sections:
        rings.append([m.verts.new(xyz(x+xx,z+zz,y+h)) for xx,zz in rim_xy(w-2*inset,d-2*inset,max(.002,rad-inset))])
    for a,b in zip(rings[:-1],rings[1:]):
        for i in range(len(a)):
            f=m.faces.new([a[i-1],a[i],b[i],b[i-1]]);f.smooth=True
    m.faces.new(rings[0][::-1]);m.faces.new(rings[-1]);bmesh.ops.recalc_face_normals(m,faces=list(m.faces));stamp(m,col,k)
def tapered_leg(x,z,base_x,base_z,height,co):
    # Turned endcaps and ferrule, slighter flare under apron.
    rings=[(.018,.023),(.035,.026),(.052,.027),(.12,.023),(height-.12,.029),(height-.085,.035),(height-.075,.031),(height-.06,.034),(height-.008,.035)]
    def P(h):return (x+(base_x-x)*h/height,z+(base_z-z)*h/height,h)
    for (y,r),(yy,rr) in zip(rings,rings[1:]):rod(P(y),P(yy),r,co,rr,1,12)
    rod(P(.0008),P(.023),.022,'986d48',.024,9,12)
def tube2(path,r,col,k=8,n=6):curved_tube(path,r,col,k,n)
def gridtube(fn,n,r,col,k=8):
    tube2([fn(i/n) for i in range(n+1)],r,col,k)

slot('AlcoveBed')
# Solid turned frame in the old click/route footprint.
for x in (-3.035,-1.985):
 for z in (-1.775,.152):tapered_leg(x,z,x+.007*(x+2.51),z,.364,'745442')
for x in (-3.075,-1.945):
    slab(x,-.813,.332,.080,2.085,.034,[(.012,-.085),(0,-.069),(0,.042),(.005,.061),(.016,.067)],'876348')
    slab(x,-.813,.289,.087,2.086,.034,[(.006,-.014),(0,-.009),(0,.008),(.006,.012)],'b78e66')
slab(-2.51,.195,.334,1.205,.097,.043,[(.012,-.085),(0,-.064),(0,.065),(.009,.076)],'936e52')
slab(-2.51,-.82,.424,1.162,2.02,.135,[(.030,-.036),(0,-.012),(0,.059),(.012,.081),(.042,.09)],'cfbca3',7)
# Exposed fitted sheet around the mattress, with a rolled cord and rounded edge.
slab(-2.51,-.82,.5,1.164,2.018,.128,[(.014,-.049),(0,-.032),(0,.030),(.018,.052),(.054,.066)],'c9c8ad',7)
for hh,co in [(.477,'aba58c'),(.542,'e1d5b8')]:
 curved_tube([(-2.51+x,-.82+z,hh) for x,z in rim_xy(1.164,2.018,.132,8)],.004,co,8,6,True)
# Steam-bent timber surround with an upholstered, scalloped channel headboard.
head_x=-2.51
def crest(u):return .900+.084*(1.-u*u)+.014*cos(u*4.6)
def outline_board(width,depth,y_min,front_z,thick,col):
    m=bmesh.new();rr=[]
    for z in (front_z-thick,front_z):
        ring=[]
        for i in range(49):
            u=-1.+2*i/48;ring.append(m.verts.new(xyz(head_x+width*.5*u,z,crest(u)-depth)))
        ring += [m.verts.new(xyz(head_x+width*.5,z,y_min)),m.verts.new(xyz(head_x-width*.5,z,y_min))]
        rr.append(ring)
    for i in range(len(rr[0])):
        f=m.faces.new([rr[0][i-1],rr[0][i],rr[1][i],rr[1][i-1]])
    m.faces.new(rr[0]);m.faces.new(rr[1]);bmesh.ops.recalc_face_normals(m,faces=list(m.faces));stamp(m,col,1)
outline_board(1.215,0,.17,-1.819,.073,'886145')
gridtube(lambda t:(head_x+(t-.5)*1.22,-1.808,crest(t*2-1)),56,.016,'b28a63',1)
for i in range(8):
    w=.142;x=head_x+(i-3.5)*w;high=crest((i-3.5)/4)-.028
    hh=high-.516
    upholstered(w+.002,hh,.034,lambda a,b,c,xx=x,hh=hh:(xx+a,-1.803+c-.018*(a/.072)**2,.515+hh*.5+b),'a4aa94','a8ab91',False)

def cushion(xc,zc,yc,w,d,loft,yaw,tilt,fabric_col,cord_col,seed):
    # A two-sided, softly crowned pillow. Compressed draw wrinkles propagate from
    # actual pinched corners and peter out on the central cotton, breaking symmetry.
    def model(u,v,s):
        v=v*2-1
        xx=(w/2)*u*(1.-.045*v*v);zz=(d/2)*v*(1.-.073*abs(u)**3)
        # near rectangular pillowcase shape; tips pulled slightly towards a double hem
        e=(1.-abs(u)**2.6)*(1.-abs(v)**2.5);puff=clamp(e)**.62
        rr=max(abs(u),abs(v))
        wrinkles=0.
        for i in (-1,1):
            wrinkles+=.009*sin(17*v+i*3+seed+4*u)*exp(-((u-i*.76)/.19)**2)*exp(-((v-i*.49)/.67)**2)
            wrinkles+=.006*sin(18*u+seed+i*3*v)*exp(-((v-i*.79)/.14)**2)
        # Edge corner ears lift rather than ending as a hard cuboid.
        hh=yc-.013*v+.013*(abs(u)*abs(v))**4 + (loft*.76*puff+.0035 if s>0 else -loft*.45*puff-.0035)
        hh+=wrinkles+(v*d/2)*sin(tilt)
        return (xc+xx*cos(yaw)-zz*sin(yaw),zc+xx*sin(yaw)+zz*cos(yaw),hh)
    envelope(30,20,model,fabric_col)
    path=[model(-1+2*i/30,0,1) for i in range(30)]+[model(1,j/20,1) for j in range(20)]+[model(1-2*i/30,1,1) for i in range(30)]+[model(-1,1-j/20,1) for j in range(20)]
    curved_tube(path,.0038,cord_col,8,6,True)
    # Tailored side cuff with a second embossed seam on the sleeping pillow.
    for u in (.76,.795):gridtube(lambda t,u=u:(lambda a,b,c:(a,b,c+.0009))(*model(u,t,1)),20,.0017,cord_col)
cushion(-2.53,-1.592,.674,.938,.413,.171,-.045,-.39,'ded8c0','c4b9a1',2.6)
# One smaller down pillow, deliberately off centre and supported by the large one.
cushion(-2.667,-1.438,.704,.498,.323,.157,.13,-.28,'a2afa0','98a394',1.2)

def duvet(u,v,s,cover=0.):
    # One unbroken lofted envelope with independently shaped tuck, wings and end drop.
    # Side and foot projections approach a rounded fold at the mattress edge.
    a=abs(u); side=sm((a-.76)/.24); foot=sm((v-.84)/.16)
    x=sign(u)*(.77*min(a,.77)+.054*sin(.5*pi*clamp((a-.77)/.23))+.006*clamp((a-.77)/.23))
    z=-1.329+1.854*min(v,.835)+.084*sin(.5*pi*clamp((v-.835)/.165)) + .024*cos(3.6*u+1.3)*(1.-.7*foot)+.017*sin(6.3*u+1.3)*(1.-sm(v/.22))
    x+=.013*sin(9.5*v+1.8*u)*side+.016*sin(2.7*u+1.5)*foot
    # Directional tension from tucked corners and slightly lifted central fold, not periodic noise.
    folds=0.
    for center,slope,curve,amt,width in [(-.64,.38,-.15,.028,.12),(-.3,-.22,.18,.027,.13),(.14,.26,-.18,.035,.14),(.49,-.18,.24,.026,.10),(.78,-.21,-.13,.019,.08)]:
        delta=u-(center+slope*(v-.4)+curve*sin(pi*v))
        folds+=amt*(exp(-(delta/width)**2)-.43*exp(-((delta-width*1.25)/(width*.82))**2))*(.67+.33*cos((v+center)*3.9))
    loft=.043*(1-u*u)*(.7+.3*sin(pi*v))+.018*cos(3.7*u+2.6*v)
    zf=v*5.7+.24*u+.1*sin(3.6*u)
    uf=(u+1)*2.75+.12*sin(3.4*v)
    # Six generous stitched panels; continuous low relief over down filling.
    sewn=(1.-exp(-(sin(pi*uf)/.29)**2))*(1.-exp(-(sin(pi*zf)/.28)**2))
    elev=.593+loft+folds +  .013*(sewn*(1.-cover)+cover) +.014*exp(-((v-.125)/.081)**2)-.241*side-.175*foot+.128*side*foot
    elev+=.008*sin(18*v+u)*side +.012*sin(9.2*u+.9)*foot
    # Thickness keeps the duvet out of the fitted sheet except where truly tucked.
    elev+=.01 if s>0 else -.012
    return (-2.51+x,z,elev)
envelope(72,58,duvet,'688e89')
for u in (-1,1):gridtube(lambda t,u=u:duvet(u,t,1),64,.0044,'507671')
for v in (0,1):gridtube(lambda t,v=v:duvet(-1+2*t,v,1),72,.0044,'587c76')
# Folded back cotton sheet/cuff with real thickness, bias binding, and a cavetto lip.
def cuff(u,v,s):
    wi=.155+.039*cos(2.3*u+.5)+.019*sin(4*u)
    p=duvet(u,.011+wi*v,1,.80)
    bulge=.009+.046*exp(-((v-.12)/.23)**2)+.018*exp(-((v-.91)/.17)**2)
    return (p[0],p[1]-.026*(1-v),p[2]+bulge+(.0033 if s>0 else -.0033))
envelope(64,12,cuff,'d8d2b8')
for v in (.84,.95,1.):
 gridtube(lambda t,v=v:(lambda x,d,h:(x,d,h+.0012))(*cuff(2*t-1,v,1)),64,.0022 if v<1 else .0038,'b1ae95')
# Thrown wool runner, undulating across the lower third rather than perfectly aligned.
def runner(u,v,s):
    vv=.628+.183*v+.016*u+.013*sin(u*4.4)+.009*sin(6.2*u+2*v)
    x,z,y=duvet(u,vv,1,.92)
    y+=.018+.014*cos(5.1*u+2.4*v)*sin(pi*v)**2+.018*exp(-((v-.17-.1*sin(3*u))/.16)**2)
    return x+.006*u,z,y+(.004 if s>0 else -.004)
envelope(64,14,runner,'ae7968')
for v in (.06,.12,.86,.92):
 fabric(64,2,lambda t,k,v=v:(lambda x,d,h:(x,d,h+.0015))(*runner(2*t-1,v+.016*k,1)),'d8b997',8)
for v in (0,1):gridtube(lambda t,v=v:runner(2*t-1,v,1),64,.0043,'906b59')
# Short, paired fringes only on visible outer ends of the runner; taper away from camera.
for s in (-1,1):
 for j in range(20):
    x,z,h=runner(s,(j+.5)/20,1);length=.022+.011*(.5+.5*sin(5*j))
    tube2([(x,z,h),(x+s*.004,z+.002,h-.008),(x+s*.006,z+.005*cos(j*2),h-length)],.0019,'c4a48a',8,5)

slot('WriterDesk')
for x in (-.91,.51):
 for z in (-2.05,-1.53):tapered_leg(x,z,x+(x+.2)*-.023,z+(.012 if z> -1.8 else -.012),.708,'735440')
# Flat work surface retained at .768 m, but double convex radius and bent thin apron.
slab(-.2,-1.80,.74,1.59,.73,.084,[(.012,-.031),(.004,-.028),(0,-.019),(0,.011),(.003,.019),(.012,.026),(.021,.028)],'ae8768')
slab(-.2,-1.80,.721,1.59,.73,.084,[(.004,-.006),(0,-.003),(0,.002),(.002,.005)],'c39c77')
slab(-.2,-1.80,.677,1.49,.648,.051,[(.010,-.023),(0,-.018),(0,.024),(.006,.031)],'795842')
slab(.285,-1.80,.62,.49,.615,.042,[(.012,-.068),(0,-.052),(0,.055),(.009,.064)],'7a5944')
# Front drawer with recessed central field + floating handle and brass backplates.
slab(.285,-1.49,.624,.476,.067,.023,[(.012,-.064),(.003,-.057),(0,-.051),(0,.050),(.009,.062)],'a78060')
for x in (.214,.356):
 rod((x,-1.455,.624),(x,-1.438,.624),.015,'aa8355',.012,9,16)
tube2([(.214,-1.443,.624),(.214,-1.423,.624),(.221,-1.411,.624),(.237,-1.406,.624),(.334,-1.406,.624),(.35,-1.411,.624),(.356,-1.423,.624),(.356,-1.443,.624)],.0074,'c0a076',9,8)
# Preserve laptop, keyboard, lamp, phone-board/cup & other material IDs from #37 exactly.
exec(compile(sa[sa.index('# Worn laptop'):sa.index('for x in [-.47,-.065]')],str(D/'apartment.py'),'exec'))
exec(compile(sa[sa.index('# Cork board'):sa.index("slot('Entry')")],str(D/'apartment.py'),'exec'))
# Danish-style bentwood chair: tapered feet, steam-bent rails, dimensional saddle,
# a single continuous curved crest with a gently compressed matching back cushion.
for x in (-.478,-.056):
 for z in (-1.248,-.862):
    top=(-.267+(x+.267)*.82,z+(-1.055-z)*.13,.466)
    tube2([(x,z,.018),(x-(x+.267)*.03,z,.092),blend((x,z,.05),top,.65),top],.022,'806043',1,9)
    rod((x,z,.002),(x,z,.021),.019,'b68f61',.022,9,10)
for s in (-1,1):
 xx=-.267+s*.188
 tube2([(xx,-.885,.390),(xx,-.876,.526),(xx+s*.007,-.855,.628),(xx+s*.018,-.819,.747),(xx+s*.016,-.795,.886)],.019,'886648',1,10)
slab(-.267,-1.053,.461,.471,.442,.085,[(.022,-.031),(.003,-.020),(0,0),(.007,.013)],'987653')
upholstered(.464,.438,.067,lambda x,d,h:(-.267+x,-1.054+d,.473+h+.009*(x/.232)**2-.004*cos(d*9)),'526f6b','aea48a')
upholstered(.456,.207,.043,lambda x,d,h:(-.267+x,-.793-h+.022*d/.103-.058*(x/.228)**2,.802+d+.023*(x/.22)**2),'8a6a4c','b0926e',False)
upholstered(.435,.185,.036,lambda x,d,h:(-.267+x,-.837-h+.020*d/.093-.058*(x/.218)**2,.805+d+.020*(x/.21)**2),'628078','b2aa90',True)
# Subtle lumbar button depressions via small contrast, centred in cushions.
for x in (-.355,-.179):rod((x,-.882,.81),(x,-.880,.81),.007,'8c9883',.005,8,12)

slot('FittedJoinery')
# Preserve #37's eased, raised panel upper and lower doors.
exec(compile(sb[sb.index('# Cabinet fronts:'):sb.index('# Hinges/fasteners')],str(D/'room_craft.py'),'exec'))
# Rolled cherrystone counter lip covers the formerly abrupt ends in silhouette.
slab(1.64,-1.835,.888,1.838,.708,.039,[(.010,-.025),(.003,-.023),(0,-.012),(0,.014),(.006,.024),(.012,.027)],'d4cbb1',0)
for i in range(2):
    x=1.027+i*.61
    xx=x+(.212 if not i else -.212)
    for h in (1.718,1.819):rod((xx,-1.761,h),(xx,-1.728,h),.009,'84715b',.008,9,12)
    tube2([(xx,-1.734,1.717),(xx,-1.717,1.721),(xx,-1.713,1.737),(xx,-1.713,1.801),(xx,-1.717,1.817),(xx,-1.734,1.823)],.0068,'a98c69',9,8)
# Wardrobe cornice and gently rebated door skins are a separate body, parented
# under the original Storage MeshInstance at runtime to follow existing cutaway.
slot('ArmoireTrim')
slab(-2.95,1.2,1.99,.716,1.26,.055,[(.012,-.037),(.003,-.026),(0,-.015),(0,.012),(.005,.023),(.016,.03)],'997550')
for z in (.91,1.49):
 for h in (.241,1.825):
    box(-2.591,z,h,.024,.523,.057,'a87e55',.01,1)
 for d in (z-.232,z+.232):
    box(-2.591,d,1.033,.024,.042,1.548,'9c774f',.01,1)
slot('WindowDressing')
# Rebuild ONLY room-side dressing. The exact original opening, historic glass
# face/ID4, pale rails and sill are retained for the optical city portal.
old_window=sa[sa.index("slot('Window')")+len("slot('Window')"):sa.index('for i in range(12):\n    box(-2.3')]
exec(compile(old_window,str(D/'apartment.py'),'exec'))
for h in [.19,.61]:rod((-2.86,-2.09,h),(-.91,-2.09,h),.022,'b3b0a0',k=0,n=16)
for i in range(12):
    x=-2.300+i*.102
    # Each cast-enamel section has a hollow slot between the two front columns,
    # collars on the manifold and curved-in feet/shoulders, not a white brick.
    for dx in (-.021,.021):
        slab(x+dx,-2.046,.388,.044,.133,.021,
          [(.012,-.301),(.005,-.285),(0,-.254),(.002,-.215),(.006,-.144),(.006,.153),(.002,.224),(0,.258),(.006,.283),(.013,.294)],
          'bab9a9',0)
    for h in (.153,.639):
        rod((x-.040,-2.049,h),(x+.040,-2.049,h),.055,'c2c0ae',k=0,n=16)
rod((-1.095,-2.08,.61),(-.98,-2.08,.61),.031,'938972',k=9)
rod((-.98,-2.08,.61),(-.98,-2.08,.697),.016,'9b997e',k=9)
rod((-.98,-2.08,.69),(-.98,-2.08,.709),.032,'d2caba',k=0)
rod((-2.91,-2,2.52),(-.59,-2,2.52),.016,'6f5c4d',k=1,n=16)
for x in (-2.914,-.587):
    rod((x-.016,-2,2.52),(x+.016,-2,2.52),.028,'ae9070',.022,9,14)
def drape(u,v,sg):
    pinch=exp(-((v-.55)/.19)**2)
    # Pinch near the woven tie, then regain fullness below. Phases converge into
    # the waist and open towards an independently undulating, bias-cut lower hem.
    width=.465-.206*pinch+.044*v
    h=2.491-1.817*v-.031*v*cos(7*pi*u+.32)+.009*(v**2)*sin(15*u+.6*sg)
    x=-1.75+sg*(.948+(u-.55)*width+.043*pinch+.010*sin(pi*v+u*5))
    waves=sin(7.2*pi*u+.42*sin(2*pi*v+u*6.))+.20*sin(13.6*pi*u+.8*v)
    z=-2.002+.034*waves*(1.+.42*v-.40*pinch)+.045*sin(pi*v)-.006*cos(6*u)
    return x,z,h
for side in (-1,1):
    fabric(56,32,lambda u,v: drape(u,v,side),'b78368',7)
    for v in (.948,.969):
        fabric(56,2,lambda u,t,v=v:(lambda x,d,h:(x,d+.0016,h))(*drape(u,v+.009*t,side)),'c6a485',8)
    for u in (0.,1.):
        gridtube(lambda t,u=u:drape(u,t,side),36,.0022,'b89b7b')
    # Short gathers really rest on a copper rail.
    for i in range(7):
        x,_,_=drape(.065+i*.144,0,side)
        path=[(x,-2+.023*cos(t*pi/12),2.517+.027*sin(t*pi/12)) for t in range(24)]
        curved_tube(path,.0035,'ab8971',9,6,True)
    def tie(t):
        x,z,h=drape(t,.55,side)
        return (x,-1.916+.017*cos(2*pi*t),h-.022*sin(pi*t))
    gridtube(tie,24,.005,'bc976f',8)
    x,z,h=tie(.88)
    tube2([(x,z,h),(x+.017*side,z+.018,h-.06),(x+.014*side,z+.012,h-.124)],.003,'a48158',8)
    rod((x+.014*side,z+.012,h-.123),(x+.014*side,z+.012,h-.168),.005,'c0a07c',.010,8,10)

# Studio-made domestic pothos. Cupped heart leaves with raised centre crease,
# relaxed terminal curl, and different dimensions/poses; no cone stand-ins.
px,pz=-1.28,-2.064
for a,b,r,rr,co in [(.842,.852,.060,.073,'91705e'),(.852,.878,.073,.079,'ad8770'),(.878,.966,.079,.099,'bb8b71'),(.966,.978,.099,.105,'b18570'),(.978,.991,.105,.103,'c7a189'),(.991,.995,.103,.094,'bd947b')]:
    rod((px,pz,a),(px,pz,b),r,co,rr,0,32)
rod((px,pz,.991),(px,pz,.994),.091,'725e4c',.093,0,28)
def leaf(x,z,h,angle,length,width,rise,droop,hue,seed):
    direction=(cos(angle),sin(angle));side=(-direction[1],direction[0])
    def pos(u,v):
        # v=root to tip, u=-1..1. A shallow basal cleft separates the two lobes.
        shape=sin(pi*v)**.78*(1.+.46*exp(-((v-.26)/.21)**2)) if 0<v<1 else .007
        off=width*u*shape
        along=length*v - .015*abs(u)*exp(-((v-.15)/.13)**2) +.008*sin(pi*v*1.5)*u
        return (x+direction[0]*along+side[0]*off,z+direction[1]*along+side[1]*off,
                h+rise*v-droop*v*v+.021*sin(pi*v)+.012*(1-abs(u))*shape+.005*sin(6*v+seed)*u*shape)
    fabric(6,12,lambda u,v:pos(2*u-1,v),hue,0)
    gridtube(lambda v:(lambda xx,zz,hh:(xx,zz,hh+.0007))(*pos(0.,v)),12,.0012,'819379',0)
pal=['657e68','778b65','5c7866','798663','687e65','859273']
for ii in range(20):
    a=ii*2.39996+.08*sin(ii);b=(ii%4)/3;upright=ii>=14
    radius=(.04+.095*b)*(.49 if upright else 1)
    base=(px+cos(a)*.028,pz+sin(a)*.028,.993)
    end=(px+cos(a)*radius,pz+sin(a)*radius,1.085+.088*(1-b)+(.074 if upright else 0))
    mid=blend(base,end,.62);mid=(mid[0],mid[1],mid[2]+.021)
    tube2([base,mid,end],.0029 if upright else .0036,'7c8860',0,6)
    leaf(*end,a+.23*sin(2.5*ii),.093+.035*b,.031+.009*b,.067 if upright else .025,.049 if upright else .09,pal[ii%len(pal)],ii*1.4)

finish()
out=root/'project/data/atelier_room/alcove38.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_tangents=False,export_vertex_color='ACTIVE',export_materials='EXPORT')
print('ATELIER ROOM MESHES:',[(o.name,len(o.data.vertices),len(o.data.polygons)) for o in bpy.context.scene.objects])
