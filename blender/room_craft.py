"""Original fixed furniture detailing; shapes are authored in metres in the same frame as Starter.
Rebuild: blender -b -t 2 --python blender/room_craft.py . Does not touch Starter.blend/.glb.
Inherited material regions encoded in UV.x. Empty-body slots are never exported."""
from pathlib import Path
src=Path(__file__).resolve().parent/'apartment.py'
exec(compile(src.read_text().split("slot('Floor')")[0], str(src),'exec'))
from math import sin, cos, pi, copysign
from mathutils import Vector
def curved_tube(path,r,col,k=0,facets=7,closed=False):
    # Section rings normal to the curved centerline. No per-segment end caps.
    m=bmesh.new();pts=[xyz(*a) for a in path];N=len(pts);rings=[]
    for i,p in enumerate(pts):
        a=pts[i-1] if i or closed else pts[i]
        b=pts[(i+1)%N] if i+1<N or closed else p
        t=(b-a).normalized(); ax=t.cross(Vector((0,0,1)))
        if ax.length<.05:ax=t.cross(Vector((0,1,0)))
        ax.normalize(); ay=t.cross(ax)
        rings.append([m.verts.new(p+r*(ax*cos(j*2*pi/facets)+ay*sin(j*2*pi/facets))) for j in range(facets)])
    for i in range(N if closed else N-1):
        for j in range(facets):
            f=m.faces.new([rings[i][j],rings[(i+1)%N][j],rings[(i+1)%N][(j+1)%facets],rings[i][(j+1)%facets]]); f.smooth=True
    bmesh.ops.recalc_face_normals(m,faces=list(m.faces));stamp(m,col,k)
def pow1(x,e):return copysign(abs(x)**e,x)
def upholstered(w,d,height,placement,col,pipe,trim=True):
    # Stitched gusset, domed upholstery, slight concavity from foam compression.
    def ring(a,t,z):
        xx=pow1(cos(a),.44)*w*.5*t; yy=pow1(sin(a),.44)*d*.5*t
        zz=height*z
        return placement(xx, yy, zz)
    m=bmesh.new(); last=None
    # Deliberately include adjacent rings at the sewn roll; restrained, smooth contoured profile.
    for rad,z in [(0.005,0),(.78,0),(.94,.05),(.985,.20),(1,.38),(.992,.61),(.957,.78),(.82,.93),(.56,.98),(.28,1.01),(.005,.99)]:
        rr=[m.verts.new(xyz(*ring(i*2*pi/56,rad,z))) for i in range(56)]
        if last:
            for i in range(56):
                f=m.faces.new([last[i],last[(i+1)%56],rr[(i+1)%56],rr[i]]);f.smooth=True
        else:m.faces.new(rr)
        last=rr
    m.faces.new(last);bmesh.ops.recalc_face_normals(m,faces=list(m.faces));stamp(m,col,7)
    if trim:curved_tube([ring(2*pi*i/64,1,.58) for i in range(64)],.0042,pipe,8,6,True)
slot('Joinery')
# Upholstered desk chair with a bent wraparound back, compression dome and sewn welts.
upholstered(.477,.441,.056,lambda x,d,h:(-.267+x,-1.054+d,.495+h+.008*(x/.24)**2),'456363','a29278')
upholstered(.441,.168,.053,lambda x,d,h:(-.267+x,-.842-h+.024*(d/.084)-.032*(x/.221)**2,.814+d+.014*cos(x*6)),'507071','aa987b')
# Front apron, side rails and rounded moulded edge on desk; drawer pull with returns and hardware.
box(-.2,-1.469,.684,1.46,.052,.061,'764d33',.01,1)
for x in [-.91,.51]:box(x,-1.806,.682,.041,.577,.063,'70482f',.008,1)
for x in [.206,.364]:
    rod((x,-1.442,.63),(x,-1.414,.63),.014,'a28655',.012,k=9,n=16)
curved_tube([(.205,-1.414,.63),(.211,-1.397,.63),(.225,-1.390,.63),(.345,-1.390,.63),(.358,-1.398,.63),(.364,-1.414,.63)],.008,'b79560',9,10)
# Recessed-panel frieze below the drawers; framing remains in contact with the existing boards.
box(-.558,-1.436,.693,.565,.010,.014,'a57e57',.003,1)
# Upholstered backrest on existing bed rails, with scalloped crown, tails and 6 channeled panels.
for i in range(6):
    x=-2.975+i*.185; h=.255+.075*(1-((i-2.5)/3)**2)
    upholstered(.186,h,.036,lambda u,v,n,xc=x,hh=h:(xc+u,-1.808+n+.009*cos(u*14),.635+hh*.5+v),'9d9d88','b9ac91',False)
crown=[(-3.09+i*1.16/48,-1.799,.895+.064*max(0,1-((i-24)/24)**2)) for i in range(49)]
curved_tube(crown,.014,'926443',1,10)
# Neatly folded wool throw across foot of the original quilt, with hanging corners and rolled selvedge.
def throw(u,v):
    x=(u-.5)*1.39; over=max(abs(x)-.518,0); dr=over/.177
    # Use exactly the same quilt wave heights to drape over the existing textile.
    ux=(x/1.46+.5); z=-.250+.397*v+.01*sin(8*u+2*v)
    qv=(z+1.29-.036*cos(6*ux))/1.48
    base=.618+.022*sin(ux*19+qv*5)+.018*sin(35*ux-6*qv)+.012*cos(17*qv+ux*13)
    qx=x-copysign(over*.70,x)
    return (-2.51+qx,z,base+.040+.006*cos(v*13+u*10)-.225*dr**1.33)
fabric(64,18,throw,'a28a71',7)
for v in [.045,.084,.90,.94]:
    fabric(64,2,lambda u,t,v=v:(lambda x,d,h:(x,d,h+.0018))(*throw(u,v+t*.016)),'d2bc95',8)
for v in [0,1]:
    curved_tube([throw(i/64,v) for i in range(65)],.005,'8c705b',8,6)
# Loose threads echo the selvedge only at the ends rather than noise over the whole textile.
for j in range(17):
    for u in [0,1]:
        x,z,y=throw(u,(j+.4)/17)
        end=(x+(.01 if u else -.01),z+.005*cos(j*2.2),y-.028-.007*sin(j))
        rod((x,z,y),end,.0017,'bca386',.001,8,5)
# Cabinet fronts: dimensional raised/recessed panel construction, reveal and ogee moulding.
for row in [0,1]:
    for i in range(2):
        x=1.027+i*.61
        center=.459 if not row else 1.944
        z=-1.477 if not row else -1.765
        height=.648 if not row else .584
        col='76887e' if i==0 else '899b8b'
        if row:col='afad90'
        for side in [-1,1]:
            box(x+side*.249,z,center,.044,.019,height,col,.007)
            box(x,z,center+side*(height*.5-.024),.506,.019,.048,col,.007)
            box(x+side*.216,z-.002,center,.014,.014,height-.07,col,.005)
            box(x,z-.002,center+side*(height*.5-.047),.44,.014,.016,col,.005)
        box(x,z-.008,center,.392,.014,height-.137,col,.010)
# Hinges/fasteners furnish plausible scale to the assembled bed and telephone desk.
for x in [-3.07,-1.95]:
    for h in [.31,.402]:
        rod((x,.254,h),(x,.264,h),.011,'8d795e',k=9,n=12)
finish()
out=root/'project/data/atelier_room/joinery.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_tangents=False,export_vertex_color='ACTIVE',export_materials='EXPORT')
