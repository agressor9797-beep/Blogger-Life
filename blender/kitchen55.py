"""One-surface kitchen refinement for the #55 sunset; preserves all fixture bounds.
Uses the original Blender sources for countertop, ranges, taps, tiles and bottles.
Outputs an editable blend and a vertex-colored, shadow-ready GLB."""
from pathlib import Path
import bpy
root=Path(__file__).absolute().parents[1]
src=(root/'blender/apartment.py').read_text()
exec(compile(src.split("slot('Floor')",1)[0],"original material and Blender mesh helpers","exec"))
part=src.split("slot('Kitchen')",1)[1].split("slot('Bath')",1)[0]
old_fronts=part.split('for i in range(3):',1)[1].split('box(2.247,-1.478',1)[0]
slot('KitchenJoinery55')
exec(compile(part.split('for i in range(3):',1)[0],"original ceramic backing","exec"))

def panel(x,d,y,w,h,body,rail,inset,side):
    # Recessed center sits a few millimetres behind the beveled rails.
    # All parts share a single indexed Godot surface and keep the old envelope.
    box(x,d-.018,y,w,.044,h,body,.010)
    frame=.044 if h>.6 else .041
    # One continuous lightweight molding instead of four intersecting solids.
    molding=bmesh.new()
    rings=[]
    for inset_m,depth in ((-.001,d-.008),(.004,d+.018),(frame-.008,d+.018),(frame,d-.008)):
        ring=[molding.verts.new(xyz(x+sx*(w*.5-inset_m),depth,y+sy*(h*.5-inset_m)))
              for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1))]
        rings.append(ring)
    for section in range(len(rings)):
        a,b=rings[section],rings[(section+1)%len(rings)]
        for t in range(4):
            q=(t+1)%4
            molding.faces.new((a[t],a[q],b[q],b[t]))
    bmesh.ops.recalc_face_normals(molding,faces=list(molding.faces))
    stamp(molding,rail,0)
    box(x,d-.005,y,w-2*frame-.010,.015,h-2*frame-.010,inset,.007)
    if side:
        gx=x+side*(w*.5-.088)
        pairs=[(gx,y-.176),(gx,y-.020)]
    else:
        pairs=[(x-.085,y+h*.5-.096),(x+.085,y+h*.5-.096)]
    for xx,yy in pairs:
        rod((xx,d+.016,yy),(xx,d+.032,yy),.012,'675045',k=5,n=8)
    rod((pairs[0][0],d+.039,pairs[0][1]),(pairs[1][0],d+.039,pairs[1][1]),.009,'675045',k=5,n=10)

for i in range(3):
    x=1.027+i*.61
    box(x,-1.842,.45,.603,.615,.86,'65745a',.017)
    if i<2:
        panel(x,-1.505,.466,.574,.753,'79866a','839173','7d8b6d',0)
    else:
        box(x,-1.514,.466,.585,.057,.766,'7c806d',.011)
    box(x,-1.834,.889,.61,.702,.054,'ddd1b8',.012)
    if i<2:
        box(x,-2,1.944,.605,.37,.704,'c2ac8b',.012)
        panel(x,-1.779,1.944,.576,.670,'d7c6a9','e9d8bd','e0ceb3',(1,-1)[i])
exec(compile(part[part.index('box(2.247,-1.478'):],"original appliances and sink","exec"))
finish()
bpy.context.preferences.filepaths.save_version=0
blend_dir=root/'blender/sunset55'
blend_dir.mkdir(exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(blend_dir/'Atelier-Kitchen-55.blend'))
asset_dir=root/'project/data/sunset55'
asset_dir.mkdir(exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(asset_dir/'kitchen55.glb'), export_tangents=False,
    export_vertex_color='ACTIVE',export_materials='EXPORT')
