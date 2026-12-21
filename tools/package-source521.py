#!/usr/bin/env python3
"""Archive one immutable source snapshot, excluding import artifacts and keys."""
import argparse, hashlib, zipfile
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('source',type=Path);p.add_argument('output',type=Path)
a=p.parse_args()
root=a.source.resolve(); out=a.output.resolve()
if out.is_relative_to(root): p.error('Output must be outside of source')
exclude={'.git','.godot','__pycache__','.pytest_cache','build-adaptive521','keys'}
blocked={'.p12','.jks','.keystore','.pem','.key','.apk','.pyc','.tmp'}
prefix='Atelier-Adaptive-52.1'
manifest=[]
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=5) as z:
    for f in sorted(root.rglob('*')):
        r=f.relative_to(root)
        if exclude.intersection(r.parts) or f.suffix.lower() in blocked or f.name in ['SHA256-521.txt','export_credentials.cfg']: continue
        if f.is_symlink(): raise ValueError(f'Unexpected symlink: {r}')
        if not f.is_file(): continue
        d=hashlib.file_digest(f.open('rb'),'sha256').hexdigest()
        z.write(f,f'{prefix}/{r.as_posix()}')
        manifest.append(f'{d}  {r.as_posix()}')
    z.writestr(prefix+'/SHA256-521.txt','\n'.join(manifest)+'\n')
print(f'{len(manifest)} source files')
