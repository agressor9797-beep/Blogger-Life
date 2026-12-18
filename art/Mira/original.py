exec(open('studio.py').read())
s.world.color=(.055,.084,.103);s.cycles.samples=10
for ob in s.objects:
 if ob.type=='LIGHT':ob.data.energy*=.74
s.view_settings.look='AgX - Medium High Contrast'
mat=b.data.materials.new('Clay');mat.use_nodes=True;mat.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.38,.38,.38,1);m.materials.append(mat)
render('clay',0,0,2,660,1320)
