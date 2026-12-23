#!/usr/bin/env python3
"""Alternate packaging of official Ultra 73.2. Takes original signed APK and output unsigned APK.
Uses Python standard library. Never accepts or embeds signing secrets. See README-FIX1.md.
"""
import argparse,copy,hashlib,re,struct,zipfile
from pathlib import Path
OLD='com.bloggerlife.atelier.ultra732.test'; NEW='com.bloggerlife.atelier.ultra732fix.test'
OV='0.9.39-ultra73.2'; NV=OV+'-fix1'; ON='Atelier Ultra 73.2'; NN=ON+' Fix 1'
EXPECTED='0ac3a99940c2ebf353ad173c9d28e677f5fd4d32a7b7afbbbb3174592475dbfb'
OO='res/mipmap-anydpi-v26/icon.xml'; NO='res/mipmap-anydpi-v26/themed_icon.xml'
def u(d,p): return struct.unpack_from('<I',d,p)[0]
def h(d,p): return struct.unpack_from('<H',d,p)[0]
def wr(d,p,n): struct.pack_into('<I',d,p,n)
def pad(d): return d+b'\0'*(-len(d)%4)
def chunks(d):
 p=h(d,2);out=[]
 while p<len(d):
  n=u(d,p+4);assert n>=8 and p+n<=len(d)
  out.append(bytearray(d[p:p+n]));p+=n
 assert p==len(d);return out
def join(d,children):
 ret=bytearray(d[:h(d,2)])+b''.join(children);wr(ret,4,len(ret));return ret
def parsepool(d):
 count,style,flags,start,end=struct.unpack_from('<5I',d,8)
 assert not style and not end and h(d,2)==28
 small=bool(flags&256);names=[]
 def length(p):
  n=d[p] if small else h(d,p); unit=1 if small else 2
  if n & (0x80 if small else 0x8000):
   return ((n& (0x7f if small else 0x7fff))<<(8 if small else 16)) | (d[p+1] if small else h(d,p+2)),p+unit*2
  return n,p+unit
 for i in range(count):
  n,p=length(start+u(d,28+i*4))
  if small: n,p=length(p)
  else: n*=2
  names.append(d[p:p+n].decode('utf-8' if small else 'utf-16le'))
 return names,small
def pool(d,ss,small):
 def encode(n):
  if small:return bytes((n,)) if n<128 else bytes((0x80|(n>>8),n&255))
  return struct.pack('<H',n) if n<32768 else struct.pack('<HH',0x8000|(n>>16),n&65535)
 raw=bytearray();ofs=[]
 for s in ss:
  wire=s.encode('utf-8' if small else 'utf-16le'); ofs.append(len(raw))
  raw+=encode(len(s.encode('utf-16le'))//2)+(encode(len(wire)) if small else b'')+wire+(b'\0' if small else b'\0\0')
 start=28+len(ss)*4;buf=bytearray(d[:28])+struct.pack('<%dI'%len(ofs),*ofs)+pad(raw)
 wr(buf,4,len(buf));wr(buf,8,len(ss));wr(buf,16,u(d,16)&~1);wr(buf,20,start);return buf
def manifest(d):
 cc=chunks(d);ss,small=parsepool(cc[0]); new=[s.replace(OLD,NEW).replace(OV,NV) for s in ss]
 assert OLD in ss and OV in ss and NEW in new
 cc[0]=pool(cc[0],new,small);patched=set()
 for c in cc:
  if h(c,0)!=0x102:continue
  name=ss[u(c,20)];p=16+h(c,24)
  for _ in range(h(c,28)):
   a=ss[u(c,p+4)]
   if (name,a) in {('manifest','versionCode'),('manifest','installLocation'),('application','extractNativeLibs')}:
    assert c[p+15] in (0x10,0x11,0x12)
    if a=='versionCode': assert u(c,p+16)==76
    wr(c,p+16,77 if a=='versionCode' else (1 if a=='installLocation' else 0));patched.add(a)
   p+=h(c,26)
 assert len(patched)==3;return join(d,cc)
def arsc(d):
 cc=chunks(d);ss,small=parsepool(cc[0]);assert ON in ss
 cc[0]=pool(cc[0],[NN if s==ON else s for s in ss],small);return join(d,cc)
def icon(d):
 # Official Godot 4.5.1 lib/res/mipmap-anydpi-v26/themed_icon.xml consists of
 # background, foreground and monochrome. Reuse compiled original namespace and IDs.
 cc=chunks(d);ss,small=parsepool(cc[0]); ix=len(ss);ss.append('monochrome');cc[0]=pool(cc[0],ss,small)
 for j,c in enumerate(cc):
  if h(c,0)==0x102 and ss[u(c,20)]=='foreground':
   assert h(cc[j+1],0)==0x103 and u(c,52)==0x7f0a0002
   new=bytearray(c);e=bytearray(cc[j+1]);wr(new,20,ix);wr(e,20,ix);wr(new,52,0x7f0a0003)
   cc[j+2:j+2]=[new,e];return join(d,cc)
 raise ValueError('no foreground')
def ecfg(d):
 assert d[:4]==b'ECFG';res=bytearray(d[:8]);i=8;changed=set()
 for _ in range(u(d,4)):
  n=u(d,i); name=d[i+4:i+4+n].decode();res+=d[i:i+4+n];i+=4+n
  sz=u(d,i);v=d[i+4:i+4+sz];i+=4+sz
  if name in ('application/config/name','application/config/version','atelier/android/package_id'):
   assert u(v,0)==4
   old,new={'application/config/name':(ON,NN),'application/config/version':(OV,NV),'atelier/android/package_id':(OLD,NEW)}[name]
   assert v[8:8+u(v,4)].decode()==old
   val=new.encode();v=struct.pack('<2I',4,len(val))+pad(val);changed.add(name)
  res+=struct.pack('<I',len(v))+v
 assert i==len(d) and len(changed)==3; return res
def index(d,old,new):
 out=bytearray(d);p=struct.unpack_from('<Q',out,32)[0];n=u(out,p);p+=4;changed=0
 for _ in range(n):
  sz=u(out,p);path=out[p+4:p+4+sz].rstrip(b'\0');p+=4+sz
  if path==b'project.binary':
   assert struct.unpack_from('<Q',out,p+8)[0]==len(old) and out[p+16:p+32]==hashlib.md5(old).digest()
   struct.pack_into('<Q',out,p+8,len(new));out[p+16:p+32]=hashlib.md5(new).digest();changed+=1
  p+=36
 assert p==len(d) and changed==1;return out
def main():
 ap=argparse.ArgumentParser();ap.add_argument('original',type=Path);ap.add_argument('unsigned',type=Path);ap.add_argument('--local-rebuild',action='store_true',help='Use your own freshly generated genuine Ultra 73.2 base instead of exact distributed APK');a=ap.parse_args()
 assert a.original.resolve()!=a.unsigned.resolve() and (a.local_rebuild or hashlib.sha256(a.original.read_bytes()).hexdigest()==EXPECTED)
 with zipfile.ZipFile(a.original) as s,zipfile.ZipFile(a.unsigned,'x',allowZip64=False) as t:
  config=s.read('assets/project.binary');cfg=ecfg(config);idx=index(s.read('assets/assets.sparsepck'),config,cfg)
  assert len(s.namelist())==len(set(s.namelist())) and NO not in s.namelist()
  for o in s.infolist():
   if re.fullmatch(r'META-INF/(?:MANIFEST\.MF|[^/]+\.(?:SF|RSA|DSA|EC))',o.filename,re.IGNORECASE):continue
   info=copy.copy(o);info.extra=b'';v=s.read(o)
   if o.filename=='AndroidManifest.xml':v=manifest(v)
   if o.filename=='resources.arsc':v=arsc(v);info.compress_type=zipfile.ZIP_STORED
   if o.filename.startswith('lib/') and o.filename.endswith('.so'):info.compress_type=zipfile.ZIP_STORED
   if o.filename=='assets/project.binary':v=cfg
   if o.filename=='assets/assets.sparsepck':v=idx
   t.writestr(info,v,compresslevel=5)
   if o.filename==OO: ni=copy.copy(info);ni.filename=NO;t.writestr(ni,icon(v),compresslevel=5)
if __name__=='__main__':main()
