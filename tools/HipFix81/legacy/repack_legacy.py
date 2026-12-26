"""Lossless RSCC recomposition after bake_legacy_saddle.gd. Exact byte equality outside skin spans."""
import struct,json,sys,hashlib
from pathlib import Path
import zstandard as zs
base,out=map(Path,sys.argv[1:]);raw=out/'raw';report={}
def unpack(d):
 assert d[:4]==b'RSCC' and d[-4:]==b'RSCC';mode,b,l=struct.unpack_from('<III',d,4);assert mode==2
 n=l//b+1; sizes=struct.unpack_from('<'+'I'*n,d,16);off=16+n*4;z=zs.ZstdDecompressor();data=bytearray()
 for n in sizes:data.extend(z.decompress(d[off:off+n],max_output_size=b));off+=n
 assert len(data)==l and off==len(d)-4;return data,b
def pack(data,b):
 z=zs.ZstdCompressor(level=17 if b>=1024*1024 else 3);chunks=[z.compress(data[j*b:j*b+b]) for j in range(len(data)//b+1)]
 return b'RSCC'+struct.pack('<III',2,b,len(data))+struct.pack('<'+'I'*len(chunks),*[len(c) for c in chunks])+b''.join(chunks)+b'RSCC'
sha=lambda d:hashlib.sha256(d).hexdigest()
for id,rel in [('RehearsalLeggings','data/rehearsal62/fitted.res'),('Riviera','data/fitted63/Riviera.res')]:
 d=(base/rel).read_bytes();dt,b=unpack(d);old_full=dt[:]; spans=[]
 for f in sorted(raw.glob(id+'-*.old')):
  a=f.read_bytes();c=f.with_suffix('.new').read_bytes();assert len(a)==len(c) and len(a)%16==0
  i=dt.find(a);assert i>=0 and dt.find(a,i+len(a))<0,(f,i,'unique bytes required')
  dt[i:i+len(a)]=c;spans.append([i,len(a),f.name])
 assert len(spans)>0
 enc=pack(dt,b);tmp,bl=unpack(enc);assert tmp==dt and bl==b
 # Reverse precisely all permitted changes and require exact equality to #80.
 for i,n,nm in spans:tmp[i:i+n]=(raw/nm).read_bytes()
 assert tmp==old_full
 target=out/rel;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(enc)
 report[id]={'path':rel,'baseline_sha256':sha(d),'after_sha256':sha(enc),'before_len':len(d),'after_len':len(enc),'compressed_block_bytes':b,'changed_skin_arrays':spans,'bitwise_equal_outside_skin':True}
 print(id,report[id]['after_sha256'],len(enc),'bytes')
(out/'exact-rscc.json').write_text(json.dumps(report,indent=2))
