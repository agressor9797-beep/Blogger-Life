"""Decode shipped assets, measure native WAV/OGG PCM, compare SHA-256 of all baseline art. No game files written."""
import argparse,hashlib, json,subprocess,re,wave
from pathlib import Path
import numpy as np
from shutil import which
p=argparse.ArgumentParser();p.add_argument('work',type=Path);p.add_argument('base',type=Path);p.add_argument('report',type=Path);a=p.parse_args()
root=a.work/'project'; audio=root/'audio'; ff=which('ffmpeg'); probe=which('ffprobe')
def md(path):return hashlib.sha256(path.read_bytes()).hexdigest()
expected={'music':{f'{c}_0{i}' for c in ('menu','editor','day','night') for i in [1,2]},
'sfx':{f'{c}_{i}' for c in 'cloth chair_sit chair_up eat yawn closet_open closet_close fridge_open fridge_close dress key mouse pc_on record_start record_end edit_done publish money purchase delivery notify level_up ui'.split() for i in [1,2,3]} | {f'step_{s}_{foot}_{v}' for s in ['wood','carpet','tile'] for foot in ['shoe','bare'] for v in range(1,5)},
'room_tone':set('window_city fridge_motor pc_air night_air'.split())|{f'{c}_{i}' for c in ['birds','car','house'] for i in range(1,4)}}
records=[];issues=[];missing={};extra={};dupes={}
for role,ids in expected.items():
 files=sorted(p for p in (audio/role).iterdir() if p.suffix in ('.wav','.ogg'));found={p.stem for p in files};missing[role]=sorted(ids-found);extra[role]=sorted(found-ids)
 for f in files:
  if f.suffix=='.wav':
   with wave.open(str(f)) as w:
    rate=w.getframerate();ch=w.getnchannels()
    if w.getsampwidth()!=2:raise ValueError(f)
    x=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').astype('float32')/32768
  else:
   meta=json.loads(subprocess.check_output([probe,'-v','error','-select_streams','a:0','-show_entries','stream=channels,sample_rate,codec_name','-of','json',str(f)]))['streams'][0]
   ch=int(meta['channels']);rate=int(meta['sample_rate'])
   x=np.frombuffer(subprocess.check_output([ff,'-v','error','-i',str(f),'-f','f32le','-acodec','pcm_f32le','pipe:1']),dtype='<f4')
  pk=np.abs(x).max();rms=np.sqrt(np.mean(x.astype('float64')**2));sec=x.size/(rate*ch)
  r={'id':f.stem,'duration':round(sec,4),'rate':rate,'channels':ch,'peak_dBFS':round(float(20*np.log10(max(pk,1e-10))),2),'rms_dBFS':round(20*np.log10(max(rms,1e-10)),2),'sha256':md(f)}
  records.append(r);dupes.setdefault(r['sha256'],[]).append(f.stem)
  if pk>=1 or not np.isfinite(x).all() or rms < .0005 or ch!=(2 if role=='music' else 1) or (role=='music' and sec<25):issues.append(r)
changes=[];unchanged=0;scope={}
for sub in ['project/data','blender']:
 for f in sorted((a.base/sub).rglob('*')):
  if not f.is_file() or f.name.endswith('.import') or f.name.endswith('.uid'):continue
  rel=f.relative_to(a.base);dest=a.work/rel
  if not dest.is_file() or md(f)!=md(dest):changes.append(str(rel))
  else:unchanged+=1;scope[sub]=scope.get(sub,0)+1
dupes={k:v for k,v in dupes.items() if len(v)>1}
reports={'method':'All shipped audio decoded; native channels and source rates, peak/RMS in dBFS. Scope is pre-master, not measured output on a device. All baseline original Blender and Godot artist input flies byte compared (generated import metadata excluded).','counts':{k:len(v) for k,v in expected.items()},'recorded':len(records),'missing':missing,'extra':extra,'duplicate_hashes':dupes,'technical_warnings':issues,'unmodified_baseline_assets':scope,'changed_or_missing_baseline_assets':changes,'audio':records}
a.report.write_text(json.dumps(reports,ensure_ascii=False,indent=2));print({k:v for k,v in reports.items() if k not in ['audio','method']})
raise SystemExit(1 if any(missing.values()) or dupes or issues or changes else 0)
