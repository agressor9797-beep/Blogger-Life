"""Check exact byte-level source/payload parity, sparse integrity, unchanged native binaries, package identity."""
import hashlib, re, struct, sys, zipfile
from pathlib import Path
from pack86 import EXPECTED, sha, parse_sparse, mf, arsc, bincfg, project_changes, SIGN
apk,base,project,out=map(Path,sys.argv[1:]); assert sha(apk.read_bytes())==EXPECTED
with zipfile.ZipFile(apk) as z,zipfile.ZipFile(out) as n:
 assert z.testzip() is None and n.testzip() is None
 za=set(z.namelist()); na=set(n.namelist());assert len(n.namelist())==len(na)
 _,rows=parse_sparse(z.read('assets/assets.sparsepck')); _,rows2=parse_sparse(n.read('assets/assets.sparsepck'))
 delta=project_changes(base,project,z,rows);delta['project.binary']=bincfg(z.read('assets/project.binary'))
 expected_na=za|{'assets/'+k for k in delta}
 assert {x for x in expected_na if not SIGN.fullmatch(x)}=={x for x in na if not SIGN.fullmatch(x)}
 for name in na:
  if SIGN.fullmatch(name):continue
  if name=='AndroidManifest.xml': assert n.read(name)==mf(z.read(name))
  elif name=='resources.arsc': assert n.read(name)==arsc(z.read(name))
  elif name=='assets/assets.sparsepck':continue
  elif name.startswith('assets/') and name[7:] in delta:assert n.read(name)==delta[name[7:]]
  else:assert n.read(name)==z.read(name)
  assert 'libatelier85' not in name and not name.endswith('.gdextension') and name!='assets/.godot/extension_list.cfg'
 assert rows2.keys()==rows.keys()|delta.keys()
 for name,(_,size,md5,flags) in rows2.items():
  b=n.read('assets/'+name); assert not flags and len(b)==size and hashlib.md5(b).digest()==md5
 print(f'Verified {len(rows2)}/{len(rows2)} sparse resources; {len(delta)} changed/new runtime resources; game library and remaining payload intact.')
 print('APK bytes',out.stat().st_size,'SHA256',sha(out.read_bytes()))
