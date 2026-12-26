from pathlib import Path
import zipfile
prefix='Atelier-Motion-84/'
with zipfile.ZipFile('base.zip') as old,zipfile.ZipFile('Atelier-Motion-84-Source.zip','w',8,compresslevel=1) as out:
 for n in old.namelist():
  k=n.split('/',1)[1]
  if k.startswith('project/'):
   assert (Path('clean')/k[8:]).exists(), k
  elif k and not (Path('update')/k).exists():out.writestr(prefix+k,old.read(n))
 for folder,sub in [('clean','project/'),('update','')]:
  for f in Path(folder).rglob('*'):
   if f.is_file():out.write(f,prefix+sub+str(f.relative_to(folder)))
with zipfile.ZipFile('Atelier-Motion-84-Source.zip') as z:
 assert z.testzip()==None
 print(len(z.namelist()),'files',sum(n.endswith('.blend') for n in z.namelist()),'blend')
