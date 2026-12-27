"""Pack exact game corrective shape endpoints into the editable Ivory96 Blender authoring scene.
Only clothes get shape keys. Body, face, nails, hair and original 54-bone rig are untouched.
"""
import bpy,json,os,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.kdtree import KDTree
A=Path(__file__).resolve().parent
S=A.parents[1]
master=S/'authoring/ivory/Ivory96-Mobile.blend'
bpy.ops.wm.open_mainfile(filepath=str(master));sc=bpy.context.scene
report=json.load(open(A/'mesh-export.json'))
for item,info in report.items():
 rawpath=A/(item+'.bin')
 nv,ni=np.fromfile(rawpath,'<u4',2)
 p=np.fromfile(rawpath,'<f4',count=29*nv,offset=8).reshape(nv,29)[:,:3]
 full=A/(item+'-all-targets.bin')
 n,k=np.fromfile(full,'<u4',2);assert n==nv
 poses=np.fromfile(full,'<f4',offset=8).reshape(k,n,3)
 keys=json.load(open(A/(item+'-shape-names.json')))
 assert len(keys)==k
 cursor=0
 for objname,count,tri in info['pieces']:
  o=bpy.data.objects[objname]
  if o.data.shape_keys:o.shape_key_clear()
  points=p[cursor:cursor+count];pb=np.c_[points[:,0],-points[:,2],points[:,1]]
  kd=KDTree(len(points))
  for i,q in enumerate(pb):kd.insert(Vector(q),i+cursor)
  kd.balance()
  lookup=[];maxdist=0
  for v in o.data.vertices:
   _,row,d=kd.find(o.matrix_world@v.co);lookup.append(row);maxdist=max(maxdist,d)
  assert maxdist<2e-6,(objname,maxdist)
  o.shape_key_add(name='Basis',from_mix=False)
  w=np.asarray(o.matrix_world.inverted())
  for i,name in enumerate(keys):
   sk=o.shape_key_add(name=name,from_mix=False)
   arr=poses[i,lookup]
   xyz=np.c_[arr[:,0],-arr[:,2],arr[:,1]]
   local=(xyz@w[:3,:3].T+w[:3,3]).astype('f')
   sk.data.foreach_set('co',local.ravel());sk.value=0.
   sk.slider_min=-1. if i<13 else 0.;sk.slider_max=1.
  cursor+=count
 assert cursor==nv
 print(item,len(keys),'shape keys for',len(info['pieces']),'editable component meshes')
# Append actual prior photographic stage cameras/lights. No visual actor changes.
V3=S.parent/'whitecozy-v3'
if not V3.is_dir():V3=S/'authoring/ivory/whitecozy-v3'
prev=V3/'assembly/White-Cozy-V3-One95-FairCollar.blend'
with bpy.data.libraries.load(str(prev),link=False) as (src,dst):
 dst.collections=[n for n in src.collections if n=='White Cozy V3 | Photographic studio']
for c in dst.collections:
 if c:sc.collection.children.link(c)
if bpy.data.objects.get('Lookbook | 04-45deg'):sc.camera=bpy.data.objects['Lookbook | 04-45deg']
sc.frame_set(11)
sc['Runtime note']='Pose corrective channels have same names/deltas as packed .res; Godot drives weights through the existing skeleton palette only, not edits to One. Change keys for inspection; zero is the approved geometric baseline.'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(S/'authoring/ivory/Ivory96-Mobile-Correctives.blend'),compress=True)
