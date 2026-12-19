exec(open('init.py').read())
me=B['shirt'].data
bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.00001)
print([(round(v.co.x*1000),round(v.co.y*1000),round(v.co.z*1000)) for v in bm.verts if v.is_boundary and v.co.z<1.17][:32])
print(len(me.vertices))
