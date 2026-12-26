#!/usr/bin/env python3
"""Normalize Godot 4.5.1 non-Gradle Android export for directly mapped 16KiB libs.
No signing credentials are handled here. Based on tested Ultra 73.2 Fix1 packaging.
"""
from pathlib import Path
import copy,importlib.util,sys,zipfile
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'pinkcozy79'))
from apk_binary_helpers import chunks,join,u,h,wr,parsepool,icon
DIR=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('manifest_fix',DIR/'fix-android-manifest50.py');mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
PKG='com.bloggerlife.atelier.mirror81.test'
OO='res/mipmap-anydpi-v26/icon.xml'; NO='res/mipmap-anydpi-v26/themed_icon.xml'
def normalize(d):
 d=mod.patch_manifest(d,PKG,'gles',26); cc=chunks(d); strings,_=parsepool(cc[0]); patched=set()
 for c in cc:
  if h(c,0)!=0x102:continue
  tag=strings[u(c,20)];p=16+h(c,24)
  for _ in range(h(c,28)):
   a=strings[u(c,p+4)]
   if (tag,a)==('manifest','installLocation') or (tag,a)==('application','extractNativeLibs'):
    assert c[p+15] in (0x10,0x11,0x12)
    wr(c,p+8,0xffffffff);wr(c,p+16,1 if a=='installLocation' else 0);patched.add(a)
   p+=h(c,26)
 assert patched=={'installLocation','extractNativeLibs'},patched
 return join(d,cc)
with zipfile.ZipFile(sys.argv[1]) as src,zipfile.ZipFile(sys.argv[2],'x',allowZip64=False) as dst:
 assert len(src.namelist())==len(set(src.namelist()))
 for old in src.infolist():
  n=old.filename; b=src.read(old); zi=copy.copy(old);zi.extra=b''
  if n=='AndroidManifest.xml':b=normalize(b)
  if n=='resources.arsc' or (n.startswith('lib/') and n.endswith('.so')):zi.compress_type=zipfile.ZIP_STORED
  dst.writestr(zi,b,compresslevel=5)
  if n==OO and NO not in src.namelist():
   names,_=parsepool(chunks(b)[0]); themed=copy.copy(zi); themed.filename=NO;themed.orig_filename=NO
   dst.writestr(themed,b if 'monochrome' in names else icon(b),compresslevel=5)
