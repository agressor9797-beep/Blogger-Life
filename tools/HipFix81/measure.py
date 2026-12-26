"""Frame by frame, actual final Godot rig & proprietary garment arrays. No geometry, weights or motion is inferred from screen silhouettes."""
from pathlib import Path
import numpy as np,json,sys
from scipy.spatial import cKDTree
def hread(path,dt,ncols):return np.fromfile(path,dtype=dt).reshape(-1,ncols)
def quant(x,weight,qs=(.5,.9,.95,.99)):
 i=x.argsort();c=np.cumsum(weight[i]);return [round(float(z),3) for z in np.interp(qs,c/c[-1],x[i])]
def mesh(rp):
 D=json.loads((rp/'scene.json').read_text());stat={}
 for kind in ['body','pants']:
  md=D[kind];bind=np.array(md['bind']).reshape(-1,4,4);ids=md['bone_ids']
  # Focus on main garment fabric only, not the separate waist cord or bow mesh.
  s=md['surfaces'][0];p=str(rp/s['name'])
  r=hread(p+'.v3','<f',3);idx=hread(p+'.i32','<i4',3)
  w=np.fromfile(p+'.weights','<f').reshape(len(r),-1);j=np.fromfile(p+'.bones','<i4').reshape(w.shape)
  ds=np.array([hread(p+'_'+name+'.v3','<f',3) for name in s['shapes']])
  if len(ds) and not s['relative']:ds-=r
  # Candidate UV splits: within 0.06 mm in author rest AND body-relative position. True separation = different skin deformation, not open crotch.
  roi=(r[:,1]>.77)&(r[:,1]<.98)&(abs(r[:,0])<.19);ridx=np.flatnonzero(roi)
  near=cKDTree(r[ridx]).query_pairs(.00006,output_type='ndarray');near=ridx[near]
  posed=[]
  for f in D['frames']:
   b=np.array(f['bones']).reshape(-1,4,4);ww=f['weights'][kind]
   live=(b[ids]@bind)[j,:,:]
   loc=r+np.einsum('m,mnc->nc',ww,ds) if len(ds) else r
   sk=np.einsum('nq,nqij->nij',w,live)
   v=np.einsum('nij,nj->ni',sk[:,:3,:3],loc)+sk[:,:3,3]
   posed.append(v)
  v0=posed[0]
  rest_center=r[idx].mean(1);v0e0=v0[idx[:,1]]-v0[idx[:,0]];v0e1=v0[idx[:,2]]-v0[idx[:,0]]
  base_area=np.linalg.norm(np.cross(v0e0,v0e1),axis=1)/2.
  basis=np.stack([v0e0,v0e1],axis=1);metric=basis@basis.transpose(0,2,1)
  valid=(base_area>2e-8) & (np.linalg.det(metric)>1e-14)
  xx,yy,zz=rest_center.T
  out={}
  for region,mask in [('seatRear',(yy>.775)&(yy<.94)&(zz<-.035)&(abs(xx)<.15)),('seatCenter',(yy>.785)&(yy<.955)&(abs(xx)<.047)),('hipSides',(yy>.80)&(yy<.95)&(abs(xx)>.12)),('upperLegs',(yy>.65)&(yy<.77)&(abs(xx)<.21))]:
   m=mask&valid
   if not m.any():continue
   XX=r[idx[m]].mean(1);vv=w[roi];t=idx[m];bs=metric[m];ia=np.linalg.inv(np.linalg.cholesky(bs));ba=base_area[m];mx={'p99_stretch':[0],'p99_compression':[9],'max_area_below75_pct':[0],'max_area_above130_pct':[0],'p95_shear':[0]}
   med=[]
   for f,v in zip(D['frames'][1:],posed[1:]):
    e0=v[t[:,1]]-v[t[:,0]];e1=v[t[:,2]]-v[t[:,0]];L=np.stack([e0,e1],axis=1);A=L@L.transpose(0,2,1);vals=np.maximum(0,np.linalg.eigvalsh(ia@A@ia.transpose(0,2,1)))**.5
    lo,hi=vals.T;area=lo*hi;larg=quant(hi,ba);small=quant(lo,ba,(.01,));bad_lo=round(100*ba[area<.75].sum()/ba.sum(),2);bad_hi=round(100*ba[area>1.3].sum()/ba.sum(),2);shear=quant(hi/np.maximum(lo,1e-5),ba,(.95,))[0]
    def update(key,num,which):
     val=mx[key][0]
     if (num>val if which else num<val):mx[key]=[float(num),f['tick']]
    update('p99_stretch',larg[-1],True);update('p99_compression',small[0],False);update('max_area_below75_pct',bad_lo,True);update('max_area_above130_pct',bad_hi,True);update('p95_shear',shear,True)
    med.append([f['tick'],larg[2],larg[3],small[0],bad_lo,bad_hi,shear])
   out[region]={'tris':len(t),'control_cm2':round(float(ba.sum()*10000),2),'range':mx,'timeSeries':med}
  # Edge stretch is easier to interpret than a tiny skinny triangle direction: compare the same actual rest edge from the morphed model while walking.
  all_e=np.unique(np.sort(np.vstack((idx[:,[0,1]],idx[:,[1,2]],idx[:,[2,0]])),axis=1),axis=0)
  emid=r[all_e].mean(1);m=(np.abs(emid[:,0])<.15)&(emid[:,1]>.748)&(emid[:,1]<.955);edges=all_e[m]
  edgemid=r[edges].mean(1);erest=np.linalg.norm(loc[edges[:,1]]-loc[edges[:,0]],axis=1);lo=(erest>.001)&(erest<.036);edges=edges[lo];edgemid=edgemid[lo];erest=erest[lo]
  edge_r=[]
  for f,v in zip(D['frames'],posed):
   el=np.linalg.norm(v[edges[:,1]]-v[edges[:,0]],axis=1);ratio=el/erest;imax=np.argmax(ratio)
   edge_r.append({'tick':f['tick'],'max_ratio':round(float(ratio[imax]),3),'start_mm':round(float(erest[imax])*1000,3),'current_mm':round(float(el[imax])*1000,3),'where':edgemid[imax].round(5).tolist(),'vertex_ids':edges[imax].tolist(),'edges_over3x':int((ratio>3).sum()),'edges_over2x':int((ratio>2).sum()),'count':len(el)})
  ds=[]
  if len(near):
   for f,v in zip(D['frames'],posed):
    gaps=np.linalg.norm(v[near[:,0]]-v[near[:,1]],axis=1)*1000.;mi=np.argmax(gaps);ds.append({'tick':f['tick'],'max_mm':round(float(gaps[mi]),3),'n_over_1mm':int((gaps>1).sum()),'where':r[near[mi,0]].tolist()})
  bones=np.array([f['bones'] for f in D['frames']]).reshape(len(D['frames']),-1,4,4);thigh=np.linalg.norm(bones[:,D['body']['bone_ids'][13],:3,3]-bones[:,D['body']['bone_ids'][16],:3,3],axis=1)*1000.
  stat[kind]={'regions':out,'motion_edge_strains':edge_r,'matched_rest_pairs':len(near),'matched_seams':ds,'thigh_joint_span_mm':[round(float(thigh.min()),2),round(float(thigh.max()),2)]}
 return stat
if __name__=='__main__':
 path=Path(sys.argv[1]);res={}
 for sku in ('kittydreams','rehearsal62','Contour','Jeans','shorts'):
  if (path/sku/'scene.json').exists():
   s=mesh(path/sku);res[sku]=s
   for k,v in s.items():
    print(sku,k,v['thigh_joint_span_mm'],'seams',max((i['max_mm'] for i in v['matched_seams']),default=0.),v['regions'].get('seatRear',{}).get('range'))
 (path/'measure.json').write_text(json.dumps(res,indent=2))
