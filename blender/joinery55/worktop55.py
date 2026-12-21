"""Refine exactly the three existing desk/kitchen/prints atlas batches, not a fourth pass.
Rebuild: blender -b -t 1 --python blender/joinery55/worktop55.py; source #54 retained.
New parts have editable individual names. Texture/geometry authored in this project."""
from pathlib import Path
src55=Path(__file__).resolve().parent
r55=src55.parents[1]
src54=r55/'blender/sunset54/model_decor.py'
s54=src54.read_text().split('# Save genuine, editable original source')[0]
s54=s54.replace('xp,dp,hp=-.858,-2.01,2.090','xp,dp,hp=-.807,-2.016,2.029').replace('vinepot(xp,dp,hp,.85,True,True)','vinepot(xp,dp,hp,1.10,True,True)').replace('.147-.076*j','.157-.091*j')
# Each helper shares the same namespace and mutable mesh/batch allocator.
ns={'__file__':str(src54)};exec(compile(s54,str(src54),'exec'),ns);globals().update({k:v for k,v in ns.items() if not k.startswith('__')})
zone('North_Desk_Mementos')
# Studio hand-thrown pot (empty ledge to the left of the ring light). Leaves
# open above the laptop hinge; keep the phone, keyboard and cup unobstructed.
vinepot(.019,-2.042,.771,.78,False);M.save('Studio 55 - Glazed pothos by the ring lamp')
# Pressed metal dome with curled rim, brushed brass fittings and separate opal bulb below.
# New envelope clears the #38 metal core; the original casing/mount/wiring are not removed.
def shade55(profile,col):
 prev=None
 for z,r in profile:
  t=(z-1.122)/.158;cx=-.56-.03*t
  ring=[(cx+r*cos(2*pi*i/24),-1.86+r*sin(2*pi*i/24),z+.0095*cos(2*pi*i/24)) for i in range(24)]
  if prev:
   for i in range(24):
    q=(i+1)%24;a=2*pi*(i+.5)/24; M.face([prev[i],prev[q],ring[q],ring[i]],col,aim=(cos(a),sin(a),.25),smooth=True)
  prev=ring
shade55([(1.121,.109),(1.127,.112),(1.135,.111),(1.153,.108),(1.18,.100),(1.213,.086),(1.242,.071),(1.263,.060),(1.277,.050)],'sage')
shade55([(1.121,.1095),(1.124,.113),(1.128,.1125)],'framegold')
shade55([(1.275,.0505),(1.28,.05),(1.283,.042)],'brass')
line((-.798,-1.917,1.17),(-.798,-1.897,1.17),.025,'bronze',12)
line((-.798,-1.899,1.17),(-.798,-1.891,1.17),.0175,'framegold',12)
line((-.792,-1.885,1.161),(-.578,-1.846,1.259),.0042,'brass',7)
line((-.696,-1.874,.813),(-.776,-1.894,1.142),.004,'brass',7)
M.save('Lighting 55 - Olive spun shade, brass rolled lip, elbow and drawbars')
# Glazed porcelain saucer with a real concave rim (the inherited coffee cup sits in the centre).
def revolve55(x,d,profile,c,n=26):
 for (r1,z1),(r2,z2) in zip(profile,profile[1:]):
  for i in range(n):
   a=2*pi*i/n;b=2*pi*(i+1)/n
   def p(r,z,t):return (x+r*cos(t),d+r*sin(t),z)
   M.face([p(r1,z1,a),p(r1,z1,b),p(r2,z2,b),p(r2,z2,a)],c,aim=(0,0,1),smooth=True)
revolve55(.31,-1.546,[(.050,.777),(.063,.778),(.077,.785),(.080,.783)],'snow')
revolve55(.31,-1.546,[(.072,.7812),(.073,.782)],'framegold')
M.save('Desk 55 - Fine porcelain saucer with a gilt line')
# Larger light cork with genuine granular tooth (mesh is against the board, behind all pins).
card(-.204,-2.1226,1.580,.844,.597,11);M.save('Studio 55 - Mottled natural cork inset')
# Sixth instant photo occupies the last empty patch: no old photo is obscured.
x=.118;d=-2.105;z=1.427;t=-.052
card(x,d,z,.149,.181,'paper',t); card(x,d+.0015,z+.013,.129,.124,5,t)
line((x-.017,d+.004,z+.086),(x-.017,d+.012,z+.082),.010,'framegold',11)
M.save('Desk 55 - Sixth mounted instant print and brass pin')
# True offline visibility projected through original apertures, from the #54 light bake.
# Four depth samples per vertex are stored as colour attributes, not sampled on the GPU.
import struct,zlib,numpy as np
data=(r55/'project/data/sunset54/sun_depth.png').read_bytes()
i=8;buf=b''
while i<len(data):
 length=struct.unpack_from('>I',data,i)[0];tag=data[i+4:i+8];body=data[i+8:i+8+length];i+=length+12
 if tag==b'IHDR': W,H=struct.unpack_from('>II',body)
 if tag==b'IDAT':buf+=body
unfiltered=np.frombuffer(zlib.decompress(buf),dtype=np.uint8).reshape(H,1+W*4)
assert not np.any(unfiltered[:,0]);dep=unfiltered[:,1:].reshape(H,W,4)/255.
for ob in batches['North_Desk_Mementos']:
 me=ob.data
 ca=me.color_attributes.new(name='OfflineIrradiance',type='BYTE_COLOR',domain='CORNER')
 me.color_attributes.active_color=ca
 for poly in me.polygons:
  for li in poly.loop_indices:
   vert=me.vertices[me.loops[li].vertex_index]
   xx,dd,hh=abc(vert.co);normal=vert.normal if poly.use_smooth else poly.normal
   nx,nz,ny=abc(normal); vect=dd+2.43
   u=((xx-.73*vect)+4.54)/5.33;v=((hh+.60*vect)-.60)/1.92
   gx=max(0,min(W-1,int(W*u)));gy=max(0,min(H-1,int(H*v)))
   vis=np.clip((dep[gy,gx]-(vect/6.90)+.0095)/.0075,0,1).mean() if 0<=u<=1 and 0<=v<=1 else 0
   # Two-sided opaque foliage, naturally transmitting some left-window light.
   incidence=max(0.,-.531*nx+.438*ny-.725*nz)
   if 'pothos' in ob.name.lower() or 'peperomia' in ob.name.lower(): incidence=.24+.69*abs(-.531*nx+.438*ny-.725*nz)
   direct=min(1.,vis*incidence)
   lamp=1./(1.+((xx+.56)*2.1)**2+((dd+1.86)*2.35)**2+((hh-1.11)*2.7)**2)
   emissive=1. if 'timeline' in ob.name.lower() else .0
   ca.data[li].color=(direct,.95*lamp,emissive,1.)
# Workbench source intentionally includes the other edit-ready static batches for context.
# The desk laptop's diagonal animated-looking timeline is still an original static
# illustration, not a task button. A contrasting screen benefits low indoor light.
scene=bpy.context.scene
scene.unit_settings.system='METRIC';scene['usage']='Sunset-only three-zone replacement; #54 stays active for original day/evening.'
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=str(src55/'Atelier-55-Workbench.blend'),compress=True)
for nm,members in batches.items():
 if nm!='North_Desk_Mementos':
  for ob in members: bpy.data.objects.remove(ob,do_unlink=True)
  continue
 bpy.ops.object.select_all(action='DESELECT')
 for ob in members:ob.select_set(True)
 bpy.context.view_layer.objects.active=members[0];bpy.ops.object.join();o=bpy.context.view_layer.objects.active;o.name=nm;o.data.name=nm+'_55'
# All UVs refer to the unchanged #54 atlas. Strip the imported duplicate material;
# source master retains it. Runtime uses one shared shader + the existing mapped atlas.
bpy.ops.export_scene.gltf(filepath=str(r55/'project/data/sunset55/desk55.glb'),export_materials='NONE',export_vertex_color='ACTIVE',export_texcoords=True,export_tangents=False,export_animations=False)
for o in bpy.context.scene.objects: print(o.name,len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons))
