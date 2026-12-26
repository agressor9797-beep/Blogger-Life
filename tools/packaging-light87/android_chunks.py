"""Binary resource helpers from the project (pinkcozy79). No signing material."""
import struct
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
