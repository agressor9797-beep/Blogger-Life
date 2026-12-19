exec(open('studio.py').read())
from math import *
import numpy as np,random,bmesh
V=mu.Vector;B=b.data.objects
b.ops.import_scene.gltf(filepath=os.path.abspath('../one66/studio/data/one.glb'))
body=B['body'];rig=body.parent
