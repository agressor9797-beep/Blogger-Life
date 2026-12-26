import zipfile,pathlib,shutil
base=zipfile.ZipFile('base.zip'); out=zipfile.ZipFile('Atelier-85-Rust-Core-Source.zip','w',zipfile.ZIP_DEFLATED,compresslevel=2)
root=pathlib.Path('source'); files={}
for prefix in ['project','core','qa/rust85','licenses']:
 for p in (root/prefix).rglob('*'):
  if p.is_file():files[p.relative_to(root).as_posix()]=p
for name in ['build.sh','layout.py','README-RUST85-RU.md','SHA256-85.txt']:
 p=root/name
 if p.exists():files[name]=p
for info in base.infolist():
 key=info.filename.split('/',1)[1]
 if not key or key in files:continue
 with base.open(info) as a,out.open('Atelier-Rust-85/'+key,'w') as b:shutil.copyfileobj(a,b,1048576)
for key,p in files.items():out.write(p,'Atelier-Rust-85/'+key)
out.close()
with zipfile.ZipFile('Atelier-85-Rust-Core-Source.zip') as z:assert z.testzip() is None
