"""Diagnostic Blender rendering of exact engine-deformed Body/Top/Short vertices; no fabricated imagery.
Charcoal non-human mannequin material, plain white fabric, technical fit views only."""
import os,json,numpy as np,bpy
from pathlib import Path
from mathutils import Vector
q=Path(__file__).parent;src=Path(os.environ['IVORY96_QA_MESH'])
def load(k):
 f=open(src/f'all-{k}.bin','rb')
 n=int.from_bytes(f.read(4),'little')
 def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
 P=arr('f').reshape(-1,3);T=arr('i').reshape(-1,3)[:,[0,2,1]];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);d=np.stack([arr('f').reshape(-1,3) for _ in range(n)])
 return P,T,B,W,d
def posed(M,row,w):
 p,t,b,ww,d=row
 v=p+np.einsum('i,ijk->jk',np.array(w),d)
 z=(np.einsum('nkij,nj->nki',M[b],np.c_[v,np.ones(len(v))])*ww[:,:,None]).sum(1)[:,:3]/np.maximum(.00001,ww.sum(1))[:,None]
 return z[:,[0,2,1]]*np.array([1,-1,1]),t
items=['Body','Top','Short']
assets={k:load(k) for k in items}
frames=json.load(open(src/'actual-motion-final.json'))
qa_doc=src/'runtime-final-bvh96.json'
qa=json.load(open(qa_doc)) if qa_doc.exists() else None
labels=os.environ.get('IVORY96_RENDER_LABELS','idle,closet,desk,rest,bed_enter,bed_exit').split(',')
def severity(i):return sum(r['area_pct']+r['depth_mm']*.05 for r in qa[i]['results'].values()) if qa else 0
chosen=[]
for l in labels:
 idxs=[i for i,f in enumerate(frames) if f['label'].startswith(l) and all(f['visible'])]
 if idxs:chosen.append(max(idxs,key=severity) if qa else idxs[len(idxs)//2])
def material(n,color,rough=.75):
 m=bpy.data.materials.new(n);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=rough;return m
for i in chosen:
 frame=frames[i];M=np.asarray(frame['palette']).reshape(-1,4,4)
 bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
 mats={'Body':material('Technical charcoal mannequin',(.15,.16,.18)),'Top':material('Ivory matte cotton',(.82,.813,.8)), 'Short':material('Ivory stretch knit',(.792,.80,.809),.65)}
 allcloth=[]
 for j,k in enumerate(items):
  v,t=posed(M,assets[k],frame['weights'][j]);m=bpy.data.meshes.new(k);m.from_pydata(v.tolist(),[],t.tolist());m.update()
  o=bpy.data.objects.new(k,m);sc.collection.objects.link(o);m.materials.append(mats[k])
  for f in m.polygons:f.use_smooth=True
  if k!='Body':allcloth+=list(v)
 c=np.asarray(allcloth);mn=c.min(0);mx=c.max(0);center=(mn+mx)/2
 # technical three-quarter and elevated to inspect both shoulders and seated garment contours
 camd=bpy.data.cameras.new('Technical fitting camera');cam=bpy.data.objects.new('Technical fitting camera',camd);sc.collection.objects.link(cam);sc.camera=cam;camd.type='ORTHO'
 cam.location=Vector(center)+Vector((1.2,-2.8,1.03 if frame['label'].startswith('bed') else .32))
 cam.rotation_euler=(Vector(center)-cam.location).to_track_quat('-Z','Y').to_euler()
 camd.ortho_scale=max(.85,float(np.linalg.norm(mx-mn))*1.12)
 sc.world=bpy.data.worlds.new('Studio');sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.16,.19,.24,1);sc.world.node_tree.nodes['Background'].inputs[1].default_value=.65
 for n,pos,pow,size in [('Key',(-1.3,-1.7,2.1),180,1.4),('Fill',(1.2,-1.4,.8),110,1.8),('Rim',(1.0,1.4,1.5),150,1.3)]:
  d=bpy.data.lights.new(n,'AREA');d.energy=pow;d.size=size;o=bpy.data.objects.new(n,d);sc.collection.objects.link(o);o.location=Vector(center)+Vector(pos);o.rotation_euler=(Vector(center)-o.location).to_track_quat('-Z','Y').to_euler()
 sc.render.engine='CYCLES';sc.cycles.samples=int(os.environ.get("IVORY96_RENDER_SAMPLES","24"));sc.cycles.use_denoising=False;sc.render.resolution_x=560;sc.render.resolution_y=480;sc.render.resolution_percentage=100
 sc.view_settings.view_transform='AgX';sc.render.filepath=str(src/f'pose-review-{frame["label"]}.png');bpy.ops.render.render(write_still=True)
