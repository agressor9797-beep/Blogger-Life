import os,sys,bpy
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import studio
studio.render_set(bpy.context.scene)
