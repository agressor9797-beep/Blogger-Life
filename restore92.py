"""Reproduce the verified local APK from the exact published #91 file."""
import hashlib, sys, struct, zlib
from pathlib import Path
src=Path(sys.argv[1]).read_bytes()
if hashlib.sha256(src).hexdigest()!='8e8448e6838a668fec460cf3d859f912155c1652af0d4775e205a825a221d598':raise SystemExit('Expected Atelier-One-91.apk')
delta=zlib.decompress(Path(__file__).with_name('92.delta').read_bytes())
dst=bytearray()
i=0
while i<len(delta):
 n,offset,size=struct.unpack_from('<III',delta,i)
 i+=12
 dst+=delta[i:i+n]
 i+=n
 dst+=src[offset:offset+size]
if hashlib.sha256(dst).hexdigest()!='46fcd749cc75a2ea9e3063430370699e148de68ef33d071a4a0c09eaa24bfd71':raise SystemExit('Checksum mismatch')
Path(sys.argv[2]).write_bytes(dst)
