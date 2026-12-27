"""Planarize the original pre-sim sewn 3D garment blocks at physical metre scale via local/global least-distortion.
Creates a visual editable pattern-only scene; pattern data is used for authoring, not a physical sewing product."""
from pathlib import Path
import bpy,numpy as np,math,sys
import scipy.sparse as sp, scipy.sparse.linalg as sl
from mathutils import Vector
here=Path(__file__).parent.resolve()
bpy.ops.wm.open_mainfile(filepath=str(here/'WC3-pattern-simulation.blend'));o=next(o for o in bpy.data.objects if o.name.startswith('WC3 | MASTER'));m=o.data;uv=m.uv_layers.active;A=48*28;D=40;M=28;S=(D+5)*M
bounds=((0,A),(A,2*A),(2*A,2*A+D*M),(2*A+D*M,2*A+S),(2*A+S,2*A+S+D*M),(2*A+S+D*M,2*A+2*S))
names=('01 Front','02 Back','03 Sleeve R','04 Wrist R','05 Sleeve L','06 Wrist L')
offsets=((.02,.58),(.6,.58),(.02,.04),(.47,.04),(.60,.04),(.99,.04))
flat=[]
for piece,((i0,i1),off,name) in enumerate(zip(bounds,offsets,names)):
 verts=[];f=[];ini=[];index={}
 for p in list(m.polygons)[i0:i1]:
  ids=[]
  for li in p.loop_indices:
   vi=m.loops[li].vertex_index;x,y=uv.data[li].uv;key=(vi,int(round(x*1.e5)),int(round(y*1.e5)))
   if key not in index:index[key]=len(verts);verts.append(m.vertices[vi].co[:]);ini.append([x,y])
   ids.append(index[key])
  f.append(ids)
 xyz=np.asarray(verts);ini=np.array(ini);ff=np.asarray(f)
 tr=np.concatenate([ff[:,(0,1,2)],ff[:,(0,2,3)]]);rv=xyz[tr];d1=rv[:,1]-rv[:,0];d2=rv[:,2]-rv[:,0];L=np.linalg.norm(d1,axis=1);x1=np.einsum('ij,ij->i',d2,d1)/np.maximum(L,1e-10);y1=np.sqrt(np.maximum(1e-12,np.sum(d2*d2,axis=1)-x1*x1));E=ini[tr];det=np.linalg.det(np.transpose(np.stack((E[:,1]-E[:,0],E[:,2]-E[:,0]),1),(0,2,1)));y1*=np.sign(det)
 goal=np.zeros((len(tr),3,2));goal[:,1,0]=L;goal[:,2,0]=x1;goal[:,2,1]=y1;goal-=goal.mean(axis=1,keepdims=True)
 E0=tr[:,[0,1,2]].reshape(-1);E1=tr[:,[1,2,0]].reshape(-1)
 I=np.arange(len(E0));AA=sp.coo_matrix((np.r_[np.ones(len(I)),-np.ones(len(I))],(np.r_[I,I],np.r_[E1,E0])),shape=(len(I),len(xyz))).tocsr()
 fix=sp.csr_matrix(([1.],([0],[0])),shape=(len(xyz),len(xyz)));solve=sl.factorized((AA.T@AA+fix).tocsc())
 # seed chart, grain calibrated using original lengths
 pos=ini*np.array([(.5 if piece<2 else .37),(.33 if piece<2 else .42)])
 for it in range(32):
  tg=pos[tr].copy();tg-=tg.mean(axis=1,keepdims=True);H=np.einsum('tni,tnj->tij',goal,tg);U,ss,VH=np.linalg.svd(H);sign=np.linalg.det(U@VH);U[:,:,1]*=sign[:,None];R=U@VH
  loc=goal@R;d=(loc[:,[1,2,0]]-loc[:,[0,1,2]]).reshape(-1,2);b=AA.T@d
  pos=np.column_stack([solve(b[:,0]),solve(b[:,1])])
 # Align physical +Y with original grain, avoid accidental global rotation.
 V=ini-ini.mean(0);Z=pos-pos.mean(0);a,b,c=np.linalg.svd(Z.T@V);rr=a@c;pos=Z@rr;pos-=pos.min(0);pos+=np.array(off)
 ed=np.linalg.norm(xyz[E1]-xyz[E0],axis=1);et=np.linalg.norm(pos[E1]-pos[E0],axis=1);ratio=et/np.maximum(ed,1e-12);diag=np.percentile(ratio,[10,50,90])
 print(name,len(verts),len(f),'10/50/90% length ratio',diag.tolist(),flush=True)
 flat.append((name,pos,f,diag))
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
import html
sv=['<svg xmlns="http://www.w3.org/2000/svg" width="1470mm" height="1030mm" viewBox="0 0 1470 1030" fill="none">','<style>text{font:14px sans-serif;fill:#33414c}.seam{stroke:#46666b;stroke-width:1.6;fill:#f1eee8}.grain{stroke:#345966;stroke-width:1}</style>']
for name,pos,faces,rat in flat:
 me=bpy.data.meshes.new(name);me.from_pydata(np.c_[pos,np.zeros(len(pos))].tolist(),[],faces);me.update();oo=bpy.data.objects.new('Panel / '+name,me);sc.collection.objects.link(oo);oo['Unfold']='Local/global edge length least distortion; omitted seam allowance'
 # border loops from planar plate
 ed={}
 for face in faces:
  for a,b in zip(face,face[1:]+face[:1]):
   k=tuple(sorted((a,b)));ed[k]=ed.get(k,0)+1
 adj={}
 for (a,b),c in ed.items():
  if c==1:adj.setdefault(a,[]).append(b);adj.setdefault(b,[]).append(a)
 left=set(adj)
 while left:
  start=next(iter(left));order=[];i=start
  while i in left:
   order.append(i);left.remove(i)
   cc=[b for b in adj[i] if b in left]
   if not cc:break
   i=cc[0]
  coords=' '.join(('M ' if k==0 else 'L ')+'%.2f %.2f'%(pos[a,0]*1000,1030-pos[a,1]*1000) for k,a in enumerate(order));sv.append('<path class="seam" d="'+coords+' Z"/>')
 mid=np.mean(pos,0)*1000;cx,cy=mid[0],1030-mid[1];sv.append('<text x="%.2f" y="%.2f" text-anchor="middle">%s</text>'%(cx,cy,html.escape(name)))
sv.append('<text x="20" y="25">WHITE COZY III · One 95 · garment shell studies · original scale, no seam allowance</text></svg>')
(here/'WC3-panels.svg').write_text('\n'.join(sv))
bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(here/'WC3-flat-patterns.blend'),compress=True)
