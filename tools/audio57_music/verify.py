#!/usr/bin/env python3
"""Offline verification of actual shipped audio and MIDI files; writes nearby CSV."""
import csv, hashlib, json, re, subprocess, sys
from pathlib import Path
import numpy as np
from compose import TRACKS
d=Path(sys.argv[1]);here=Path(__file__).resolve().parent
def run(args):return subprocess.run(args,capture_output=True,check=True)
rows=[]
for tid,title,bpm,*_ in TRACKS:
    p=d/(tid+'.ogg'); m=here/'scores'/(tid+'.mid')
    probe=json.loads(run(['ffprobe','-v','error','-show_format','-show_streams','-of','json',str(p)]).stdout)
    s=probe['streams'][0]; dur=float(s['duration'])
    assert (s['codec_name'],s['channels'],int(s['sample_rate']))==('vorbis',2,32000)
    assert abs(dur-(24*4*60/bpm+1.6))<.010
    assert (m.read_bytes()[:4],m.read_bytes()[:20].count(b'MTrk'))==(b'MThd',1)
    pcm=np.frombuffer(run(['ffmpeg','-v','error','-i',str(p),'-f','f32le','pipe:1']).stdout,dtype='<f4').reshape(-1,2)
    assert np.isfinite(pcm).all()
    ebu=run(['ffmpeg','-hide_banner','-nostats','-i',str(p),'-af','ebur128=peak=true','-f','null','-']).stderr.decode()
    lufs=float(re.findall(r'I:\s+(-?[\d.]+) LUFS',ebu)[-1]);peak=float(re.findall(r'Peak:\s+(-?[\d.]+) dBFS',ebu)[-1])
    corr=float(np.corrcoef(pcm.T)[0,1]); assert corr>.35 and corr<.997
    assert -21.4<lufs<-17.9 and peak<-.8, (tid,lufs,peak)
    assert np.max(np.abs(pcm[0]))<.01 and np.max(np.abs(pcm[-1]))<.01
    # Ensure no digital mute (>1.5s, -54 dBFS) inside an arrangement.
    interior=pcm[32000:-64000:2]; intervals=np.array_split(interior,max(1,int(len(interior)/24000)))
    assert min(float(np.mean(f*f)) for f in intervals)>4e-6
    rows.append([tid,title,bpm,f'{dur:.3f}',s['channels'],s['sample_rate'],p.stat().st_size,lufs,peak,f'{corr:.3f}',hashlib.sha256(p.read_bytes()).hexdigest()])
with open(here/'music-manifest.csv','w',encoding='utf-8',newline='') as f:
    w=csv.writer(f);w.writerow(['stem','title','bpm','seconds','channels','sample_rate','bytes','integrated_LUFS','true_peak_dBTP','stereo_correlation','ogg_sha256']);w.writerows(rows)
print('Verified',len(rows),'Vorbis streams and editable MIDI masters,',round(sum(float(r[3]) for r in rows),3),'seconds,',sum(r[6] for r in rows),'bytes.')
for r in rows:print(*r[:4],r[7:10])
