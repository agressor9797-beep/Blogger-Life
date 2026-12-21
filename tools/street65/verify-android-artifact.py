#!/usr/bin/env python3
from pathlib import Path
import argparse,hashlib,json,re,subprocess,tempfile,zipfile
p=argparse.ArgumentParser()
p.add_argument('apk',type=Path);p.add_argument('build_tools',type=Path)
p.add_argument('--expect-outfit',action='store_true')
p.add_argument('--app-id',default='com.bloggerlife.atelier.streetsignal65')
p.add_argument('--version',default='0.9.23-streetsignal65');p.add_argument('--version-code',type=int,default=92365)
a=p.parse_args()
def run(cmd): return subprocess.check_output([str(x) for x in cmd],stderr=subprocess.STDOUT,text=True)
badging=run((a.build_tools/'aapt','dump','badging',a.apk))
signatures=run((a.build_tools/'apksigner','verify','--verbose','--print-certs',a.apk))
alignment=run((a.build_tools/'zipalign','-c','-P','16','-v','4',a.apk))
manifest=run((a.build_tools/'aapt','dump','xmltree',a.apk,'AndroidManifest.xml'))
package=next(x for x in badging.splitlines() if x.startswith('package: name='))
assert f"name='{a.app_id}'" in package and f"versionCode='{a.version_code}'" in package and f"versionName='{a.version}'" in package,package
assert any(x in badging for x in ("sdkVersion:'26'","minSdkVersion:'26'")) and "targetSdkVersion:'35'" in badging,badging
assert 'Verified using v2 scheme (APK Signature Scheme v2): true' in signatures and 'Number of signers: 1' in signatures,signatures
assert re.search(r'Verification success?ful',alignment,re.IGNORECASE),alignment[-500:]
assert f'{a.app_id}.fileprovider' in manifest and f'{a.app_id}.androidx-startup' in manifest
def artifacts(names):
 return [n for n in names if re.search(r'(street[-_]?signal|street[-_]v65|street65|street_signal)',n,re.IGNORECASE)]
with zipfile.ZipFile(a.apk) as z, tempfile.TemporaryDirectory() as work:
    assert z.testzip() is None
    names=z.namelist()
    assert len(set(names))==len(names)
    all_so=[n for n in names if n.startswith('lib/') and n.endswith('.so')]
    abis=sorted({n.split('/')[1] for n in all_so})
    assert abis==['arm64-v8a','armeabi-v7a'],abis
    assert all(f'lib/{abi}/libgodot_android.so' in names for abi in abis)
    needs_extraction=any(z.getinfo(n).compress_type!=zipfile.ZIP_STORED for n in all_so)
    can_extract=bool(re.search(r"android:extractNativeLibs\([^)]*\)=\(type 0x12\)0x(?:ffffffff|1)\b",manifest,re.I))
    assert not needs_extraction or can_extract,"Compressed native libs with extraction disabled"
    align=[]
    for n in all_so:
        obj=Path(work)/Path(n).name
        obj.write_bytes(z.read(n))
        segments=run(('readelf','-lW',obj))
        sizes=[int(x.split()[-1],0) for x in segments.splitlines() if x.lstrip().startswith('LOAD ')]
        assert sizes and all(i>= (16384 if '/arm64-v8a/' in n else 4096) for i in sizes),(n,sizes)
        align.append(dict(member=n,segment_alignment=sizes,stored=z.getinfo(n).compress_type==zipfile.ZIP_STORED))
    assert 'assets/project.binary' in names
    old_ash=[n for n in names if re.search(r'/(?:01_Noir|02_Ash|03_Vesper|04_Iris)(?:[_.-])',n,re.IGNORECASE)]
    if a.expect_outfit:
        assert not old_ash,old_ash
        assert artifacts(names),'No Street Signal outfit artifacts found in exported APK'
    with a.apk.open('rb') as f:sha=hashlib.file_digest(f,'sha256').hexdigest()
    result=dict(android_package=a.app_id,version_name=a.version,version_code=a.version_code,minimum_sdk=26,target_sdk=35,
     abi=abis,apk_sha256=sha,apk_bytes=a.apk.stat().st_size,zip_alignment='zipalign -c -P 16 -v 4 OK',
     native_elf_alignment=align,compressed_native_libs_enabled=needs_extraction,manifest_extract_native_libs=can_extract,official_signature_v2=True,signer_certificate=[s for s in signatures.splitlines() if 'certificate SHA-256 digest:' in s],
     exported_outfit=artifacts(names),old_ash_artifacts=old_ash)
print(json.dumps(result,ensure_ascii=False,indent=2))
