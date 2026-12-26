"""Generate One's neutral body material and underwear contact surfaces.
Run with NumPy, SciPy and Pillow. Use the #59 project/data directory as input,
never the destination. The rig, silhouette control channels and UV charts outside the replaced neckline are retained.
"""
import base64
import hashlib
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt
from sculpt_atelier38 import GLB, norm, gate as S, gauss as G

src, dest = map(Path, sys.argv[1:])
assert src.resolve() != dest.resolve()
assert hashlib.sha256((src/'one.glb').read_bytes()).hexdigest() == 'd172ccc21102c55fd3b90267f01a9eb01507333aa05846b5f250df21ae1f204a'
g = GLB(src/'one.glb')
primitive = g.doc['meshes'][next(n['mesh'] for n in g.doc['nodes'] if n['name']=='body')]['primitives'][0]
attrs = primitive['attributes']
xyz = g.acc(attrs['POSITION'])
uv = g.acc(attrs['TEXCOORD_0']).astype(float)
tri = g.acc(primitive['indices']).reshape(-1,3)
normal = g.acc(attrs['NORMAL'])

def breast_surface(x,y):
    # Interpolate centreline and outer profiles measured inside the fitted cup.
    from scipy.interpolate import PchipInterpolator
    levels=[1.125,1.15,1.17,1.19,1.21,1.23,1.25,1.27,1.29,1.31,1.33]
    centre=PchipInterpolator(levels,[.099,.098,.097,.092,.084,.080,.078,.075,.073,.071,.066])
    side=PchipInterpolator(levels,[.094,.101,.110,.124,.125,.119,.110,.096,.082,.070,.062])
    return centre(y)+(side(y)-centre(y))*(1-G(x/.042))/.878

def replace_bridge():
    global xyz,uv,tri,normal,chart_centre,chart_radius
    from scipy.spatial import Delaunay, cKDTree
    from scipy.interpolate import RBFInterpolator
    from PIL import ImageDraw
    # The old bra bridge is an actual folded handle in the mesh. Remove it
    # as a single piece, including the inside faces. Weld for adjacency only.
    v,first,ids=np.unique(xyz,axis=0,return_index=True,return_inverse=True)
    ids=ids.ravel()
    f=ids[tri]
    x,y,z=v.T
    cut=(((x/.061)**2+((y-1.228)/.086)**2<1)&(z>.033))[f].any(1)
    def edges(t):
        return np.sort(np.stack((t.ravel(),np.roll(t,1,1).ravel()),1),axis=1)
    e,n=np.unique(edges(f[cut]),axis=0,return_counts=True)
    border=e[n==1]
    ring=np.unique(border)
    boundary=np.searchsorted(ring,border)
    r=v[ring].astype(float)
    a,b=r[boundary,:2].transpose(1,0,2)
    assert np.all(np.bincount(boundary.ravel())==2)
    def inside(p):
        x,y=p.T[:,:,None]
        h,k=a.T
        u,w=b.T
        crossings=((k>y)!=(w>y)) & (x<h+(u-h)*(y-k)/(w-k+1.e-16))
        return crossings.sum(1)%2==1
    # Staggered grid, with a guard circle on each border edge to keep the
    # original seam in the triangulation. No T junctions, no double surface.
    y,x=np.mgrid[-22:23,-17:18]
    grid=np.stack(((x+.5*(y%2))*.0046,1.228+y*.004),2).reshape(-1,2)
    d=np.linalg.norm(grid[:,None,:]-(a+b)*.5,axis=2)
    pts=grid[inside(grid)&(d>np.maximum(.0036,np.linalg.norm(a-b,axis=1)*.52)).all(1)]
    planar=np.vstack((r[:,:2],pts))
    patch=Delaunay(planar).simplices
    patch=patch[inside(planar[patch].mean(1))]
    ed,num=np.unique(edges(patch),axis=0,return_counts=True)
    assert np.array_equal(ed[num==1],boundary) and num.max()==2
    assert len(planar)+len(patch)-len(ed)==1
    # Ease the depth residual of the boundary to zero inside the patch.
    residual=RBFInterpolator(r[:,:2],r[:,2]-breast_surface(*r[:,:2].T),smoothing=.000025)
    def surface(xy):
        return breast_surface(*xy.T)+residual(xy)*S(.55,1,(xy[:,0]/.061)**2+((xy[:,1]-1.228)/.086)**2)
    depth=surface(pts)
    patch_v=np.vstack((r,np.column_stack((pts,depth))))
    h=.0001
    slope=[(surface(pts-step)-surface(pts+step))/(2*h) for step in np.eye(2)*h]
    # Match the adjacent artist normals over a narrow transition at the seam.
    original=normal[first[ring]]
    near_dist,near_id=cKDTree(r[:,:2]).query(pts,k=5)
    edge_n=norm((original[near_id]*G(near_dist[:,:,None]/.014)).sum(1))
    inner_n=norm(np.column_stack((*slope,np.ones(len(pts)))))
    blend=S(.43,1.,(pts[:,0]/.061)**2+((pts[:,1]-1.228)/.086)**2)
    patch_n=np.vstack((original,norm(inner_n+(edge_n-inner_n)*blend[:,None])))
    outer=tri[~cut]
    keep,index=np.unique(outer,return_inverse=True)
    # Reserve a separate UV island in unoccupied atlas space.
    occupied=Image.new('L',(1024,1024))
    draw=ImageDraw.Draw(occupied)
    for face in (uv[outer]*1024).astype(int):
        draw.polygon(face.ravel().tolist(),fill=1)
    space=distance_transform_edt(np.pad(np.array(occupied)==0,1))[1:-1,1:-1]
    cy,cx=np.unravel_index(space.argmax(),space.shape)
    chart=(np.array([cx+.5,cy+.5])+(planar-[0,1.228])*space.max()*8.)/1024
    chart_centre=np.array([cx+.5,cy+.5])/1024
    chart_radius=space.max()/1024
    print('UV radius' ,space.max(),'patch triangles',cut.sum(),'->',len(patch))
    assert space.max()>18
    # Preserve exact weights at the seam. Interpolate the four strongest
    # influences per new vertex from the nearby original skin.
    joints=g.acc(attrs['JOINTS_0'])
    weights=g.acc(attrs['WEIGHTS_0'])
    dist,near=cKDTree(xyz).query(patch_v[len(r):],k=12)
    influence=G(dist/.019)
    table=np.zeros((len(pts),int(joints.max())+1))
    for k in range(4):
        np.add.at(table,(np.arange(len(pts))[:,None],joints[near,k]),weights[near,k]*influence)
    bones=np.argsort(-table,axis=1)[:,:4]
    amount=np.take_along_axis(table,bones,axis=1)
    amount/=amount.sum(1)[:,None]
    data={'POSITION':patch_v,'NORMAL':patch_n,'TEXCOORD_0':chart,'TEXCOORD_1':chart,
          'JOINTS_0':np.vstack((joints[first[ring]],bones)),
          'WEIGHTS_0':np.vstack((weights[first[ring]],amount))}
    updates={}
    def change(i,values):
        ac=g.doc['accessors'][i]
        ac['count']=len(values)
        if 'min' in ac:ac.update(min=values.min(0).tolist(),max=values.max(0).tolist())
        updates[ac['bufferView']]=values.tobytes()
    for key,i in attrs.items():
        old=g.acc(i)
        change(i,np.vstack((old[keep],data[key])).astype(old.dtype))
    for target in primitive['targets']:
        for i in target.values():
            old=g.acc(i)
            assert not np.any(old)
            change(i,np.zeros((len(keep)+len(planar),3),old.dtype))
    new_faces=np.vstack((index.reshape(-1,3),patch+len(keep)))
    assert new_faces.max()<65536
    change(primitive['indices'],new_faces.astype(tri.dtype).reshape(-1,1))
    repack(updates)
    xyz=g.acc(attrs['POSITION'])
    uv=g.acc(attrs['TEXCOORD_0']).astype(float)
    tri=g.acc(primitive['indices']).reshape(-1,3)
    normal=g.acc(attrs['NORMAL'])

def shape(q):
    x,y,z=q.T
    u=abs(x)
    # Clear the gusset along its U-shaped curve. Keep both thigh roots and sit bones.
    saddle=G(x/.035)*G((y-.839)/.045)
    z-=.0038*saddle*np.tanh(z/.042)
    y=y+.0028*saddle*G((z+.016)/.069)
    # Blend gluteal fold into the thigh and ease the centre under the rear binding.
    rear=S(.029,.095,-z)
    z+=rear*(.004*G(x/.026)*G((y-.878)/.058)
             -.003*G((u-.078)/.058)*G((y-.814)/.055))
    return np.stack((x,y,z),axis=1)

def sculpt():
    p=xyz.astype(float)
    q=shape(p)
    h=.00005
    j=np.stack([(shape(p+d)-shape(p-d))/(2*h) for d in np.eye(3)*h],axis=2)
    assert np.linalg.det(j).min()>.10
    n=norm(np.linalg.solve(j.transpose(0,2,1),normal[:,:,None])[:,:,0])
    x,y,z=p.T
    # Smooth the line where the old brief was joined to the upper thighs.
    # Average only nearby normals on the same side of the leg.
    from scipy.spatial import cKDTree
    band=S(.68,.77,y)*(1-S(.945,1.025,y))*S(.018,.056,abs(x))
    indices=np.where(band>.001)[0]
    dist,neigh=cKDTree(q).query(q[indices],32)
    weights=G(dist/.019)*S(.18,.8,(n[neigh]*n[indices,None]).sum(2))
    avg=norm((weights[:,:,None]*n[neigh]).sum(1))
    n[indices]=norm(n[indices]+(avg-n[indices])*(.84*band[indices,None]))
    assert np.isfinite(n).all()
    xyz[:]=q
    normal[:]=n
    def area(v):
        a,b,c=v[tri].transpose(1,0,2)
        return np.linalg.norm(np.cross(b-a,c-a),axis=1)
    assert (area(q)[area(p)>1.e-10]>1.e-12).all()
    g.doc['accessors'][attrs['POSITION']].update(min=xyz.min(0).tolist(),max=xyz.max(0).tolist())

def bake_positions(size):
    # Recover bind-space coordinates per atlas texel with barycentric interpolation.
    # Include a padded gutter so a mip sample never reads an old strap at a UV cut.
    atlas=np.zeros((size,size,3),np.float32)
    pixel=uv*size-.5
    for face in tri:
        a,b,c=pixel[face]
        e,f=b-a,c-a
        det=e[0]*f[1]-e[1]*f[0]
        if abs(det)<1.e-8:continue
        lo=np.maximum(np.ceil(np.minimum(np.minimum(a,b),c)).astype(int),0)
        hi=np.minimum(np.floor(np.maximum(np.maximum(a,b),c)).astype(int)+1,size)
        if (hi<=lo).any():continue
        y,x=np.ogrid[lo[1]:hi[1],lo[0]:hi[0]]
        u=((x-a[0])*f[1]-(y-a[1])*f[0])/det
        v=(e[0]*(y-a[1])-e[1]*(x-a[0]))/det
        inside=(u>=0)&(v>=0)&(u+v<=1)
        p,q,r=xyz[face]
        tile=atlas[lo[1]:hi[1],lo[0]:hi[0]]
        tile[inside]=p+(q-p)*u[inside,None]+(r-p)*v[inside,None]
    gap=atlas[:,:,1]==0
    nearest=distance_transform_edt(gap,return_distances=False,return_indices=True)
    atlas[gap]=atlas[nearest[0][gap],nearest[1][gap]]
    return atlas

def bake_material():
    updates={}
    for image in g.doc['images'][:3]:
        vi=image['bufferView']
        view=g.doc['bufferViews'][vi]
        start=view['byteOffset']
        buf=bytes(g.bin[start:start+view['byteLength']])
        pixels=np.array(Image.open(io.BytesIO(buf)))
        x,y,z=bake_positions(len(pixels)).transpose(2,0,1)
        upper=S(1.105,1.153,y)*(1-S(1.298,1.343,y))*(1-S(.151,.195,abs(x)))
        lower=S(.655,.713,y)*(1-S(1.017,1.042,y))
        # The new island occupies a formerly transparent gutter. Author its
        # whole footprint including filter guard, even above/below the old bra.
        iy,ix=np.ogrid[:len(pixels),:len(pixels)]
        centre=chart_centre*len(pixels)-.5
        guard=(ix-centre[0])**2+(iy-centre[1])**2<(.91*chart_radius*len(pixels))**2
        w=upper+lower
        w[guard]=1.
        if pixels.shape[2]==4:pixels[guard,3]=255
        if image['name']=='diffuse_body':
            # Linear interpolation of measured sRGB swatches on adjacent clean skin.
            warm=S(.797,1.032,y)*(1-S(1.154,1.308,y))
            blush=G((y-1.235)/.071)*G((abs(x)-.066)/.072)*S(.01,.08,z)
            material=np.stack((185+blush,158-3*warm-blush,147-6*warm-1.5*blush),2)
        elif image['name']=='roughness_body':
            material=np.array([255,155,255])
        else:
            material=np.array([128,128,255])
        pixels[:,:,:3]=np.rint(pixels[:,:,:3]*(1-w[:,:,None])+material*w[:,:,None])
        data=io.BytesIO()
        Image.fromarray(pixels).save(data,'PNG')
        updates[vi]=data.getvalue()
        (dest/('one_'+image['name']+'.png')).write_bytes(updates[vi])
    repack(updates)

def repack(updates):
    binary=bytearray()
    for vi,view in enumerate(g.doc['bufferViews']):
        start=view.get('byteOffset',0)
        blob=updates.get(vi,g.bin[start:start+view['byteLength']])
        binary.extend(bytes(-len(binary)%4))
        view.update(byteOffset=len(binary),byteLength=len(blob))
        binary.extend(blob)
    binary.extend(bytes(-len(binary)%4))
    g.bin=binary
    g.doc['buffers'][0]['byteLength']=len(binary)

def tailor(name):
    path=Path('linen')/(name+'.json')
    doc=json.loads((src/path).read_text())
    stream=bytearray(base64.b64decode(doc['stream']))
    count=struct.unpack_from('<I',stream)[0]
    v=np.frombuffer(stream,'<f4',count*18,8).reshape(count,18)
    x,y,z=v[:,:3].T.copy()
    # Widen only the front and underside of the continuous, double-sided gusset.
    inset=(1-S(.852,.904,y))*S(-.096,-.027,z)
    v[:,0]*=1+.22*inset
    v[:,1]-=.0014*inset
    v[:,2]+=.002*inset*S(.01,.054,z)
    v[:,3]/=1+.22*inset
    v[:,3:6]=norm(v[:,3:6])
    doc['stream']=base64.b64encode(stream).decode('ascii')
    (dest/path).write_text(json.dumps(doc,separators=(',',':')))

(dest/'linen').mkdir(parents=True,exist_ok=True)
replace_bridge()
sculpt()
bake_material()
g.save(dest/'one.glb')
for name in ['Satin','SatinTucked']:tailor(name)
