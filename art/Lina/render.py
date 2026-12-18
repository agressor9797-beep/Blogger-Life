from pathlib import Path
import bpy,sys,math
from math import sin,cos
from mathutils import Vector
out=Path(__file__).parent
exec((out/'create.py').read_text())
for file in ['body.py','hair.py','studio.py','denoise.py']:
 if (out/file).exists():exec((out/file).read_text())
args=sys.argv[sys.argv.index('--')+1:]
if 'save' in args:
 sc.render.resolution_x=900;sc.render.resolution_y=1100;sc.cycles.samples=24
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lina.blend'),compress=True)
for key in args:
 if key in ['save','hd']:continue
 a,h,w={'front':(0,158,34),'angle':(.69,157,38),'profile':(1.571,157,38),'full':(-.14,87,185),'back':(3.14,87,185),'side':(1.57,87,185),'portrait':(.28,155.6,42)}[key]
 view(a,h,w)
 sc.render.resolution_y=1120 if 'hd' in args else 596
 sc.render.resolution_x=int(sc.render.resolution_y*(.58 if w>100 else .88))
 sc.cycles.samples=12 if "hd" in args else 5
 sc.render.filepath=str(Path(os.getenv("FRAMES",out))/(key+'.png'))
 render()
