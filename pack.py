import json,zipfile,hashlib,pathlib
expected=json.load(open('expected.json'))
out='Atelier-Motion-84-Opt3-Source.zip'
with zipfile.ZipFile('base.zip') as z, zipfile.ZipFile(out,'w',8,compresslevel=2) as w:
 for name,digest in expected.items():
  key=name.split('/',1)[1]
  path=pathlib.Path('source')/key
  old='Atelier-Motion-84-Opt1/'+key
  b=z.read(old) if old in z.namelist() else b''
  if hashlib.sha256(b).hexdigest()!=digest:b=path.read_bytes()
  assert hashlib.sha256(b).hexdigest()==digest,key
  w.writestr(name,b)
with zipfile.ZipFile(out) as z:assert z.testzip() is None
