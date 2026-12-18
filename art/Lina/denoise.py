"""Use the standalone Cycles denoiser where Blender was built without OIDN."""
import tempfile,subprocess
def render():
 exe=os.getenv('OIDN')
 if not exe:
  sc.cycles.use_denoising=getattr(bpy.app.build_options, 'openimagedenoise', False)
  bpy.ops.render.render(write_still=True)
  return
 with tempfile.TemporaryDirectory() as tmp:
  dest=sc.render.filepath
  sc.render.image_settings.file_format='OPEN_EXR'
  sc.render.filepath=tmp+'/linear.exr'
  bpy.ops.render.render(write_still=True)
  img=bpy.data.images.load(sc.render.filepath)
  w,h=img.size
  data=np.empty(h*w*4,'f');img.pixels.foreach_get(data)
  rgb=data.reshape(-1,4)[:,:3]
  with open(tmp+'/in.pfm','wb') as f:
   f.write(f'PF\n{w} {h}\n-1.0\n'.encode());f.write(rgb.tobytes())
  subprocess.run([exe,'--hdr',tmp+'/in.pfm','--threads','2','-o',tmp+'/out.pfm'],check=True)
  with open(tmp+'/out.pfm','rb') as f:
   for _ in range(3): f.readline()
   rgb[:]=.98*np.fromfile(f,'f').reshape(-1,3)+.02*rgb
  img.pixels.foreach_set(data)
  sc.render.filepath=dest
  sc.render.image_settings.file_format='PNG'
  img.save_render(dest,scene=sc)
  bpy.data.images.remove(img)
