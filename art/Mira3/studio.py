import bpy as b, math, mathutils as mu, os,sys
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES';s.cycles.samples=4;s.cycles.use_denoising=False;s.cycles.max_bounces=2
s.world=b.data.worlds.new('Studio');s.world.color=(.32,.37,.45)
def aim(o,p,t):
 o.location=p;o.rotation_euler=(mu.Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
for p,c,w,d in [((-1.4,-2,2),(1,.87,.78),115,1.5),((1,-1.7,.8),(.76,.88,1),50,1.3),((.8,1,1.6),(.6,.9,1),120,.9),((-1,1,.4),(1,.76,.58),65,1.1)]:
 b.ops.object.light_add(type='AREA');o=b.context.object;aim(o,p,(0,0,.4));o.data.energy=w;o.data.color=c;o.data.shape='DISK';o.data.size=d
b.ops.object.camera_add();cam=b.context.object;s.camera=cam;cam.data.type='ORTHO'
def render(name,a=0,z=0,h=2,w=500,y=1000):
 aim(cam,(4*math.sin(math.radians(a)),-4*math.cos(math.radians(a)),z),(0,0,z));s.render.resolution_x=w;s.render.resolution_y=y;cam.data.ortho_scale=h;s.render.filepath=os.path.abspath(name+'.png');b.ops.render.render(write_still=True)
b.ops.import_scene.gltf(filepath=os.path.abspath('source.glb'));o=b.context.object;m=o.data
for f in m.polygons:f.use_smooth=True
