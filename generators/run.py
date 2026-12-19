for file in ['core','pieces','jacket','more','campus']:exec(open(file+'.py').read())
print('bones',list(rig.pose.bones.keys())[:60],flush=True)
tree=mu.kdtree.KDTree(len(body.data.vertices))
for v in body.data.vertices:tree.insert(v.co,v.index)
tree.balance()
for k,(vs,fs,ms,uv) in D.items():
 me=b.data.meshes.new(k);me.from_pydata([(x/1000,-z/1000,h/1000) for x,z,h in vs],[],fs);me.update()
 ob=b.data.objects.new(k,me);s.collection.objects.link(ob)
 mats=list(dict.fromkeys(ms))
 for m in mats:me.materials.append(m)
 for p,m in zip(me.polygons,ms):p.material_index=mats.index(m);p.use_smooth=True
 uvlay=me.uv_layers.new()
 for l in me.loops:uvlay.data[l.index].uv=uv[l.vertex_index]
 for g in body.vertex_groups:ob.vertex_groups.new(name=g.name)
 for v in me.vertices:
  p=v.co.copy()
  if k=='Rider' and v.index<sleeveStart:p.x=max(-.125,min(.125,p.x))
  if k=='Haze' and v.index<body_end:p.x=max(-.121,min(.121,p.x))
  weights={}
  for _,i,d in tree.find_n(p,8):
   for g in body.data.vertices[i].groups:weights[g.group]=weights.get(g.group,0)+g.weight/(.002+d)
  for i,w in weights.items():ob.vertex_groups[i].add([v.index],w/sum(weights.values()),'REPLACE')
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.000004);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(me);bm.free()
 ob.parent=rig;ob.modifiers.new('One','ARMATURE').object=rig
exec(open('preview.py').read())
