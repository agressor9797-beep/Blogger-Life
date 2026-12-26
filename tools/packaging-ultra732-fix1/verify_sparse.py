import sys,struct,zipfile,hashlib
with zipfile.ZipFile(sys.argv[1]) as apk:
 b=apk.read("assets/assets.sparsepck")
 assert b[:4]==b'GDPC' and struct.unpack_from('<I',b,4)[0]==3
 p=struct.unpack_from('<Q',b,32)[0]
 count=struct.unpack_from('<I',b,p)[0];p+=4
 seen=set();bad=[]
 for i in range(count):
  n=struct.unpack_from('<I',b,p)[0];p+=4
  path='assets/'+b[p:p+n].rstrip(b'\0').decode();p+=n
  _,size,digest,flags=struct.unpack_from('<QQ16sI',b,p);p+=36
  seen.add(path)
  data=apk.read(path)
  if len(data)!=size or hashlib.md5(data).digest()!=digest:bad.append(path)
 extra={f for f in apk.namelist() if f.startswith('assets/')} - seen - {'assets/assets.sparsepck','assets/_cl_','assets/dexopt/baseline.prof','assets/dexopt/baseline.profm'}
 print(count,'entries. Invalid:',bad[:12],'Missing from index:',extra)
 if bad or extra:sys.exit(1)
