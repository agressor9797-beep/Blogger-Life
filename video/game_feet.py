"""Preserve original in-game bare feet geometry and weights from user project. Only isolated preview scene.
Replicates existing feet.gd CUT boundary and vertex data. Skin custom shader approximated by material used in render."""
from pathlib import Path
import bpy,bmesh,numpy as np,json
from mathutils import Vector
from mathutils.kdtree import KDTree
def attach_feet(sc,root,rig):
 f=open(root/'ivory96/body.bin','rb')
 def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
 P=arr('f').reshape(-1,3);T=arr('i').reshape(-1,3);B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);names=f.read().decode().splitlines();f.close()
 # Exact replacement from game's existing foot asset. Upper geometry untouched; only original shoe/placeholder triangles below cut removed.
 body=bpy.data.objects['One95 Reference | body']
 me=body.data
 if me.users>1:body.data=me.copy();me=body.data
 # Existing import may have shape keys. Source preview has none by design, bmesh deletion limited to renderer-only copy.
 assert me.shape_keys is None,"shape keys must be preserved; cannot splice original game feet"
 bm=bmesh.new();bm.from_mesh(me);remove=[p for p in bm.faces if min((body.matrix_world@v.co).z for v in p.verts)<.121-1e-7];bmesh.ops.delete(bm,geom=remove,context='FACES');bm.to_mesh(me);bm.free();me.update()
 kd=KDTree(len(P));[kd.insert(Vector(p),i) for i,p in enumerate(P)];kd.balance()
 source=json.load(open(root/'ivory96/project/data/feet.json'))
 verts=[];faces=[];normals=[];ids=[];ws=[];nail=[]
 for sec in source:
  off=len(verts);foot='Foot.L' if sec[0]>0 else 'Foot.R';nailmat=int(sec[1])
  for raw in sec[2]:
   p=np.array(raw[:3])*.001;n=np.array(raw[3:6]);g={}
   if p[1]>=.121:
    _,idx,d=kd.find(Vector(p));assert d<.00015,(d,p)
    p=P[idx].copy();g={names[bi]:float(w) for bi,w in zip(B[idx],W[idx]) if w>1e-6}
   else:g={foot:1.}
   verts.append((p[0],-p[2],p[1]));normals.append((n[0],-n[2],n[1]));ws.append(g);nail.append(nailmat)
  for a,b,c in zip(sec[3][0::3],sec[3][1::3],sec[3][2::3]):faces.append((off+a,off+c,off+b));ids.append(nailmat)
 mesh=bpy.data.meshes.new('Original game | feet.json geometry');mesh.from_pydata(verts,[],faces);mesh.update()
 ob=bpy.data.objects.new('One95 Ref | Existing in-game bare foot model',mesh);sc.collection.objects.link(ob)
 for name,color,rough in [('One | original feet material',(.479,.310,.254),.73),('One | original nails material',(.584,.227,.20),.42)]:
  m=bpy.data.materials.new(name);m.use_nodes=True;bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*color,1);bs.inputs['Roughness'].default_value=rough;mesh.materials.append(m)
 for p,ii in zip(mesh.polygons,ids):p.material_index=ii;p.use_smooth=True
 for i,g in enumerate(ws):
  for key,w in g.items():
   vg=ob.vertex_groups.get(key) or ob.vertex_groups.new(name=key);vg.add([i],w,'REPLACE')
 try:mesh.normals_split_custom_set_from_vertices(normals)
 except Exception:pass
 mod=ob.modifiers.new('Original One95 rig','ARMATURE');mod.object=rig
 print('Restored existing game feet',len(verts),len(faces),len(remove),'preview-only lower triangles replaced',flush=True)
 return ob
