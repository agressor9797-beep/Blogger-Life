"""Recover an engine-readable ZIP from only verified Android sparse game assets, for independent Linux check."""
import argparse,hashlib,struct,zipfile
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('apk',type=Path);p.add_argument('out',type=Path);a=p.parse_args()
with zipfile.ZipFile(a.apk) as z,zipfile.ZipFile(a.out,'w',zipfile.ZIP_STORED) as q:
 d=z.read('assets/assets.sparsepck');assert d[:4]==b'GDPC'
 j=struct.unpack_from('<Q',d,32)[0];n=struct.unpack_from('<I',d,j)[0];j+=4
 seen=set()
 for _ in range(n):
  l=struct.unpack_from('<I',d,j)[0];j+=4;name=d[j:j+l].rstrip(b'\0').decode();j+=l
  offset,size,md5,flags=struct.unpack_from('<QQ16sI',d,j);j+=36
  assert name not in seen and not offset and not flags;seen.add(name)
  b=z.read('assets/'+name);assert len(b)==size and hashlib.md5(b).digest()==md5
  q.writestr(name,b)
 assert j==len(d);print('Recovered',len(seen),'verified Android package resources')
