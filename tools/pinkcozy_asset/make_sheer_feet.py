"""Offline sock-last cutting: preserve heel/ankle and sole, replace independent toe/nail lobes
with a single tensioned closed forefoot. Units are the source's mm, no skeleton/IK edits.
Generated from One's already licensed feet, never drawn together with original toes.
"""
from pathlib import Path
import numpy as np,json
from scipy.spatial import ConvexHull
from collections import defaultdict, Counter
ROOT=Path(__file__).resolve().parent

def knit_section(src):
    side=src[0]; a=np.asarray(src[2]); a[:,:3]=np.round(a[:,:3],6); t=np.asarray(src[3]).reshape(-1,3)
    p=a[:,:3]; n=a[:,3:]; CUT=70.12345; q=p[:,2]-CUT
    positions=[]; normals=[]; uv={}; faces=[]; bands=[]; sources=[]
    def add(key,po,no,known=False):
        if key in uv:return uv[key]
        i=len(positions);uv[key]=i;positions.append(po);normals.append(no);sources.append(known);return i
    def orig(i):
        return add(('i',int(i)),p[i],n[i],True)
    def cross(i,j):
        k=float(q[i]/(q[i]-q[j]));no=n[i]*(1-k)+n[j]*k
        return add(('cross',min(i,j),max(i,j)),p[i]+(p[j]-p[i])*k,no/np.linalg.norm(no),False)
    for tri in t:
        seq=[]; new=[]
        for i,j in zip(tri,np.roll(tri,-1)):
            if q[i]<0:seq.append(orig(i))
            if (q[i]<0)!=(q[j]<0):
                k=cross(i,j);seq.append(k);new.append(k)
        if len(new)==2:bands.append(new)
        for k in range(1,len(seq)-1):faces.append([seq[0],seq[k],seq[k+1]])
    adj=defaultdict(list)
    for i,j in bands: adj[i].append(j);adj[j].append(i)
    assert all(len(v)==2 for v in adj.values())
    ring=[bands[0][0]]
    while True:
        candidates=[j for j in adj[ring[-1]] if len(ring)==1 or j!=ring[-2]]; nxt=candidates[0]
        if nxt==ring[0]:break
        assert nxt not in ring;ring.append(nxt)
    assert len(ring)==len(adj)
    b0=np.array([positions[i] for i in ring]); poly0=b0[:,:2]
    # Convert the irregular cut ring to angular rays; order must, and does, follow the exterior.
    ctr0=.5*(poly0.min(0)+poly0.max(0)); ctr0[1]=max(ctr0[1]*.83,8.)
    dirs=poly0-ctr0; dirs/=np.linalg.norm(dirs,axis=1,keepdims=True)
    # Convex hull is a tensioned stocking last only ahead of the metatarsal heads.
    # Joining to the actual sole behind avoids inflating heel, instep, ankle or relative floor height.
    hp=np.vstack([p[p[:,2]>=CUT],b0]); hull=ConvexHull(hp); eq=hull.equations
    edges=np.unique(np.sort(np.concatenate([hull.simplices[:,[0,1]],hull.simplices[:,[1,2]],hull.simplices[:,[2,0]]]),axis=1),axis=0)
    index0=ring.copy(); ztip=hp[:,2].max(); lastz=CUT; origN=len(faces)
    arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[poly0,poly0[:1]],axis=0),axis=1))]
    chosen=np.unique(np.clip(np.searchsorted(arc,np.linspace(0,arc[-1],45)[:-1]),0,len(arc)-2)).tolist()
    assert chosen[0]==0
    fullring=True
    nd=np.array([normals[i] for i in index0]); denom=np.sum(nd[:,:2]*dirs,axis=1)
    travel=dirs*np.clip(-nd[:,2]/np.maximum(.17,denom),-.9,.9)[:,None]
    radial_grid=None
    for z in np.unique(np.r_[np.linspace(CUT+1.5,ztip-5,15),ztip-3,ztip-1.6,ztip-.65]):
        e=edges[(hp[edges[:,0],2]-z)*(hp[edges[:,1],2]-z)<0]
        s=hp[e[:,0]];end=hp[e[:,1]];sec=s+(end-s)*((z-s[:,2])/(end[:,2]-s[:,2]))[:,None]
        hull2=ConvexHull(sec[:,:2]);polygon=sec[hull2.vertices,:2]
        # True polygon centroid in x/y, not bounding box (which may lie outside an oblique toe tip).
        center=polygon.mean(0)
        if z-CUT<18:center=ctr0*(1-(z-CUT)/18)+center*(z-CUT)/18
        # Find max safe radial intersection for each angular sample.
        top=-(eq[:,3]+eq[:,2]*z+eq[:,:2]@center)
        denom=dirs@eq[:,:2].T
        r=np.min(np.where(denom>1e-10,top[None,:]/np.maximum(denom,1e-18),np.inf),axis=1)
        assert np.all(r>0),r.min()
        pts=center+r[:,None]*dirs
        # A fine sheathed toe wall (~0.30–0.55 mm). No padding under the sole.
        blend=np.clip((z-CUT)/18,0,1);blend=blend*blend*(3-2*blend)
        pts=(1-blend)*(poly0+(z-CUT)*travel)+blend*pts
        pts+=.44*blend*dirs
        pts[:,1]=np.maximum(.5,pts[:,1])
        new=[]
        narrow=fullring
        subset=chosen if narrow else range(len(pts))
        for x,y in pts[subset,:]:
            new.append(len(positions));positions.append(np.array([x,y,z]));normals.append(np.zeros(3));sources.append(False)
        if narrow:
            for j,lo in enumerate(chosen):
                k=(j+1)%len(chosen);end=chosen[j+1] if j+1<len(chosen) else len(ring)
                mid=(lo+end)//2
                for it in range(lo,mid):faces.append([ring[it],ring[(it+1)%len(ring)],new[j]])
                faces.append([ring[mid%len(ring)],new[k],new[j]])
                for it in range(mid,end):faces.append([ring[it],ring[(it+1)%len(ring)],new[k]])
            dirs=dirs[chosen,:];poly0=poly0[chosen,:];travel=travel[chosen,:];fullring=False
        else:
            for i in range(len(ring)):
                j=(i+1)%len(ring);faces.extend([[ring[i],ring[j],new[j]],[ring[i],new[j],new[i]]])
        ring=new;lastz=z
    cap=len(positions); tip=p[np.argmax(p[:,2])].copy();tip[2]+=.35
    positions.append(tip);normals.append(np.zeros(3));sources.append(False)
    for i in range(len(ring)):faces.append([ring[i],ring[(i+1)%len(ring)],cap])
    verts=np.array(positions);tri=np.array(faces)
    # Match the source mesh's Godot traversal winding. Normals are supplied explicitly.
    dd=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]);orient=np.sign(np.median(np.sum(dd*n[t[:,0]],axis=1)))
    # Match directions by checking shared cut edges: all directed interior edges should cancel.
    cutset=set(index0)
    edges0=set((int(x),int(y)) for row in tri[:origN] for x,y in zip(row,np.roll(row,-1)) if x in cutset and y in cutset)
    if (index0[0],index0[1]) in edges0:tri[origN:]=tri[origN:,::-1]
    incid=Counter(tuple(sorted((int(x),int(y)))) for row in tri for x,y in zip(row,np.roll(row,-1)))
    boundaries=[key for key,v in incid.items() if v!=2]
    assert all(verts[list(edge),2].max()<CUT for edge in boundaries), 'unsealed toe'
    assert all(v in (1,2) for v in incid.values())
    nn=np.cross(verts[tri[:,1]]-verts[tri[:,0]],verts[tri[:,2]]-verts[tri[:,0]])*orient
    aa=np.zeros_like(verts)
    for j in range(3):np.add.at(aa,tri[:,j],nn)
    aa/=np.maximum(np.linalg.norm(aa,axis=1,keepdims=True),1e-8)
    # Gentle normalized adjacency smoothing of forefoot normal field only. Keep pinned ankle and original heel intact.
    from scipy.sparse import coo_matrix
    ax0=np.concatenate([tri[:,0],tri[:,1],tri[:,2]]);ax1=np.concatenate([tri[:,1],tri[:,2],tri[:,0]])
    graph=coo_matrix((np.ones(len(ax0)*2),(np.r_[ax0,ax1],np.r_[ax1,ax0])),shape=(len(verts),len(verts))).tocsr()
    w=np.clip((verts[:,2]-CUT+12)/45.,0,1)[:,None]
    for _ in range(5):
        neighbours=graph@aa;neighbours/=np.maximum(np.linalg.norm(neighbours,axis=1,keepdims=True),1e-8)
        aa=aa*(1-.53*w)+neighbours*.53*w;aa/=np.maximum(np.linalg.norm(aa,axis=1,keepdims=True),1e-8)
    orig_n=np.array(normals);mix=np.clip((verts[:,2]-CUT+4)/9,0,1)[:,None]
    norm=aa*mix+orig_n*(1-mix);norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-8)
    norm[verts[:,2]<CUT-5]=orig_n[verts[:,2]<CUT-5]
    output=np.hstack((verts,norm)).round(6)
    return [side,0,output.tolist(),tri.ravel().tolist()],{'side':side,'vertices':len(verts),'triangles':len(tri),'toe_open_edges':0,'sole_min_mm':round(verts[:,1].min(),4),'bare_original_sole_min_mm':round(p[:,1].min(),4),'seam_vertices':len(index0),'toebox_thickness_mm':.44}
if __name__=='__main__':
    import argparse,hashlib
    c=argparse.ArgumentParser(description="Build snug nylon foot envelopes from the game's current feet.json; no body/rig edits.")
    c.add_argument("feet",type=Path);c.add_argument("output",type=Path);c.add_argument("report",type=Path);args=c.parse_args()
    data=json.loads(args.feet.read_text()); result=[];reports=[]
    for src in data:
        if src[1]!=0:continue
        one,report=knit_section(src);result.append(one);reports.append(report)
    args.output.write_text(json.dumps(result,separators=(',',':')))
    args.report.write_text(json.dumps({"source_feet_sha256":hashlib.sha256(args.feet.read_bytes()).hexdigest(),"output_json_sha256":hashlib.sha256(args.output.read_bytes()).hexdigest(),"feet":reports},indent=2));print(reports)
