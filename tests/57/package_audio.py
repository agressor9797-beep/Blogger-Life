"""Verify every expected project sound, its exported remap and the SHA-256 of exact imported bytes inside the APK."""
from pathlib import Path
import argparse,zipfile,hashlib,json,re
from collections import Counter
p=argparse.ArgumentParser();p.add_argument('project',type=Path);p.add_argument('apk',type=Path);p.add_argument('out',type=Path);a=p.parse_args()
seen=[];bad=[]
with zipfile.ZipFile(a.apk) as z:
 names=set(z.namelist()); spec=list(a.project.glob('audio/*/*.ogg'))+list(a.project.glob('audio/*/*.wav'))
 for f in spec:
  orig=f.relative_to(a.project).as_posix()
  key='assets/'+orig+'.import'
  if key not in names:bad.append([orig,'no exported binding']);continue
  paths=re.findall(r'path="res://([^"]+)"',z.read(key).decode('utf-8'))
  if len(paths)!=1:bad.append([orig,'export binding could not be resolved']);continue
  dest=paths[0];exe='assets/'+dest
  if exe not in names or not (a.project/dest).is_file():bad.append([orig,'missing compiled clip']);continue
  clip=z.read(exe)
  if (a.project/dest).read_bytes()!=clip:bad.append([orig,'compiled bytes differ'])
  seen.append([orig,exe,hashlib.sha256(clip).hexdigest(),len(clip)])
 prefixes=['assets/audio/room_tone/ORIGIN.txt','assets/audio/music/LICENSE.txt']
 for x in prefixes:
  if x not in names:bad.append([x,'missing provenance'])
 scripts=[x for x in names if x.startswith('assets/audio/') and x.endswith('.gd')]
 different=[x for x in scripts if z.read(x)!=(a.project/x.removeprefix('assets/')).read_bytes()]
 if different:bad.append(['runtime files differ',different])
obj={'sha256':hashlib.sha256(a.apk.read_bytes()).hexdigest(),'size':a.apk.stat().st_size,'count':len(seen),'compiled_audio_bytes':sum(r[-1] for r in seen),'source_scripts_verified':sorted(scripts),'failures':bad,'files':seen}
a.out.write_text(json.dumps(obj,indent=2));print({k:v for k,v in obj.items() if k!='files'});assert len(seen)==114 and not bad
