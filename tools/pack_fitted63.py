#!/usr/bin/env python3
"""Losslessly repack Godot 4 RSRC / RSCC ArrayMesh as native 1 MiB Zstd chunks.
No additional Android decoder/storage permissions/cache or vertex quantization.
Run after bake_legacy63.gd; original authoring JSON / GLB remains in source.
"""
import pathlib,struct,subprocess,sys
def pack(path):
    src=path.read_bytes()
    if src[:4]==b'RSCC':
        mode,chunk,length=struct.unpack_from('<III',src,4); assert mode==2
        n=length//chunk+1; sizes=struct.unpack_from('<'+'I'*n,src,16)
        p=16+n*4; items=[]
        for size in sizes:
            items.append(src[p:p+size]);p+=size
        data=subprocess.check_output(['zstd','-qdc'],input=b''.join(items))
        assert len(data)==length and src[p:]==b'RSCC'
    else:
        assert src[:4]==b'RSRC';data=src[4:]
    # At most 4 MiB uncompressed decode scratch; keeps whole-object morph deltas local.
    block=min(4*1024*1024,len(data)+1)
    chunks=[subprocess.check_output(['zstd','-q','-17','-c'],input=data[i*block:i*block+block]) for i in range(len(data)//block+1)]
    out=b'RSCC'+struct.pack('<III',2,block,len(data))+struct.pack('<'+'I'*len(chunks),*[len(c) for c in chunks])+b''.join(chunks)+b'RSCC'
    tmp=path.with_suffix('.tmp');tmp.write_bytes(out);tmp.replace(path)
    print(path.name,len(src),len(out),flush=True)
if __name__=='__main__':
    for name in sorted(pathlib.Path(sys.argv[1]).glob('*.res')):pack(name)
