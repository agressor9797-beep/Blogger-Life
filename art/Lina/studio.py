group('06  •  Studio')
sc.render.engine='CYCLES'
sc.cycles.samples=6
sc.cycles.max_bounces=3
sc.cycles.use_denoising=False
sc.render.resolution_percentage=100
sc.world=bpy.data.worlds.new("Pearl");sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(.56,.6,.74,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.46
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
def point(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for name,loc,power,color,size in [('Silk',(-80,-105,212),211000,(1,.84,.74),108),('Fill',(82,-78,141),71000,(.82,.91,1),90),('Rim',(58,40,204),232000,(1,.81,.65),69),('Strip',(-69,27,131),142000,(.55,.84,1),67)]:
 data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='DISK';data.size=size
 l=bpy.data.objects.new(name,data);col.objects.link(l);l.location=loc;point(l,(0,0,139))
camera=bpy.data.cameras.new('Portrait');camera.type='ORTHO';sc.camera=cam=bpy.data.objects.new('Camera',camera);col.objects.link(cam)
def view(theta,z,size):
 cam.location=(320*sin(theta),-320*cos(theta),z+6);point(cam,(0,0,z));camera.ortho_scale=size
view(.28,155,42)
# Camera-only background, independent from ambient illumination
nodes=sc.world.node_tree.nodes;wire=sc.world.node_tree.links.new
ray=nodes.new("ShaderNodeLightPath")
mixnode=nodes.new('ShaderNodeMixShader')
flat=nodes.new('ShaderNodeBackground');flat.inputs[0].default_value=(.024,.057,.068,1)
wire(ray.outputs[0],mixnode.inputs[0]);wire(nodes.get('Background').outputs[0],mixnode.inputs[1]);wire(flat.outputs[0],mixnode.inputs[2])
wire(mixnode.outputs[0],nodes.get('World Output').inputs[0])
