import sys, hashlib, struct
from pathlib import Path
p=Path(sys.argv[1]).read_bytes()
assert p[:4]==b'GDPC'
i=struct.unpack_from('<Q',p,32)[0];n=struct.unpack_from('<I',p,i)[0];i+=4;base=struct.unpack_from('<Q',p,24)[0]
matches=set()
for j in range(n):
 l=struct.unpack_from('<I',p,i)[0];i+=4
 f=p[i:i+l].strip(b'\x00').decode();i+=l
 off,size,md5,flags=struct.unpack_from('<QQ16sI',p,i);i+=36
 data=p[off+base:off+base+size]
 assert hashlib.md5(data).digest()==md5,f
 if f.endswith(('.gd','.gdshader')):
  assert data==(Path(__file__).resolve().parents[2]/'project'/f).read_bytes(),f
  matches.add(f)
assert {'one.gdshader','graphics49.gd','graphics49_panel.gd','studio_hair.gdshader','thirdperson.gd'}<=matches
print(n,'resources checked',len(matches),'scripts and shaders match')
print(hashlib.sha256(p).hexdigest())
