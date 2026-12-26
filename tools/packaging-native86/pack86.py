#!/usr/bin/env python3
"""Produce the unsigned native-resolution test APK from exact shipped Fix 1 + reviewed source deltas.
Does not sign, does not require/distribute any private key. Never imports secrets.
Usage: pack86.py Fix1.apk old/project new/project out-unsigned.apk
"""
import argparse, copy, hashlib, os, re, struct, zipfile
from pathlib import Path
from android_chunks import u,h,wr,pad,chunks,pool,parsepool,join
OLD='com.bloggerlife.atelier.rust85fix1.test'
NEW='com.bloggerlife.atelier.nativeultra86.test'
OV='0.9.46-rust85-fix1'; NV='0.9.47-native-ultra86'
OL='Atelier Rust 85 Fix 1'; NL='Atelier Native Ultra 86'
EXPECTED='0aef0ba361878a5cc6f1e8a17dc14fa267cf17bc65cb047b98402cf3fa94057f'
SIGN=re.compile(r'META-INF/(?:MANIFEST\.MF|[^/]+\.(?:SF|RSA|EC|DSA))', re.I)
RUNTIME={'.gd','.gdshader','.gdshaderinc','.json','.txt','.cfg','.res'}
def sha(b): return hashlib.sha256(b).hexdigest()
def bincfg(data):
 assert data[:4]==b'ECFG'
 p=8; res=bytearray(data[:8]); changed=set()
 for _ in range(u(data,4)):
  n=u(data,p); key=data[p+4:p+4+n].decode();res+=data[p:p+4+n];p+=4+n
  n=u(data,p);v=data[p+4:p+4+n];p+=4+n
  repl={'application/config/version':(OV,NV),'atelier/android/package_id':(OLD,NEW)}.get(key)
  if repl is not None:
   assert u(v,0)==4 and v[8:8+u(v,4)].decode()==repl[0]
   new=repl[1].encode();v=struct.pack('<II',4,len(new))+pad(new);changed.add(key)
  res+=struct.pack('<I',len(v))+v
 assert p==len(data) and changed=={'application/config/version','atelier/android/package_id'}
 return bytes(res)
def mf(data):
 cc=chunks(data); strs,is8=parsepool(cc[0]); assert OLD in strs and OV in strs
 cc[0]=pool(cc[0],[s.replace(OLD,NEW).replace(OV,NV) for s in strs],is8); nversion=0
 for c in cc:
  if h(c,0)!=0x102 or strs[u(c,20)]!='manifest':continue
  at=16+h(c,24);step=h(c,26)
  for p in range(at,at+step*h(c,28),step):
   if strs[u(c,p+4)]=='versionCode':
    assert c[p+15]==0x10 and u(c,p+16)==89;wr(c,p+8,0xffffffff);wr(c,p+16,90);nversion+=1
 assert nversion==1
 return join(data,cc)
def arsc(data):
 cc=chunks(data);ss,is8=parsepool(cc[0]);assert OL in ss
 cc[0]=pool(cc[0],[NL if s==OL else s for s in ss],is8);return join(data,cc)
def parse_sparse(d):
 assert d[:4]==b'GDPC' and u(d,4)==3
 p=struct.unpack_from('<Q',d,32)[0];prefix=d[:p];count=u(d,p);p+=4;rows={}
 for _ in range(count):
  l=u(d,p);name=d[p+4:p+4+l].rstrip(b'\0').decode();p+=4+l
  offset,size,md5,flags=struct.unpack_from('<QQ16sI',d,p);p+=36
  assert name not in rows and offset==0 and flags==0
  rows[name]=(offset,size,md5,flags)
 assert p==len(d)
 return prefix,rows
def idx(prefix,rows,changes):
 rows=dict(rows)
 for n,b in changes.items():rows[n]=(0,len(b),hashlib.md5(b).digest(),0)
 o=bytearray(prefix)+struct.pack('<I',len(rows))
 for n,v in rows.items():
  s=pad(n.encode());o+=struct.pack('<I',len(s))+s+struct.pack('<QQ16sI',*v)
 return o
def source_inventory(p):
 return {s.relative_to(p).as_posix():s for s in p.rglob('*') if s.is_file() and not any(q.startswith('.') for q in s.relative_to(p).parts) and not s.relative_to(p).parts[0] in ('tests','addons')}
def project_changes(proj0,proj1,z,rows):
 assert (proj0/'project.godot').read_text().replace(OV,NV).replace(OLD,NEW)==(proj1/'project.godot').read_text(), 'Unhandled project settings change: use full pack export'
 s0=source_inventory(proj0);s1=source_inventory(proj1); assert not s0.keys()-s1.keys(), 'Source removed preexisting files: manual review required'
 delta={}
 for name,path in sorted(s1.items()):
  if name in ['project.godot','export_presets.cfg'] or name.endswith('.uid'):continue
  old=s0.get(name)
  # Layout/index files are deliberately treated as data, never executed.
  if old is not None:
   if old.stat().st_size==path.stat().st_size and sha(old.read_bytes())==sha(path.read_bytes()): continue
  if any(x in name for x in ('..','\\')):raise ValueError(name)
  if path.suffix not in RUNTIME:raise ValueError('Import/re-export required for new resource: '+name)
  data=path.read_bytes()
  # Native Godot .res is already a serialized runtime resource, unlike source
  # GLB/PNG it must not be converted by an editor importer. Only accept valid
  # engine headers with no .import sidecar; actual resource loading is QA'd.
  if path.suffix=='.res':
   assert not Path(str(path)+'.import').exists() and data[:4] in (b'RSRC',b'RSCC'),('Non-native/imported .res',name)
  if name in rows:
   assert old is not None and z.read('assets/'+name)==old.read_bytes(), ('Baseline source/APK mismatch',name)
  else: assert old is None, ('Not an exported resource',name)
  if name.endswith(('.gd','.gdshader','.gdshaderinc','.json','.cfg','.txt')):data.decode()
  delta[name]=data
 assert delta and 'diagnostics50.gd' in delta
 return delta
def aligned(w,zi):
 n=zi.filename;native=n.startswith('lib/') and n.endswith('.so')
 zi.extra=b''
 if native or zi.compress_type==zipfile.ZIP_STORED:
  a=16384 if native else 4;size=(-(w.fp.tell()+30+len(n.encode())+6))%a
  zi.extra=struct.pack('<HHH',0xd935,2+size,a)+bytes(size)
 return zi
def main(apk,base,project,out):
 assert sha(apk.read_bytes())==EXPECTED and not out.exists()
 with zipfile.ZipFile(apk) as z, zipfile.ZipFile(out,'x',allowZip64=False) as w:
  assert z.testzip() is None
  pre,rows=parse_sparse(z.read('assets/assets.sparsepck'))
  delta=project_changes(base,project,z,rows);print('PROJECT DELTA',*sorted(delta),sep='\n')
  delta['project.binary']=bincfg(z.read('assets/project.binary'))
  sparse=idx(pre,rows,delta); new=set(delta)-set(rows)
  for zi in z.infolist():
   n=zi.filename
   if SIGN.fullmatch(n):continue
   data=z.read(zi); zz=copy.copy(zi)
   if n=='AndroidManifest.xml':data=mf(data)
   elif n=='resources.arsc':data=arsc(data);zz.compress_type=zipfile.ZIP_STORED
   elif n=='assets/assets.sparsepck':data=sparse
   elif n.startswith('assets/') and n[7:] in delta:data=delta[n[7:]]
   w.writestr(aligned(w,zz),data,compresslevel=6)
  for n in sorted(new):
   zz=zipfile.ZipInfo('assets/'+n,(2026,1,1,0,0,0));zz.compress_type=zipfile.ZIP_DEFLATED;w.writestr(aligned(w,zz),delta[n],compresslevel=6)
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('original_apk',type=Path);a.add_argument('base_project',type=Path);a.add_argument('new_project',type=Path);a.add_argument('out',type=Path);v=a.parse_args();main(v.original_apk,v.base_project,v.new_project,v.out)
