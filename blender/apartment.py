"""Blender 4.3.2. Coordinates below are x, depth towards viewer, height in metres."""
import bpy,bmesh,random,math
from math import sin,cos,pi
from mathutils import Vector,Matrix
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=random.Random(71)
wood='96654a'; dark='533e36'; edge='614438'; cream='e2d5b6'; iron='484343'; steel='9d9990'; teal='668378'; white='e9e2ce'; red='a34e37'
# A single surface per upgrade slot. UV.x identifies the material family.
def slot(name):
    global bm,group,paint,tag
    if 'bm' in globals():finish()
    bm=bmesh.new();group=name
    paint=bm.loops.layers.color.new('Color')
    tag=bm.loops.layers.uv.new('UVMap')
def finish():
    mesh=bpy.data.meshes.new(group)
    bm.to_mesh(mesh);bm.free()
    mesh.color_attributes.active_color=mesh.color_attributes['Color']
    obj=bpy.data.objects.new(group,mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
def xyz(x,d,h):return Vector((x,-d,h))
def stamp(m,col,kind):
    c=tuple(int(col[i:i+2],16)/255 for i in (0,2,4))+(1.,)
    mapping={v:bm.verts.new(v.co) for v in m.verts}
    for f in m.faces:
        face=bm.faces.new([mapping[v] for v in f.verts])
        face.smooth=f.smooth
        for l in face.loops:
            l[paint]=c
            l[tag].uv=(kind,0)
    m.free()
def box(x,d,h,w,b,t,col,r=.008,k=0,rot=0,tilt=0):
    m=bmesh.new()
    bmesh.ops.create_cube(m,size=1)
    bmesh.ops.scale(m,vec=(w,b,t),verts=list(m.verts))
    if r:
        bmesh.ops.bevel(m,geom=list(m.edges),offset=min(r,.46*min(w,b,t)),segments=3 if r>.03 else 1,affect='EDGES')
    matx=Matrix.Rotation(rot,3,'Z')@Matrix.Rotation(tilt,3,'X')
    for v in m.verts:v.co=matx@v.co+xyz(x,d,h)
    stamp(m,col,k)
def rod(a,b,r,col,r2=None,k=0,n=12):
    p,q=xyz(*a),xyz(*b)
    m=bmesh.new()
    bmesh.ops.create_cone(m,cap_ends=True,segments=n,radius1=r,radius2=r if r2==None else r2,depth=(q-p).length)
    rot=Vector((0,0,1)).rotation_difference((q-p).normalized())
    for v in m.verts:v.co=rot@v.co+(p+q)/2
    for f in m.faces:f.smooth=len(f.verts)==4
    stamp(m,col,k)
def pot(x,d,h,r,t,col):
    rod((x,d,h),(x,d,h+t),.78*r,col,r)
    rod((x,d,h+t-.015),(x,d,h+t+.008),r*1.06,col)
    rod((x,d,h+t+.008),(x,d,h+t+.012),r*.9,dark)
    for i in range(13):
        a=i*2.4
        v=r*rng.uniform(.6,1.65)
        end=(x+v*cos(a),d+v*sin(a),h+t+r*rng.uniform(1,3))
        rod((x,d,h+t),end,.006,'566638')
        rod((end[0]*.65+x*.35,end[1]*.65+d*.35,end[2]-.06),end,r*.23,rng.choice(['78904f','445c3e','91a658']),.001,n=6)
def fabric(n,m,func,col,k=3):
    grid=bmesh.new()
    vs={}
    for j in range(m+1):
        for i in range(n+1):
            vs[i,j]=grid.verts.new(xyz(*func(i/n,j/m)))
            if i*j:
                f=grid.faces.new([vs[i-1,j-1],vs[i-1,j],vs[i,j],vs[i,j-1]])
                f.smooth=True
    stamp(grid,col,k)
mat=bpy.data.materials.new('Atelier')
mat.use_nodes=True
nodes=mat.node_tree.nodes
node=nodes.new('ShaderNodeVertexColor');node.layer_name='Color'
mat.node_tree.links.new(node.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
mat.use_backface_culling=False
slot('Floor')
box(0,0,-.109,6.79,4.58,.18,'483938',.026)
for j in range(22):
    x=-3.3
    while x<3.29:
        w=min(3.3-x,rng.uniform(.65,1.95))
        box(x+w/2,-2.1+j*.2,-.012,w-.002,.199,.024,rng.choice(['987253','a68160','aa8566','986e4e','926b50']),.002,1)
        x+=w
slot('Walls')
for x,w in [(-2.99,.62),(1.24,4.12)]:
    box(x,-2.26,1.34,w,.12,2.68,'c5b393',.006,2)
box(-1.75,-2.26,.41,1.86,.12,.82,'c5b393',.002,2)
box(-1.75,-2.26,2.55,1.86,.12,.26,'c5b393',.002,2)
for s in [-1,1]:
    box(s*3.36,-.27,1.34,.12,4.1,2.68,'baaa91',.006,2)
    box(s*3.36,1.99,.22,.12,.42,.44,'baaa91',.006,2)
    box(s*3.29,0,.063,.048,4.4,.126,edge,.006,1)
box(0,-2.17,.062,6.58,.055,.124,edge,.006,1)
box(0,-2.26,2.69,6.82,.145,.04,cream)
slot('Window')
box(-1.75,-2.345,1.62,1.86,.02,1.6,'b5d9e4',0,4)
for i in range(9):
    x=-2.57+i*.21;h=rng.uniform(.18,.79)
    box(x,-2.32,.82+h/2,.21,.019,h,'879eac',0,4)
    for j in range(int(h/.1)):
        for a in [-.05,.04]:
            box(x+a,-2.305,.87+.1*j,.037,.009,.051,rng.choice(['62778b','b2c1c2','edd7a9']),0,4)
for x in [-2.65,-2.07,-1.44,-.85]:box(x,-2.22,1.62,.064,.14,1.62,white)
for h in [.84,2.03,2.39]:box(-1.75,-2.22,h,1.84,.15,.064,white)
box(-1.75,-2.13,.81,2,.32,.06,white)
for i in range(12):
    box(-2.3+i*.102,-2.06,.39,.081,.17,.59,'c2b9a7',.03)
for h in [.19,.61]:rod((-2.86,-2.09,h),(-.91,-2.09,h),.022,cream)
rod((-2.91,-2,2.52),(-.59,-2,2.52),.021,edge)
for s in [-1,1]:
    fabric(42,18,lambda u,v:(-1.75+s*(.93+(u-.6)*(.48-.21*sin(pi*v))),-2+.047*sin(31*u+v),2.49-1.86*v+.019*cos(28*u)), 'af7559')
pot(-1.28,-2.07,.84,.104,.145,'bd643e')
slot('Bed')
for x in [-3.04,-1.97]:
    for d in [-1.82,.17]:box(x,d,.205,.072,.07,.41,edge)
for d,h in [(-1.86,.9),(.22,.46)]:
    box(-2.51,d,h*.5+.1,1.21,.08,h-.2,wood,.02,1)
    box(-2.51,d,h,1.26,.105,.045,edge)
box(-2.51,-.82,.31,1.19,2.08,.17,wood,.015,1)
box(-2.51,-.82,.456,1.16,2.01,.205,'ded2b7',.079,3)
box(-2.51,-1.51,.627,.81,.45,.18,'f0e4cd',.088,3,.074,-.1)
def quilt(u,v):
    x=(u-.5)*1.46
    flap=max(abs(x)-.535,0)
    return (-2.51+x-math.copysign(flap*.76,x),-1.29+1.48*v+.036*cos(6*u),.618+.022*sin(u*19+v*5)+.018*sin(35*u-6*v)+.012*cos(17*v+u*13)-1.45*flap+.043*math.exp(-((v-.08)*15)**2))
fabric(48,40,quilt,'688b87')
for v in [.12,.155,.82,.86]:
    fabric(48,2,lambda u,t:(lambda x,d,h:(x,d,h+.002))(*quilt(u,v+t*.014)),'beb79b')
slot('Storage')
box(-2.953,1.20,.98,.62,1.21,1.96,edge,.018,1)
for d in [.91,1.49]:
    box(-2.623,d,1.03,.055,.565,1.81,'886144',.01,1)
    rod((-2.563,d+(.22 if d<1 else -.22),.87),(-2.563,d+(.22 if d<1 else -.22),1.12),.016,'c39a5a')
box(-2.579,1.51,1.20,.014,.43,1.22,'879a9b',.005,5)
box(-2.943,1.20,1.99,.71,1.25,.065,wood,.018,1)
def carton(x,d,h,w):
    box(x,d,h+w*.41,w,w*.87,w*.82,'b48a58',.006,1)
    box(x,d,h+w*.82,w*.14,w*.875,.008,'cfad74',.001)
    box(x,d+w*.437,h+w*.689,.14*w,.007,.26*w,'cfad74')
    box(x-.09,d+w*.44,h+.13,.16,.008,.084,cream)
    for i in range(3):box(x-.1,d+w*.45,h+.115+.015*i,.112-.021*i,.003,.004,dark,0)
carton(-2.94,1.13,2.024,.52)
carton(-2.14,1.68,0,.59)
carton(-2.09,1.63,.484,.44)
carton(-1.58,1.81,0,.42)
slot('Desk')
for x in [-.91,.51]:
    for d in [-2.05,-1.53]:box(x,d,.36,.062,.062,.72,edge,.005,1)
box(-.2,-1.8,.74,1.59,.73,.056,'af815c',.012,1)
box(.285,-1.8,.625,.49,.62,.17,wood,.01,1)
box(.285,-1.474,.63,.44,.032,.13,'b18b64',.005,1)
box(.285,-1.445,.63,.14,.037,.021,iron)
# Worn laptop and keyboard
box(-.22,-1.76,.79,.44,.29,.033,'45454a')
box(-.22,-1.935,.924,.447,.024,.285,'383b40',.012,0,0,-.18)
box(-.22,-1.919,.924,.403,.009,.242,'667b82',.003,4,0,-.18)
for i in range(12):
    for j in range(4):box(-.4+i*.032,-1.85+j*.036,.811,.027,.026,.006,'242731',.002)
box(-.22,-1.658,.809,.135,.063,.005,steel)
for i in range(4):box(.29,-1.84,.79+.045*i,.287,.2,.041,[red,cream,teal,wood][i],.003,0,.05*i)
rod((-.707,-1.89,.768),(-.707,-1.89,.8),.09,teal)
rod((-.707,-1.89,.8),(-.788,-1.91,1.17),.014,iron)
rod((-.788,-1.91,1.17),(-.58,-1.86,1.27),.013,iron)
rod((-.56,-1.86,1.13),(-.59,-1.86,1.28),.104,teal,.04)
rod((-.56,-1.86,1.122),(-.56,-1.86,1.13),.094,'ffdc92',k=6)
for x in [-.47,-.065]:
    for d in [-1.24,-.865]:rod((x,d,0),(-.267+(x+.267)*.85,d,.46),.023,wood)
    rod((x,-.87,.45),(x,-.796,.912),.02,wood)
box(-.267,-1.05,.465,.47,.452,.065,'b99467',.028,1)
box(-.267,-.811,.819,.445,.034,.17,wood,.012,1,0,.13)
# Cork board with faded prints
box(-.204,-2.17,1.58,.902,.051,.66,edge)
box(-.204,-2.137,1.58,.856,.022,.611,'b58b63',.005,1)
for i in range(5):
    x=-.516+i*.151;h=1.65-.205*(i%2)
    box(x,-2.12,h,.162,.008,.21,cream,.002)
    box(x,-2.112,h+.014,.137,.005,.144,[teal,red,'a79287','747280','c79855'][i])
    rod((x,-2.102,h+.093),(x,-2.082,h+.093),.013,red)
# Cup, handle and fraying notebook on the desk
rod((.31,-1.546,.77),(.31,-1.546,.875),.044,'dad2ad',.049,n=20)
rod((.31,-1.546,.876),(.31,-1.546,.878),.041,'513d32',n=20)
for i in range(8):
    def handle(t):return (.355+.034*sin(t),-1.546,.822+.031*cos(t))
    rod(handle(i*pi/8),handle((i+1)*pi/8),.006,cream,n=6)
slot('Entry')
# Worn entrance door on the service wall, in the aisle between kitchen and bath
box(3.265,-.72,1.064,.072,1.096,2.128,edge,.012,1)
box(3.222,-.72,1.03,.043,.955,2.04,'76523f',.005,1)
for h in [.56,1.56]:
    box(3.193,-.72,h,.021,.782,.738,'835c41',.01,1)
box(3.145,-.353,.984,.04,.071,.218,'ac8a53')
rod((3.141,-.35,1),(3.061,-.35,1),.023,iron)
rod((3.061,-.35,1),(3.061,-.49,1),.019,iron)
rod((3.19,-.72,1.63),(3.165,-.72,1.63),.019,iron)
box(2.854,-.715,.014,.585,.947,.024,'594d45',.006,3)
for i in range(10):box(2.62+i*.051,-.715,.028,.021,.84,.003,'736151',0,3)
slot('Kitchen')
for i in range(11):
    for j in range(4):
        box(.80+.172*i,-2.18,1.005+j*.164,.169,.048,.161,rng.choice(['b2b8a4','bac2b0','c8c8ae']),.004)
for i in range(3):
    x=1.027+i*.61
    col=[teal,'809081',cream][i]
    box(x,-1.842,.45,.603,.615,.86,edge)
    box(x,-1.514,.466,.585,.057,.766,col,.011)
    box(x,-1.841,.889,.61,.699,.054,white)
    box(x,-1.455,.778,.23,.045,.023,iron)
    if i<2:
        box(x,-2,1.944,.605,.37,.704,'aa976c',.006,1)
        box(x,-1.794,1.944,.59,.041,.675,'bcc3a7',.006)
        box(x+(.212 if not i else -.212),-1.747,1.774,.023,.05,.18,iron)
box(2.247,-1.478,.462,.48,.024,.412,'3c4145',.025)
box(2.247,-1.459,.463,.394,.01,.339,'555555',.026)
for x in [2.11,2.38]:
    for d in [-2,-1.68]:rod((x,d,.919),(x,d,.939),.114,iron,n=24)
    rod((x,-1.49,.826),(x,-1.436,.826),.036,iron)
rod((2.11,-1.68,.94),(2.11,-1.68,1.087),.111,red,.118,n=24)
rod((2.11,-1.68,1.087),(2.11,-1.68,1.12),.12,steel,.072,n=24)
rod((2.11,-1.68,1.12),(2.11,-1.68,1.15),.026,iron)
for x in [1.977,2.243]:box(x,-1.68,1.065,.082,.04,.032,iron)
def tap(x,d,h):
    rod((x,d,h),(x,d,h+.241),.018,steel,k=5)
    rod((x,d,h+.235),(x,d+.156,h+.235),.018,steel,k=5)
    rod((x,d+.156,h+.235),(x,d+.156,h+.187),.018,steel,k=5)
box(1.06,-1.82,.918,.54,.44,.018,steel)
box(1.06,-1.82,.93,.462,.371,.01,'556365')
tap(1.06,-2.062,.93)
for i in range(3):
    x=1.49+i*.124
    rod((x,-2,.917),(x,-2,1.063),.051,[red,teal,cream][i])
    rod((x,-2,1.063),(x,-2,1.09),.054,wood)
box(2.925,-1.795,.897,.68,.72,1.792,'b8b395',.036)
for h,t in [(.69,1.22),(1.554,.47)]:
    box(2.925,-1.402,h,.681,.118,t,'dfd7b8',.03)
    box(2.672,-1.313,h,.037,.061,.28,iron)
for i in range(4):box(2.84+i*.083,-1.338,1.075-.128*(i%2),.063,.018,.081,[teal,red,white,'c3904b'][i])
slot('Bath')
# Cutaway wet room
box(2.35,1.089,.004,1.884,2.16,.017,iron)
for i in range(8):
    for j in range(9):
        box(1.522+i*.235,.135+j*.24,.015,.231,.236,.017,'979f95' if (i+j)%2 else 'cec8b0',.002)
box(2.369,-.025,1.07,1.86,.103,2.14,'a4aaa1')
for i in range(8):
    for j in range(7):
        box(1.566+i*.226,.034,.137+j*.23,.221,.031,.226,'b4ccbf' if j!=5 else teal,.003)
box(1.423,.51,.65,.088,1.17,1.3,'adab96')
box(1.423,1.968,.44,.088,.46,.88,'adab96')
for x,w in [(2.528,.088),(3.211,.078)]:
    box(x,1.046,.293,w,1.667,.554,white,.036)
for d in [.25,1.846]:box(2.87,d,.293,.677,.094,.554,white,.041)
box(2.87,1.046,.145,.686,1.62,.24,'b6c2b8',.068)
rod((2.89,.097,.6),(2.89,.097,1.896),.015,steel,k=5)
rod((2.89,.097,1.896),(2.89,.295,1.896),.016,steel,k=5)
rod((2.89,.295,1.83),(2.89,.295,1.9),.085,steel,.032,k=5)
rod((2.509,.062,1.989),(2.509,1.92,1.989),.013,steel)
fabric(36,16,lambda u,v:(2.51+.052*cos(u*31),.1+u*(.48+.16*v),1.96-v*1.66),'7faaa4')
box(1.966,.347,.49,.66,.465,.913,'817157',.02,1)
box(1.966,.35,.958,.715,.512,.163,'dfdace',.061)
box(1.966,.35,1.043,.55,.359,.018,'8eaca9')
tap(1.96,.118,1.048)
box(1.966,.073,1.59,.647,.051,.76,edge)
box(1.966,.11,1.59,.601,.03,.713,'90a8b0',.01,5)
rod((1.977,1.657,.024),(1.977,1.657,.384),.145,white,.213,n=24)
box(1.977,1.869,.591,.42,.235,.616,white,.05)
box(1.977,1.571,.415,.45,.59,.099,white,.049)
box(1.977,1.547,.463,.401,.48,.053,'c4c0ad',.026)
for x,h,col in [(2.128,.14,teal),(2.214,.191,'b79572')]:
    rod((x,.228,1.04),(x,.228,1.04+h),.039,col,.032)
    rod((x,.228,1.04+h),(x,.228,1.074+h),.021,cream)
# Scratches, loose plaster and a visible repair under the window
slot('Wear')
for x,h,extent in [(-3.13,1.9,.128),(-.624,2.15,.091),(.538,1.33,.088),(.12,2.47,.07),(-1.5,.702,.129)]:
    for i in range(26):
        size=extent*rng.uniform(.05,.46)
        box(x+rng.gauss(0,.04),-2.192+i*.00021,h+rng.gauss(0,.055),size,.003,size*1.39,rng.choice(['958570','a49480','d2c6ac']),0)
for x,h in [(-2.97,2.68),(.654,2.68),(-.747,1.77)]:
    for i in range(9):
        tx=x+rng.uniform(-.047,.037)
        th=h-rng.uniform(.024,.069)
        rod((x,-2.196,h),(tx,-2.196,th),.004,'726450',n=4)
        x,h=tx,th
slot('Rug')
box(-.431,.662,.008,2.42,1.56,.017,'904c3e',.006,3)
for width,depth,c in [(2.33,1.46,'be9468'),(2.23,1.36,'6b4d44'),(2.13,1.26,'b38969'),(2.07,1.20,'914e42')]:
    box(-.431,.662,.018+(2.4-width)*.018,width,depth,.002,c,0,3)
for i in range(7):
    for j in range(3):
        x=-1.28+i*.284;d=.314+j*.356
        box(x,d,.026,.156,.156,.001,'b28360',0,3,pi/4)
        box(x,d,.027,.102,.102,.001,'765249',0,3,pi/4)
for s in [-1,1]:
    for i in range(44):box(-.431+s*1.236,-.081+i*.034,.008,.072,.009,.007,cream,0)
finish()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'blender/Starter.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'project/data/starter.glb'),export_tangents=False,export_vertex_color='ACTIVE',export_materials='EXPORT')
