#!/usr/bin/env python3
"""Check manifest and exact cooked Android project. Desktop Godot cannot test phone input, drivers or APK installation."""
import os,pathlib,subprocess,re,sys,zipfile,tempfile,hashlib
apk,root=map(pathlib.Path,sys.argv[1:3])
bt=pathlib.Path(os.environ['ANDROID_BUILD_TOOLS']);godot=os.environ['GODOT']
def run(cmd):
 a=subprocess.run(cmd,capture_output=True,text=True);assert a.returncode==0,(cmd[:2],a.stdout[-2000:],a.stderr[-2000:]);return a.stdout+a.stderr
badging=run([bt/'aapt','dump','badging',apk])
assert "name='com.bloggerlife.atelier.quality63.test' versionCode='63' versionName='0.9.29-quality-test'" in badging
assert "sdkVersion:'26'" in badging and "targetSdkVersion:'35'" in badging
assert 'android.permission.INTERNET' not in badging
native=next(line for line in badging.splitlines() if line.startswith('native-code:'));assert set(re.findall("'([^']+)'",native))=={'armeabi-v7a','arm64-v8a'}
sig=run([bt/'apksigner','verify','--verbose','--print-certs',apk]);assert "Verified using v2 scheme (APK Signature Scheme v2): true" in sig
run([bt/'zipalign','-P','16','-c','4',apk])
print('APK manifest, two ARM ABIs, offline, min26 / target35, version & zipalign verified.')
for line in sig.splitlines():
 if line.startswith('Verified using') or 'certificate SHA-256 digest' in line:print(line)
print('Bytes:',apk.stat().st_size,'SHA256',hashlib.sha256(apk.read_bytes()).hexdigest())
with tempfile.TemporaryDirectory() as d:
 d=pathlib.Path(d);pack=d/'runtime.zip'
 with zipfile.ZipFile(apk) as src,zipfile.ZipFile(pack,'w',compression=zipfile.ZIP_STORED) as target:
  paths=src.namelist()
  for f in ('project.binary','diagnostics50.gd','graphics49.gd','stage.gd','career/game.gd','rehearsal62.gd','legacy_fit63.gd','data/rehearsal62/fitted.res'):
   assert 'assets/'+f in paths,f
  assert len([n for n in paths if n.startswith('assets/data/fitted63/') and n.endswith('.res')])==18
  assert not any('outfit.glb-' in n or n.endswith('/outfit.glb.import') for n in paths)
  assert not any(n.lower().endswith(('.p12','.jks','.keystore','.pem','.blend','.py')) for n in paths)
  for n in paths:
   if not n.startswith('assets/') or n.startswith('assets/dexopt/') or n.endswith('/'):continue
   target.writestr(n[7:],src.read(n))
 for script,args in [
  ('63/clean_diagnostics63.gd',['--legacy56','--diagnostics-test']),
  ('63/legacy_fit63.gd',['--legacy55','--mesh-hashes']),
  ('62/independent/rehearsal62_e2e.gd',[])]:
  env=os.environ.copy();env['XDG_DATA_HOME']=str(d/('save'+str(len(args))+pathlib.Path(script).stem))
  command=[godot,'--headless','--main-pack',str(pack),'-s',str(root/'tests'/script),'--',*args]
  a=subprocess.run(command,capture_output=True,text=True,env=env,timeout=100)
  out=a.stdout+a.stderr
  print(script, '\n'.join(l[:400] for l in out.splitlines() if '_RESULT' in l or 'LEGACY63_TEST' in l or 'E2E' in l))
  assert a.returncode==0 and 'SCRIPT ERROR:' not in out and '\nERROR:' not in out,(a.returncode,out[-3500:])
print('Cooked-project checks passed. Device installation/performance not tested here.')
