"""One, #40. Run inside Blender: blender -b -t 2 -P tools/sculpt_thorax40.py -- 39/project out.
The body Basis GLB is read back from Blender mesh vertices. Variable-density
refinement restricted to anterior thorax, no T junctions, UV charts unchanged.
Full and compact shape keys are authored independently on this same mesh, then
reproduced by the analytic morph cage in Godot (including legacy clothes).
"""
import sys,pathlib,json,math,struct
import bpy,bmesh,numpy as np
sys.path.insert(0,str(pathlib.Path(__file__).absolute().parent))
from sculpt_atelier38 import GLB,norm
from thorax_field40 import rest_sculpt,endpoint_delta
src,out=(pathlib.Path(x).resolve() for x in sys.argv[sys.argv.index('--')+1:][:2])
g=GLB(src/'data/one.glb')
nd=next(n for n in g.doc['nodes'] if n.get('name')=='body')
pr=g.doc['meshes'][nd['mesh']]['primitives'][0];attr=pr['attributes']
cols={k:g.acc(v).copy() for k,v in attr.items()}
pos=cols['POSITION'].astype(float);norm0=cols['NORMAL'].astype(float);face=g.acc(pr['indices']).reshape(-1,3).astype(int);n0=len(pos)
edges=np.sort(np.vstack([face[:,[0,1]],face[:,[1,2]],face[:,[2,0]]]),axis=1)
edges,idx=np.unique(edges,axis=0,return_inverse=True)
mp=(pos[edges[:,0]]+pos[edges[:,1]])*.5
len_edge=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)
sel=(np.abs(mp[:,0])<.138)&(mp[:,1]>1.151)&(mp[:,1]<1.321)&(mp[:,2]>.036)&(len_edge>.0085)
em=edges[sel];a,b=em.T
ind=np.full(len(edges),-1,dtype=int);ind[sel]=n0+np.arange(sel.sum());mid=ind[idx].reshape(3,-1).T
# Conforming 0/1/2/3-edge subdivision. Retain all original oriented indices.
tris=[]
for (a0,b0,c0),(ab,bc,ca) in zip(face,mid):
 if min(ab,bc,ca)>=0:tris.extend(((a0,ab,ca),(ab,b0,bc),(ca,bc,c0),(ab,bc,ca)));continue
 if max(ab,bc,ca)<0:tris.append((a0,b0,c0));continue
 for m,n,j,u,v,w in [(ab,bc,ca,a0,b0,c0),(bc,ca,ab,b0,c0,a0),(ca,ab,bc,c0,a0,b0)]:
  if m==-1 or j!=-1:continue
  if n==-1:tris.extend(((u,m,w),(m,v,w)))
  else:tris.extend(((u,m,w),(m,n,w),(m,v,n)))
  break
tri=np.array(tris,dtype=int)
for k in ('POSITION','NORMAL','TEXCOORD_0','TEXCOORD_1'):
 v=cols[k];e=(v[a]+v[b])*.5
 if k=='NORMAL':e=norm(e)
 cols[k]=np.vstack([v,e]).astype(v.dtype)
# Midpoints keep same skin from both endpoints; cap & renormalize top four named influences.
j=cols['JOINTS_0'];w=cols['WEIGHTS_0'];mw=np.zeros((len(a),int(np.max(j))+1))
for side in (a,b):
 for k in range(4):np.add.at(mw,(np.arange(len(a)),j[side,k]),w[side,k]*.5)
nj=np.argsort(-mw,axis=1,kind='stable')[:,:4];nw=np.take_along_axis(mw,nj,axis=1);nw/=nw.sum(1,keepdims=True)
cols['JOINTS_0']=np.vstack([j,nj.astype(j.dtype)])
cols['WEIGHTS_0']=np.vstack([w,nw.astype(w.dtype)])
# Map original split tangents/normals by surface differential, not weld by position.
ref=cols['POSITION'].astype(float);neutral=rest_sculpt(ref)
srcn=cols['NORMAL'].astype(float)
def differential(src,srcn,fn):
 active=np.linalg.norm(fn(src)-src,axis=1)>1e-10
 q=src[active];h=.00008;axes=np.eye(3)*h
 J=np.stack([(fn(q+v)-fn(q-v))/(2*h) for v in axes],axis=2)
 det=np.linalg.det(J);assert det.min()>.60,(det.min(),det.max())
 result=srcn.copy();result[active]=norm(np.linalg.solve(J.transpose(0,2,1),srcn[active,:,None])[:,:,0])
 return result,float(det.min())
refnorm,det=differential(ref,srcn,rest_sculpt)
cols['NORMAL']=refnorm.astype('<f4')
def zup(p):return p[:,[0,2,1]]*np.array([1.,-1.,1.])
def yup(p):return p[:,[0,2,1]]*np.array([1.,1.,-1.])
# Work on the actual neutral topology in Blender, including artist-editable targets.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src/'data/one.glb'))
old=bpy.data.objects['body']
arm=next(m.object for m in old.modifiers if m.type=='ARMATURE')
m=bpy.data.meshes.new('One — anterior thorax / local edge flow 40')
m.from_pydata(zup(ref).tolist(),[],tri.tolist());m.update()
o=bpy.data.objects.new('One — fitted body 40',m);bpy.context.collection.objects.link(o)
blenduv=cols['TEXCOORD_0'].copy();blenduv[:,1]=1.-blenduv[:,1];loopidx=np.zeros(len(m.loops),dtype='i4')
m.loops.foreach_get('vertex_index',loopidx);m.uv_layers.new(name='UVMap').data.foreach_set('uv',blenduv[loopidx].ravel())
blenduv=cols['TEXCOORD_1'].copy();blenduv[:,1]=1.-blenduv[:,1];m.uv_layers.new(name='UVMap.001').data.foreach_set('uv',blenduv[loopidx].ravel())
if old.data.materials:m.materials.append(old.data.materials[0])
names=[g.doc['nodes'][jj]['name'] for jj in g.doc['skins'][nd['skin']]['joints']]
assert set(names)<=set(arm.data.bones.keys())
groups=[o.vertex_groups.new(name=n) for n in names]
for i,(js,ws) in enumerate(zip(cols['JOINTS_0'],cols['WEIGHTS_0'])):
 for jj,ww in zip(js,ws):
  if ww>0:groups[jj].add([i],float(ww),'REPLACE')
mod=o.modifiers.new('One — original 39 skeleton','ARMATURE');mod.object=arm;o.parent=arm
m.vertices.foreach_set('co',zup(neutral).astype('<f4').ravel());m.update()
m.polygons.foreach_set('use_smooth',np.ones(len(tri),dtype=bool));m.normals_split_custom_set_from_vertices(zup(refnorm).tolist())
o.shape_key_add(name='Basis')
for key,vv in [('Compact — slider 0',neutral+endpoint_delta(neutral,True)),('Full — slider 100',neutral+endpoint_delta(neutral,False)),('Before — 39 control',ref)]:
 sk=o.shape_key_add(name=key);sk.data.foreach_set('co',zup(vv).astype('<f4').ravel())
o['units']='metres; neutral = 50; Compact = 0; Full = 100. Do not mix the two endpoint keys.'
o['resource']='One by agra_aoe; same skin and UVs as 39; see project/NOTICE.txt.'
# Keep original face, eyes and scale for a clothed editable human, hide only duplicate torso in source file.
bm=bmesh.new();bm.from_mesh(old.data);bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index==0],context='FACES');bm.to_mesh(old.data);bm.free()
old.name='Portrait / original face'
bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
# Transport the base data from the edited Blender mesh (not an alternate export model).
buf=np.empty((len(ref),3),dtype='<f4');m.vertices.foreach_get('co',buf.ravel())
cols['POSITION']=yup(buf).astype('<f4')
assert np.max(np.abs(cols['POSITION']-neutral))<1e-6
out.joinpath('blender').mkdir(exist_ok=True,parents=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(out/'blender/One-Thorax-40.blend'),compress=True)
# Repack dedicated buffer views, keeping even the face morph accessors and skin inverse-bind data byte identical.
updates={}
def upd(i,v):
 ac=g.doc['accessors'][i];vi=ac['bufferView'];view=g.doc['bufferViews'][vi]
 assert len([b for b in g.doc['accessors'] if b.get('bufferView')==vi])==1
 assert not ac.get('byteOffset') and 'byteStride' not in view
 ac['count']=len(v)
 if 'min'in ac:ac['min']=v.min(0).tolist();ac['max']=v.max(0).tolist()
 updates[vi]=np.ascontiguousarray(v).tobytes()
for k,i in attr.items():upd(i,cols[k])
upd(pr['indices'],tri.reshape(-1,1).astype(g.acc(pr['indices']).dtype))
for tg in pr['targets']:
 for k,i in tg.items():
  v=g.acc(i).copy();assert np.max(np.abs(v))<1e-9
  upd(i,np.vstack([v,(v[a]+v[b])*.5]))
nraw=bytearray()
for vi,view in enumerate(g.doc['bufferViews']):
 start=view.get('byteOffset',0);sz=view['byteLength']
 data=updates.get(vi,g.bin[start:start+sz])
 nraw.extend(b'\0'*(-len(nraw)%4));view['byteOffset']=len(nraw);view['byteLength']=len(data);nraw.extend(data)
nraw.extend(b'\0'*(-len(nraw)%4));g.bin=nraw;g.doc['buffers'][0]['byteLength']=len(nraw)
out.joinpath('project/data').mkdir(exist_ok=True,parents=True);g.save(out/'project/data/one.glb')
maxdist=np.linalg.norm(neutral-ref,axis=1);affected=maxdist[:n0]>1e-7
report={'in_control_vertices':n0,'out_vertices':len(ref),'triangles_before':len(face),'triangles_after':len(tri),'original_vertices_moved':int(affected.sum()),'local_edge_midpoints':int(len(a)),'max_displacement_mm':float(maxdist.max()*1000),'min_rest_jacobian':det,'changed_bbox_original_m':[ref[:n0][affected].min(0).tolist(),ref[:n0][affected].max(0).tolist()]}
for compact in (True,False):
 fn=lambda p:p+endpoint_delta(p,compact);_,jdet=differential(neutral,refnorm,fn)
 report['min_jacobian_'+('compact' if compact else 'full')]=jdet
out.joinpath('reports').mkdir(exist_ok=True);(out/'reports/geometry.json').write_text(json.dumps(report,indent=2));print('GEOMETRY',report)
