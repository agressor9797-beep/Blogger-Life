"""Standard Intel Open Image Denoise on native Cycles beauty, albedo and normal passes.
The unfiltered Blender PNG is retained alongside EXR passes for precise verification."""
from pathlib import Path
import bpy
import numpy as np
import subprocess
HERE=Path(__file__).resolve().parent
def enable(sc,folder,prefix):
    sc.use_nodes=True;nt=sc.node_tree;nt.nodes.clear();rl=nt.nodes.new('CompositorNodeRLayers')
    vl=sc.view_layers[0];vl.cycles.denoising_store_passes=True
    vl.use_pass_normal=True;vl.use_pass_diffuse_color=True
    for _ in range(2):sc.view_layers[0].update()
    comp=nt.nodes.new('CompositorNodeComposite');nt.links.new(rl.outputs['Image'],comp.inputs[0])
    node=nt.nodes.new('CompositorNodeOutputFile');node.base_path=str(folder);node.format.file_format='OPEN_EXR';node.format.color_mode='RGB';node.format.color_depth='32';node.format.exr_codec='ZIP'
    for channel,socket in [('hdr','Image'),('alb','Denoising Albedo'),('nrm','Denoising Normal')]:
        if channel=='hdr':slot=node.file_slots[0]
        else:
            node.file_slots.new(channel);slot=node.file_slots[-1]
        slot.path=prefix+'-'+channel+'-'
        nt.links.new(rl.outputs[socket],node.inputs[len(node.inputs)-1 if channel!='hdr' else 0])
def to_pfm(exr,pfm):
    im=bpy.data.images.load(str(exr),check_existing=False);w,h=im.size[:];nc=im.channels
    px=np.empty(w*h*nc,'f');im.pixels.foreach_get(px);rgb=np.ascontiguousarray(px.reshape(h,w,nc)[:,:,:3],dtype='<f4')
    bpy.data.images.remove(im)
    with open(pfm,'wb') as f:f.write(f'PF\n{w} {h}\n-1.0\n'.encode('ascii'));rgb.tofile(f)
    return w,h
def apply(sc,folder,prefix,final):
    exe=next((HERE/'tooling').glob('oidn-*/bin/oidnDenoise'))
    pfms={}
    for channel in ('hdr','alb','nrm'):
        exr=folder/(prefix+'-'+channel+f'-{sc.frame_current:04d}.exr')
        pfm=folder/(prefix+'-'+channel+'.pfm');w,h=to_pfm(exr,pfm);pfms[channel]=pfm
    out=folder/(prefix+'-clean.pfm')
    args=[str(exe),'-d','cpu','--hdr',str(pfms['hdr']),'--alb',str(pfms['alb']),'--nrm',str(pfms['nrm']),'--threads','6','--quality','high','-o',str(out)]
    subprocess.run(args,check=True)
    with open(out,'rb') as f:
        assert f.readline().strip()==b'PF'
        a,b=map(int,f.readline().split());scale=float(f.readline())
        assert a==w and b==h
        rgb=np.fromfile(f,'<f4' if scale<0 else '>f4').reshape(h,w,3)
    im=bpy.data.images.new('Cycles radiance / denoised '+prefix,width=w,height=h,alpha=True,float_buffer=True)
    rgba=np.ones((h,w,4),dtype='f');rgba[:,:,:3]=rgb;im.pixels.foreach_set(rgba.ravel());im.update()
    im.save_render(filepath=str(final),scene=sc);bpy.data.images.remove(im)
    # PFM is a transient interchange; pass EXRs and original Blender still retained in raw/.
    for f in [out]+list(pfms.values()):f.unlink(missing_ok=True)
