from pathlib import Path
import zipfile, subprocess
root=Path('src')
files=set(subprocess.check_output(['git','-C',str(root),'ls-files','-z']).decode().rstrip('\0').split('\0'))
prefix='Blogger-Life-Atelier-92-Windows/'
name='Blogger-Life-Atelier-92-Windows-Source.zip'
with zipfile.ZipFile('base.zip') as archive, zipfile.ZipFile(name,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=1) as z:
 for info in archive.infolist():
  f=info.filename.split('/',1)[1]
  if info.is_dir() or f in files or f.startswith('project/'):continue
  assert '..' not in f.split('/') and not f.startswith('/')
  z.writestr(prefix+f,archive.read(info))
 for f in sorted(files):z.write(root/f,prefix+f)
with zipfile.ZipFile(name) as z:
 assert z.testzip() is None
 assert len([n for n in z.namelist() if n.endswith('.blend')])==17
 assert len(set(z.namelist()))==len(z.namelist())
 for f in files:assert z.read(prefix+f)==(root/f).read_bytes(),f
 print(len(files),'repository files verified, 17 Blender files')
