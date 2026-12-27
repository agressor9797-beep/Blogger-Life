"""Read-only garment QA. blender -b scene.blend -P check_blend.py -- --match 'regex' --body 'regex' --frames current,rest,1,25,75 --output out.json
--body optional: if omitted reads original One95 body.bin & rig.json for rest/Walk02."""
import sys,os,re,argparse,json,math,hashlib
import bpy,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--cage',action='store_true');p.add_argument('--skin-rest',action='store_true',help='Use saved One95 weights on standalone rest-space mesh and original Walk02 transforms');p.add_argument('--match',required=True);p.add_argument('--body',default='');p.add_argument('--frames',default='rest');p.add_argument('--output',required=True);p.add_argument('--all-matches',action='store_true');p.add_argument('--bind-dir',default='aster2-concept');p.add_argument('--assetspace',choices=['scene','rest'],default='scene')
a=p.parse_args(sys.argv[sys.argv.index('--')+1:]);rx=re.compile(a.match,re.I)
sc=bpy.context.scene
objects=[o for o in sc.objects if o.type in ('MESH','CURVE','SURFACE') and rx.search(o.name) and (a.all_matches or not o.hide_render)]
if not objects: raise ValueError('no matching objects in '+str([x.name for x in sc.objects]))
if a.body:
 bo=next(o for o in sc.objects if o.type=='MESH' and re.search(a.body,o.name,re.I))
else:
 f=open(Path(a.bind_dir)/'body.bin','rb')
 def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
 P=arr('f').reshape(-1,3);F=arr('i').reshape(-1,3)[:,[0,2,1]];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);names=f.read().decode().splitlines();f.close()
 j=json.load(open(Path(a.bind_dir)/'rig.json'));bn=[a[0] for a in j['bones']];bi=np.array([bn.index(n) for n in names]);inv=np.linalg.inv(np.asarray([b[2] for b in j['bones']]).reshape(-1,4,4));H=np.c_[P,np.ones(len(P))]
def array_get(col,prop,nw,dtype):
 out=np.empty(len(col)*nw,dtype); col.foreach_get(prop,out);return out.reshape(-1,nw)
def geom(o,dg):
 oe=o.evaluated_get(dg);m=oe.to_mesh(preserve_all_data_layers=True,depsgraph=dg);m.calc_loop_triangles()
 v=array_get(m.vertices,'co',3,np.float32);mw=np.asarray(oe.matrix_world);v=v@mw[:3,:3].T+mw[:3,3]
 tr=array_get(m.loop_triangles,'vertices',3,np.int32)
 return oe,m,v,tr
def tree(v,t):
 return BVHTree.FromPolygons(v.tolist(),t.tolist(),all_triangles=True)
def uv_info(m,area):
 if m.uv_layers.active is None: return dict(uv_layers=[])
 lay=m.uv_layers.active
 uv=array_get(lay.data,'uv',2,np.float32)
 loops=array_get(m.loop_triangles,'loops',3,np.int32);xy=uv[loops]
 U=(xy[:,1]-xy[:,0]);V=(xy[:,2]-xy[:,0]);A=np.abs(U[:,0]*V[:,1]-U[:,1]*V[:,0])*.5
 keep=(area>1e-12)&(A>1e-12);dens=np.sqrt(A[keep]/area[keep])
 return dict(uv_layers=[l.name for l in m.uv_layers],uv_zero_tri=int(((A<1e-12)&(area>1e-12)).sum()),uv_range=[uv.min(0).round(3).tolist(),uv.max(0).round(3).tolist()],p10_p90_density=np.percentile(dens,[10,90]).round(4).tolist() if len(dens) else [])
def mat_info(mat):
 if not mat:return None
 imgs=[n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image] if mat.use_nodes else []
 bs=next((n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None) if mat.use_nodes else None
 return dict(name=mat.name,images=[{'name':i.name,'packed':bool(i.packed_file),'size':list(i.size),'external_ok':bool(i.filepath and os.path.exists(bpy.path.abspath(i.filepath))),'space':i.colorspace_settings.name} for i in imgs],normal_link=bool(bs and bs.inputs['Normal'].is_linked),roughness_link=bool(bs and bs.inputs['Roughness'].is_linked))
if a.cage:
 for o in objects:
  for mo in o.modifiers:
   if mo.type in ('SUBSURF','SOLIDIFY'): mo.show_viewport=False
current=sc.frame_current;rigs=[o for o in sc.objects if o.type=='ARMATURE'];mats={};out={'file':Path(bpy.data.filepath).name,'body':a.body or 'original One95 body.bin','objects':{},'materials':mats,'poses':{}}
stems=a.frames.split(',')
for k,q in enumerate(stems):
 rest=(q=='rest');n=sc.frame_current if q=='current' else (current if rest else int(q)); n=int(n)
 for r in rigs:r.data.pose_position='REST' if rest else 'POSE'
 sc.frame_set(n);dg=bpy.context.evaluated_depsgraph_get();bpy.context.view_layer.update()
 if a.body:
  boe,bm,bv,bt=geom(bo,dg);boe.to_mesh_clear()
 else:
  if rest:bv=P.copy()
  else:
   if not 1<=n<=len(j['frames']):raise ValueError(n)
   M=np.asarray(j['frames'][n-1]).reshape(-1,4,4)@inv;bv=(np.einsum('nkij,nj->nki',M[bi[B]],H)*W[:,:,None]).sum(1)[:,:3]/np.maximum(.00001,W.sum(1))[:,None]
  bv=np.stack([bv[:,0],-bv[:,2],bv[:,1]],axis=1);bt=F
 bodytree=tree(bv,bt);out['poses'][q]={};print('QA pose',q,'body_v/tr',len(bv),len(bt),flush=True)
 for o in objects:
  oe,m,v,t=geom(o,dg)
  if not len(t):oe.to_mesh_clear();continue
  orig=v.copy()
  if a.skin_rest and not rest:
   if a.body:raise ValueError('--skin-rest mutually exclusive with scene body')
   wmax=4;idx=np.zeros((len(v),wmax),np.int32);cw=np.zeros((len(v),wmax),float)
   bmapping={g.index:bn.index(g.name) for g in o.vertex_groups if g.name in bn}
   for vi in m.vertices:
    ws=sorted(((bmapping[g.group],g.weight) for g in vi.groups if g.group in bmapping and g.weight>0),key=lambda x:-x[1])[:wmax]
    for k0,(b0,w0) in enumerate(ws):idx[vi.index,k0]=b0;cw[vi.index,k0]=w0
   vs=np.stack((v[:,0],v[:,2],-v[:,1],np.ones(len(v))),axis=1);den=cw.sum(1);nz=den>1e-6
   if np.any(~nz):print('WARNING zero skin weights:',o.name,int((~nz).sum()),flush=True)
   vv=(np.einsum('nkij,nj->nki',M[idx],vs)*cw[:,:,None]).sum(1)[:,:3]/np.maximum(.00001,den)[:,None]
   v[nz]=vv[nz][:,[0,2,1]]*np.asarray([1,-1,1])
  ar=np.linalg.norm(np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]),axis=1)*.5
  if k==0:
   slots=[mat.name for mat in m.materials if mat]
   for mat in m.materials:
    if mat and mat.name not in mats:mats[mat.name]=mat_info(mat)
   out['objects'][o.name]=dict(vertices=len(v),triangles=len(t),degenerate_triangles=int((ar<1e-11).sum()),quad_polygons=sum(1 for g in m.polygons if len(g.vertices)==4),source_polygons=len(m.polygons),modifiers=[[mo.type,mo.name] for mo in o.modifiers],armature=[mo.object.name for mo in o.modifiers if mo.type=='ARMATURE' and mo.object],materials=slots,**uv_info(m,ar))
  tt=tree(v,t);hits=sorted(set(x for x,y in tt.overlap(bodytree)))
  # Only test near collision patches; signed depth can be unreliable near open boundaries, so use alongside overlap count and local coordinates.
  vi=np.unique(t[hits].ravel()) if hits else np.asarray([],int)
  samples=sorted((float((Vector(v[i])-r[0]).dot(r[1])),int(i)) for i in vi if (r:=bodytree.find_nearest(Vector(v[i]))) and r[0] is not None)
  info=dict(hit_tri=len(hits),hit_patch_area_pct=round(float(ar[hits].sum()/max(ar.sum(),1e-10)*100),4) if hits else 0., deepest_boundary_mm=round(-min(0,samples[0][0])*1000,3) if samples else 0, deepest_boundary_xyz=v[samples[0][1]].round(4).tolist() if samples and samples[0][0]<0 else None)
  if samples and a.skin_rest and not rest and any(s0 < -.004 for s0,ix0 in samples):
   sel=[]
   for sd,ix in samples:
    if sd>-.004 or len(sel)>10:break
    if all(np.linalg.norm(orig[ix]-orig[a0])>.018 for _,a0 in sel):sel.append((sd,ix))
   info['bind_hotspots']=[dict(i=int(ix),rest_xyz=orig[ix].round(4).tolist(),pose_xyz=v[ix].round(4).tolist(),boundary_mm=round(sd*1000,1),skin=[(bn[iq],round(wq,2)) for iq,wq in zip(idx[ix],cw[ix]) if wq>.03]) for sd,ix in sel]
  if hits:
   ctr=v[t[hits]].mean(1);info['patch_z_min_max']=ctr[:,2].min().round(4),ctr[:,2].max().round(4)
  out['poses'][q][o.name]=info;oe.to_mesh_clear();print(o.name,info['hit_tri'],info['hit_patch_area_pct'],info['deepest_boundary_mm'],flush=True)
open(a.output,'w').write(json.dumps(out,ensure_ascii=False,indent=2))
