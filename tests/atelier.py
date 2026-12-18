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
    for name in ('one',):
        assert any(name+'.glb-' in f and f.endswith('.scn') for f in names)
    assert sum('.glb-' in f and f.endswith('.scn') for f in names)==1
    assert 'assets/project.binary' in names
    assert not any(n.lower().endswith(('.keystore','.jks','.p12','.pass','.key','.pem')) for n in names)
    print(len(names),'APK entries',hashlib.sha256(apk.read_bytes()).hexdigest())
shots=[]
for name in ['full','face','back']:
    img=Image.open(out/(name+'.png')).convert('RGB')
    assert img.size==(1280,720)
    crop=img.crop((60,44,655,660))
    assert all(ImageChops.difference(crop,other).getbbox() for other in shots)
    shots.append(crop)
