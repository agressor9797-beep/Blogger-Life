"""Blogger Life Atelier #46: preserve the original bathroom fixtures, rehouse them
in a navigable aisle and provide edit-ready wet room + entry joinery meshes.
Build with Blender 4.3.2: blender --background --python blender/apartment46.py
"""
from pathlib import Path
import sys
ROOT=Path(__file__).resolve().parents[1]
if len(sys.argv)>1 and '--' in sys.argv:
    ROOT=Path(sys.argv[sys.argv.index('--')+1]).resolve()
source=(ROOT/'blender/apartment.py').read_text()
exec(compile(source[:source.index("slot('Floor')")],str(ROOT/'blender/apartment.py'),'exec'))
bath=source[source.index("slot('Bath')"):source.index("# Scratches, loose plaster")]
tap=source[source.index('def tap('):source.index('box(1.06,-1.82')]
exec(compile(tap,"original basin tap",'exec'))
def migrate(dx,dz):
    for v in bm.verts:
        v.co+=Vector((dx,-dz,0))
# Keep the original rounded enamel tub, shower fittings and cloth screen.
slot('EnamelBath')
start=bath.index('for x,w in [(2.528')
stop=bath.index('box(1.966,.347')
exec(compile(bath[start:stop],"original bath/shower",'exec'))
migrate(1.49,1.30)
# Remounted basin and mirrored panel. A layered curved porcelain insert makes
# the bowl a real recess at eye level, rather than a texture on a flat top.
slot('Vanity')
box(2.92,1.12,.488,.72,.51,.89,'7e6a56',.028,1)
box(2.92,1.404,.575,.664,.066,.57,'829185',.025)
box(2.92,1.437,.706,.245,.023,.024,'b19a6f',.009,5)
box(2.92,1.126,.926,.764,.568,.104,'e6dfcd',.045)
def bowl(u,v):
    a=2*pi*u
    r=.09+.91*v
    return (2.92+sin(a)*.292*r,1.161+cos(a)*.211*r,.949+.086*r**2.5)
fabric(64,14,bowl,'d7dccc',7)
for i in range(64):
    a=i*2*pi/64;b=(i+1)*2*pi/64
    rod((2.92+.293*sin(a),1.161+.212*cos(a),1.038),(2.92+.293*sin(b),1.161+.212*cos(b),1.038),.014,'e5e4d7',n=6)
rod((2.92,1.161,.95),(2.92,1.161,.956),.027,'b3b0a7',k=5,n=24)
rod((2.92,1.161,.956),(2.92,1.161,.957),.016,'515959',n=24)
tap(2.92,.887,1.008)
box(2.92,.908,1.585,.699,.079,.76,'6c6d60',.067,1)
box(2.92,.955,1.585,.626,.018,.692,'a5bba9',.045,8)
# Medicine ledge, ceramic bottles and a folded hand towel.
box(2.93,1.031,1.209,.683,.263,.035,'b4a694',.011,1)
for x,h,c in [(2.704,.097,'627e73'),(3.13,.14,'b19d75')]:
    rod((x,1.045,1.227),(x,1.045,1.227+h),.033,c,.027,n=18)
    rod((x,1.045,1.227+h),(x,1.045,1.244+h),.017,'c9c4ae',n=16)
rod((2.666,1.448,.675),(2.846,1.448,.675),.013,'a99e87',k=5,n=16)
fabric(20,18,lambda u,v:(2.679+.139*u,1.449+.015*sin(pi*v)+.002*cos(20*u),.669-.275*v),'a6b0a0')
# Existing softly beveled porcelain loo, with original seat and tank.
slot('Toilet')
start=bath.index('rod((1.977')
stop=bath.index('for x,h,col')
exec(compile(bath[start:stop],"original toilet",'exec'))
migrate(1.036,1.641)
# Entry door is the original molded door rotated to the southern entrance.
entry=source[source.index("slot('Entry')"):source.index("slot('Kitchen')")]
exec(compile(entry,"original panel door",'exec'))
for v in bm.verts:
    x,d,h=v.co.x,-v.co.y,v.co.z
    xx=(d+.72)-.997
    zz=x-3.265+3.99
    v.co=xyz(xx,zz,h)
# Add a satin kick plate and parcel slot to the actual inherited door.
box(-.982,3.911,.172,.745,.012,.137,'8e8369',.013,5)
box(-.985,3.907,1.48,.207,.016,.064,'a6936f',.013,5)
box(-.989,3.895,1.48,.154,.007,.012,'3b3c38',.007)
finish()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender/Atelier-Apartment-46.blend'))
bpy.ops.export_scene.gltf(filepath=str(ROOT/'project/data/atelier_room/apartment46.glb'),
    export_tangents=False,export_vertex_color='ACTIVE',export_materials='EXPORT')
