#!/usr/bin/env python3
"""Use the project's existing checked 4.5.1 GLES AXML normalization; preserve all other APK payloads."""
import argparse, copy, hashlib, importlib.util, json, shutil, sys, zipfile
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('helper',type=Path);p.add_argument('source',type=Path);p.add_argument('target',type=Path)
p.add_argument('--app-id',default='com.bloggerlife.atelier.streetsignal65')
a=p.parse_args()
assert a.source.resolve()!=a.target.resolve() and not a.target.exists()
sys.dont_write_bytecode=True
spec=importlib.util.spec_from_file_location('verified_manifest_normalizer',a.helper)
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
with zipfile.ZipFile(a.source) as old:
    if old.start_dir>=16:
        with a.source.open('rb') as binary:
            binary.seek(old.start_dir-16)
            if binary.read(16)==b'APK Sig Block 42':raise ValueError('Refusing to edit a signed APK')
    if any(n.startswith('META-INF/') and Path(n).suffix.upper() in ('.RSA','.DSA','.SF','.EC') for n in old.namelist()):
        raise ValueError('Refusing to edit a signed APK')
    assert old.namelist().count('AndroidManifest.xml')==1
    assert len(set(old.namelist()))==len(old.namelist())
    manifest=old.read('AndroidManifest.xml')
    xml=mod.patch_manifest(manifest,a.app_id,'gles',26)
    assert xml!=manifest
    with zipfile.ZipFile(a.target,'x',allowZip64=False,compresslevel=5) as fresh:
        for i in old.infolist():
            if i.filename=='AndroidManifest.xml':fresh.writestr(copy.copy(i),xml,compresslevel=5)
            else:
                with old.open(i) as fr, fresh.open(copy.copy(i),'w') as to:
                    shutil.copyfileobj(fr,to,1024*1024)
    with zipfile.ZipFile(a.target) as fresh:
        assert old.namelist()==fresh.namelist()
        for m in old.infolist():
            if m.filename=='AndroidManifest.xml':continue
            n=fresh.getinfo(m.filename)
            assert m.file_size==n.file_size and m.CRC==n.CRC and m.compress_type==n.compress_type,m.filename
            with old.open(m) as b1, fresh.open(n) as b2:
                assert hashlib.file_digest(b1,'sha256').digest()==hashlib.file_digest(b2,'sha256').digest(),m.filename
print(json.dumps(dict(package=a.app_id,minimum_sdk=26,renderer='gles',manifest_original_sha256=hashlib.sha256(manifest).hexdigest(),
 manifest_normalized_sha256=hashlib.sha256(xml).hexdigest(),all_non_manifest_payloads_byte_identical=True)))
