"""Verify the standalone Godot Android preview and the demonstration captures."""
from pathlib import Path
import sys, zipfile, subprocess, hashlib
from PIL import Image,ImageChops

out=Path(sys.argv[1])
apk=out/'BloggerLife-Atelier.apk'
with zipfile.ZipFile(apk) as z:
    assert z.testzip() is None
    names=set(z.namelist())
    for abi in ('arm64-v8a','armeabi-v7a'):
        assert f'lib/{abi}/libgodot_android.so' in names
    for name in ('female','shorts','silk','f-hair16','f-top10'):
        assert any(name+'.glb-' in f and f.endswith('.scn') for f in names)
    assert 'assets/project.binary' in names
    assert not any(n.lower().endswith(('.keystore','.jks','.p12','.pass','.key','.pem')) for n in names)
    print(len(names),'APK entries',hashlib.sha256(apk.read_bytes()).hexdigest())
shots=[]
for name in ['full','face','side','back']:
    img=Image.open(out/(name+'.png')).convert('RGB')
    assert img.size==(1280,720)
    crop=img.crop((60,44,655,660))
    assert all(ImageChops.difference(crop,other).getbbox() for other in shots)
    shots.append(crop)
frames=subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_entries','stream=nb_frames','-of','csv=p=0',out/'Atelier.mp4'])
assert int(frames)==144
print('4 distinct captures and',int(frames),'frames')
