exec(open('common.py').read())
bm=bmesh.new();bm.from_mesh(m);print('nonmanifold',sum(not e.is_manifold for e in bm.edges),flush=True);bm.free()
mat=b.data.materials.new('Draft');mat.use_nodes=True;nt=mat.node_tree;w=nt.nodes.new('ShaderNodeWireframe');w.inputs[0].default_value=.00038
mix=nt.nodes.new('ShaderNodeMixRGB');mix.inputs[1].default_value=(.09,.21,.23,1);mix.inputs[2].default_value=(.002,.01,.01,1);nt.links.new(w.outputs[0],mix.inputs[0]);nt.links.new(mix.outputs[0],nt.nodes['Principled BSDF'].inputs[0]);m.materials.clear();m.materials.append(mat)
s.cycles.samples=4;render('fit',20,0,2,440,990)
