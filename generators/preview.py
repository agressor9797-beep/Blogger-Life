for k in ['Noir','Rider','Riviera','Jade','Luna','Iris','Cloud','Jeans','Court']:B[k].hide_render=True
B['sneakers'].hide_render=True
g=body.vertex_groups.new(name='cover')
g.add([v.index for v in body.data.vertices if .87<v.co.z<1.035],1,'REPLACE')
mask=body.modifiers.new('coverage','MASK');mask.vertex_group=g.name;mask.invert_vertex_group=True
exec(open('export.py').read())
rig.data.pose_position='POSE'
for sign,k in [(1,'.L'),(-1,'.R')]:
 p=rig.pose.bones['UpperArm'+k];q=p.matrix.copy();r=mu.Matrix.Rotation(radians(sign*62),4,'Y')@q;r.translation=q.translation;p.matrix=r;b.context.view_layer.update()
render('draft',-19,.88,1.9,450,700)
for k in ['Haze','Muse','Stride']:
 for ob in s.objects:
  if ob.type=='MESH':ob.hide_render=ob.name!=k and not (k=='Court' and ob.name=='sneakers')
 z,scale={'Haze':(1.20,.85),'Muse':(.89,.59),'Stride':(.085,.405),'shirt':(1.22,.75),'sneakers':(.095,.38),'shorts':(.91,.53)}[k]
 render(k,17,z,scale,260,260)
