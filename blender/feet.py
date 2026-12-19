import numpy as np,json,struct
from pathlib import Path
import bpy,bmesh,math
from collections import Counter
root=Path(__file__).resolve().parents[1]
d=(root/'project/data/one.glb').read_bytes()
l=struct.unpack_from('<I',d,12)[0];j=json.loads(d[20:20+l]);p=j['meshes'][0]['primitives'][0]
def read(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]
 return np.frombuffer(d, {5126:'f',5123:'H',5125:'I',5121:'B'}[a['componentType']],count=a['count']*dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4)[a['type']],offset=28+l+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1)
A={k:read(i) for k,i in p['attributes'].items()}
V=A['POSITION']*1000
# Blender 4.3.2, millimetres. Positive Z in the GLB faces the camera.
bpy.ops.wm.read_factory_settings(use_empty=True)
F=read(p['indices']).reshape(-1,3)
F=F[(V[F,1].min(1)>=121)&(V[F,1].min(1)<190)]
def point(v):return tuple(v.round(3))
edges=Counter(tuple(sorted((point(V[i]),point(V[k])))) for tri in F for i,k in zip(tri,np.roll(tri,1)))
def xyz(x,y,z):return (x,-z,y)
def loft(rows):
    base=len(verts)
    for i,(z,x,low,high,r) in enumerate(rows):
        for k in range(32):
            a=math.tau*k/32
            t=math.cos(a)
            h=math.sin(a)
            # Medial longitudinal arch and sloping dorsum
            arch=12*math.exp(-((z-21)/38)**2)*max(0,-t+.25) if len(rows)>10 else 0
            y=low+(high-low)*(.5+.5*h)+arch*(.5-.5*h)
            verts.append(xyz(x+r*t,y,z))
            if i:
                u=base+32*i+k
                v=base+32*i+(k+1)%32
                faces.append((u-32,v-32,v,u))
    faces.extend([tuple(range(base,base+32)),tuple(range(len(verts)-32,len(verts)))])
def obj(name):
    m=bpy.data.meshes.new(name)
    m.from_pydata(verts,[],faces)
    o=bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o
    bm=bmesh.new()
    bm.from_mesh(m)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(m)
    bm.free()
    return o
def modify(o,kind,**settings):
    mod=o.modifiers.new(kind,kind)
    for k,v in settings.items():setattr(mod,k,v)
    bpy.ops.object.modifier_apply(modifier=mod.name)

verts,faces=[],[]
loft([(-96,64,27,43,6),(-92,64,11,72,17),(-84,64,4,100,24),
      (-72,64,0,122,30),(-53,64,-1,132,32),(-35,64,0,132,33),
      (-17,65,3,125,34),(-5,66,5,111,34),(10,68,6,89,34),
      (29,70,4,68,37),(53,72,1,54,43),(70,73,-1,47,47),
      (85,73,-1,41,47),(96,71,0,34,45),(107,65,2,29,38),
      (115,58,4,24,29),(121,52,8,20,20)])
# Metatarsal roots, toe centres, tip distances, pad radii, dorsal heights.
toes=[(40,42,155,13.5,28),(63,66,151,10,24),(82,85,143,9.3,22),
      (99,102,131,8.4,20),(109,117,118,7.4,18)]
for x,tip,end,r,h in toes:
    loft([(end+dz,x+(tip-x)*t,lo,h*hi,r*w) for dz,t,lo,hi,w in [
        (-54,0,9,.72,.46),(-42,.2,2,1.08,1.02),(-32,.4,2,1.09,1.01),
        (-24,.55,2,.99,.96),(-18,.7,2,.94,.94),(-12,.83,.3,.92,.95),
        (-7,.95,.1,.89,.96),(-3,1,2,.80,.84),(0,1,7,.61,.34)]])
base=obj("Form")
base.data.remesh_voxel_size=1.25
bpy.ops.object.voxel_remesh()
modify(base,'SMOOTH',factor=.80,iterations=10)
modify(base,'DECIMATE',ratio=.047)
bm=bmesh.new()
bm.from_mesh(base.data)
bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),plane_co=(0,0,92),plane_no=(0,0,1),clear_outer=True)
rim=[e for e in bm.edges if e.is_boundary]
bmesh.ops.dissolve_limit(bm,angle_limit=.065,verts=list({v for e in rim for v in e.verts}),edges=rim,use_dissolve_boundaries=False)
for v in bm.verts:
    v.co.z=max(.5,v.co.z)
bm.to_mesh(base.data)
bm.free()
# Nail plates follow the curved toe surface.
verts,faces=[],[]
bpy.context.view_layer.update()
for _,x,end,r,h in toes:
    start=len(verts)
    for row in range(7):
        for col in range(9):
            u=col/4-1
            t=row/3-1
            xx=x+r*(.55*u-.09)*(1-.12*t*t)
            zz=end-r*(.94-.48*t*(1-.22*u*u))
            hit,co,_,_=base.ray_cast((xx,-zz,60),(0,0,-1))
            assert hit
            verts.append(xyz(xx,co.z+.35+.45*(1-u*u)*(1-t*t),zz))
            if col and row:
                i=len(verts)-1
                faces.append((i-10,i-1,i,i-9))
nails=obj("Nails")
out=[]
for side in [1,-1]:
    bm=bmesh.new()
    bm.from_mesh(base.data)
    if side<0:
        for v in bm.verts:v.co.x*=-1
    upper={}
    loops=[e for e in bm.edges if e.is_boundary]
    for edge,count in edges.items():
        if count!=1 or edge[0][0]*side<0 or edge[0][1]>160:continue
        for pt in edge:
            if pt not in upper:upper[pt]=bm.verts.new(xyz(*pt))
        loops.append(bm.edges.new([upper[k] for k in edge]))
    bmesh.ops.bridge_loops(bm,edges=loops)
    # Fair the transition into the instep while keeping the seam fixed.
    blend=[v for v in bm.verts if not v.is_boundary and v.co.z>64]
    for _ in range(5):
        bmesh.ops.smooth_vert(bm,verts=blend,factor=.48,use_axis_x=True,use_axis_y=True,use_axis_z=True)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bm.calc_volume(signed=True)<0:bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
    assert sum(e.is_boundary for e in bm.edges)==len(upper)
    bm.normal_update()
    bm.verts.index_update()
    m=bpy.data.meshes.new("Foot")
    bm.to_mesh(m)
    body=bpy.data.objects.new("Foot.L" if side>0 else "Foot.R",m)
    bpy.context.collection.objects.link(body)
    for kind,o in enumerate([body,nails]):
        dupe=kind and side<0
        if dupe:
            o=nails.copy()
            o.data=nails.data.copy()
            bpy.context.collection.objects.link(o)
            for v in o.data.vertices:v.co.x*=-1
        if kind and o.data.polygons[0].normal.z<0:o.data.flip_normals()
        for poly in o.data.polygons:poly.use_smooth=True
        o.data.calc_loop_triangles()
        data=[]
        for v in o.data.vertices:
            x,z,y=v.co
            a,c,b=v.normal
            data.append([round(n,5) for n in [x,y,-z,a,b,-c]])
        out.append([side,kind,data,[i for tri in o.data.loop_triangles for i in reversed(tri.vertices)]])
        o.scale=(.001,)*3
    bm.free()
bpy.data.objects.remove(base,do_unlink=True)
for name,color in [('Skin',(.49,.31,.25,1)),('Nail',(.66,.36,.34,1))]:
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=color
    for o in bpy.context.scene.objects:
        if o.name.startswith('Nails')==(name=='Nail'):o.data.materials.append(mat)
(root/'project/data/feet.json').write_text(json.dumps(out,separators=(',',':')))
print('geometry',[(len(a),len(b)//3) for _,_,a,b in out])
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'blender/OneFeet.blend'))
