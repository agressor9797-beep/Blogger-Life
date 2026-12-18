"""Verify the offline payload of the signed APK against the editor resources."""
from pathlib import Path
import sys
import zipfile
import hashlib
from PIL import Image
import io
apk=Path(sys.argv[1] if len(sys.argv)>1 else 'BloggerLife-Studio.apk')
with zipfile.ZipFile(apk) as z:
    assert z.testzip() is None
    expected={f'assets/{f.name}': f for f in Path('www').iterdir() if f.is_file()}
    assert set(name for name in z.namelist() if name.startswith('assets/'))==set(expected)
    assert 'classes.dex' in z.namelist()
    assert not any(n.endswith(('.p12','.jks','.pass','.keystore','.pem','.key')) for n in z.namelist())
    for name,file in expected.items():
        data=z.read(name)
        assert data==file.read_bytes(),name
        if name.endswith('.webp'):
            im=Image.open(io.BytesIO(data))
            im.load()
            assert 0<max(im.size)<=2048
print('Verified',len(expected),'offline assets.')
print('SHA256',hashlib.sha256(apk.read_bytes()).hexdigest())
