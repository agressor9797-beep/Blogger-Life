#!/usr/bin/env python3
"""Atelier Sessions (Blogger Life Atelier). Original scores and electronic instruments.
Usage: python3 tools/audio57_music/compose.py project/audio/music [track-id...]
Dependencies: numpy, scipy; ffmpeg/libvorbis in PATH. No soundfont, MIDI or sample downloads.
"""
import json, math, sys, tempfile, subprocess
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR=32000
# [MIDI bass note, compact rootless keyboard voicing]; hand-arranged extensions.
H={
'C9':(36,[52,58,62,67]), 'CM':(36,[52,59,62,67]),'Cm':(36,[51,58,62,67]),
'DbM':(37,[53,60,63,68]),'Dm':(38,[53,60,64,69]),'D9':(38,[54,60,64,69]),
'EbM':(39,[55,62,65,70]),'Ebm':(39,[54,61,65,70]),'Em':(40,[55,62,66,71]),
'E9':(40,[56,62,66,71]),'FM':(41,[52,57,60,67]),'Fm':(41,[51,56,60,67]),
'F9':(41,[51,57,62,67]),'Fsm':(42,[52,57,61,68]),'GbM':(42,[53,58,61,68]),
'GM':(43,[54,59,62,69]),'Gm':(43,[53,58,62,69]),'G9':(43,[53,59,64,69]),
'AbM':(44,[55,60,63,70]),'Am':(45,[55,60,64,71]),'A9':(45,[55,61,64,71]),
'BbM':(34,[53,57,60,62]),'Bbm':(34,[53,56,60,61]),'Bb9':(34,[50,56,60,65]),
'Bm':(35,[54,57,61,62]),'B9':(35,[51,57,61,66]),'Bm5':(35,[53,57,60,62]),
}
# ID, title, BPM, swing, scale, timbre pair, 8-bar A, 8-bar bridge B,
# melody degrees A-call/A-answer/B-call/B-answer (relative to key, octave wraps).
TRACKS=[
('menu_01','Ключ на подоконнике',78,.557,(60,[0,2,4,5,7,9,11]),('rhodes','vibes'),
'CM Am Dm G9 Em Am Dm G9','FM Fm Em A9 Dm Dm G9 G9',[[4,6,5,2],[4,2,1,0],[7,6,4,3],[2,4,2,1]]),
('menu_02','Чайная бумага',82,.574,(58,[0,2,4,5,7,9,11]),('felt','nylon'),
'BbM Gm EbM F9 Dm Gm Cm F9','EbM Ebm Dm G9 Cm F9 BbM F9',[[2,4,6,5],[2,1,4,2],[5,7,6,4],[3,2,0,1]]),
('editor_01','Мятная нить',85,.562,(62,[0,2,4,5,7,9,11]),('felt','bell'),
'GM Fsm Em A9 GM Bm Em A9','Fsm Bm GM A9 Em GM A9 A9',[[4,2,5,4],[2,1,2,3],[6,5,2,4],[1,3,2,0]]),
('editor_02','Контур тушью',80,.542,(65,[0,2,4,5,7,9,11]),('muted','rhodes'),
'FM Dm Gm C9 Am D9 Gm C9','BbM Bbm Am Dm Gm C9 FM C9',[[2,4,5,4],[1,0,2,3],[5,7,4,2],[1,3,2,0]]),
('day_01','Первый трамвай',87,.583,(63,[0,2,4,5,7,9,11]),('rhodes','nylon'),
'EbM Cm AbM Bb9 Gm Cm Fm Bb9','AbM Fm Gm C9 Fm Fm Bb9 Bb9',[[2,4,6,4],[5,2,1,0],[3,5,7,6],[4,2,1,4]]),
('day_02','Солнечный переплёт',81,.553,(60,[0,2,4,5,7,9,11]),('nylon','felt'),
'FM Em Dm G9 FM Am Dm G9','Dm G9 Em Am FM Fm G9 G9',[[4,5,7,5],[4,2,3,2],[2,4,6,5],[1,3,2,0]]),
('night_01','Лифт на восьмой',66,.543,(60,[0,2,3,5,7,9,10]),('rhodes','reed'),
'Cm F9 BbM EbM Cm F9 AbM Bb9','Fm Bb9 EbM AbM Dm G9 Cm G9',[[4,2,1,0],[2,3,1,0],[5,4,3,1],[4,2,1,0]]),
('night_02','Окна напротив',69,.568,(62,[0,2,3,5,7,8,10]),('felt','vibes'),
'Dm Gm BbM A9 Dm FM Gm A9','BbM C9 FM BbM Gm Dm A9 A9',[[2,4,3,0],[5,3,2,1],[4,6,5,3],[2,3,1,0]]),
]
TAU=math.tau
def hz(n): return 440*2**((n-69)/12)
def note(n, length, inst, v):
    # No aliases beyond Nyquist; all pitches here sit between E1 and D6.
    rel={'bass':.09,'rhodes':.44,'felt':.36,'vibes':.74,'nylon':.24,'muted':.15,'bell':.60,'reed':.22}[inst]
    t=np.arange(round(SR*(length+rel)))/SR
    f=hz(n); w=TAU*f*t
    a={'bass':.010,'felt':.009,'rhodes':.014,'nylon':.005,'muted':.006,'vibes':.013,'bell':.009,'reed':.058}[inst]
    env=(1-np.exp(-t/a))*np.exp(-max(1,5.8/rel)*np.maximum(0,t-length))
    if inst=='bass':
        # Muted double-bass: short finger noise, woody harmonics and resonant body.
        ph=w+.16*(1-np.exp(-t/.031))
        s=(.81*np.sin(ph)*np.exp(-t*.92)+.36*np.sin(2*ph)*np.exp(-t*1.65)+.18*np.sin(3*ph)*np.exp(-t*3)+.12*np.sin(4*ph+.12)*np.exp(-t*4.8)+.06*np.sin(6*ph)*np.exp(-t*7))
    elif inst=='rhodes':
        trem=1+.075*np.sin(TAU*4.2*t+n*.53)
        s=trem*(.69*np.sin(w+(.36+.52*v)*np.exp(-t*4.3)*np.sin(2*w+.2))*np.exp(-.82*t)+.18*np.sin(w*2.002+.13)*np.exp(-1.6*t)+.15*np.sin(3.987*w+.05)*np.exp(-5.4*t))
    elif inst=='felt':
        detune=.0007
        s=sum(g*np.exp(-t*(.82+.50*h))*np.sin(w*h*(1+.00013*h*h)+.07*h) for h,g in [(1,.68),(2,.31),(3,.19),(4,.09),(5,.045),(6,.026)])
        s+=.19*np.sin(w*(1+detune))*np.exp(-1.06*t)
    elif inst in ('nylon','muted'):
        bridge=.166 if inst=='nylon' else .265
        # A non-centre pluck suppresses specific upper partials, with quicker treble decay.
        s=sum((np.sin(math.pi*h*bridge)/(h**1.45))*2.2*np.sin(w*h*(1+.000022*h*h)+h*.05)*np.exp(-(1.20+h*.51+(inst=='muted')*2)*t) for h in range(1,9))
        s+=.032*np.sin(TAU*(f*2.03)*t)*np.exp(-t*23)
    elif inst in ('vibes','bell'):
        s=.77*np.sin(w)*np.exp(-(.80 if inst=='vibes' else 1.55)*t)
        s+=.18*np.sin(w*(3.996 if inst=='vibes' else 2.992))*np.exp(-2.8*t)+.059*np.sin(w*6.993)*np.exp(-5.6*t)
        s*=.95+.05*np.sin(TAU*4.6*t+n)
    else:
        vib=.09*np.sin(TAU*4.7*t)*(1-np.exp(-t*3))
        s=(.75*np.sin(w+vib)+.21*np.sin(2*w+2*vib)+.10*np.sin(3*w+3*vib))*np.exp(-t*.8)
    return (s*env*v).astype(np.float32)
def noise(rng,t,lo,hi):
    return signal.sosfilt(signal.butter(2,[lo,hi],btype='bandpass',fs=SR,output='sos'),rng.normal(size=t.size))
def drum(kind,rng,tone):
    d={'kick':.26,'snare':.22,'hat':.14,'open':.29,'rim':.115,'brush':.32,'shaker':.14}[kind]
    t=np.arange(round(SR*d))/SR
    if kind=='kick':
        ph=TAU*(47*t+42*.033*(1-np.exp(-t/.033))+70*.008*(1-np.exp(-t/.008)))
        s=np.sin(ph)*np.exp(-t*15)+.09*noise(rng,t,600,2800)*np.exp(-t*160)
    elif kind=='snare':
        s=.89*noise(rng,t,750,6500)*np.exp(-t*27)+.36*np.sin(TAU*181*t)*np.exp(-t*37)+.15*np.sin(TAU*333*t)*np.exp(-t*55)
    elif kind=='rim':
        s=(.65*np.sin(TAU*735*t)+.27*np.sin(TAU*1363*t)+.16*np.sin(TAU*384*t))*np.exp(-t*79)+.18*noise(rng,t,800,5400)*np.exp(-t*69)
    elif kind=='brush':
        s=noise(rng,t,570,4100)*np.exp(-t*17)*.9+.08*np.sin(TAU*204*t)*np.exp(-t*29)
    elif kind=='shaker':
        s=noise(rng,t,2600,8400)*np.exp(-((t-.024)/.023)**2)
    else:
        s=noise(rng,t,4100,10900)*np.exp(-t*(58 if kind=='hat' else 17))*.89
        s+=.07*np.sin(TAU*t*4039)*np.sin(TAU*t*2586)*np.exp(-t*76)
    s*=np.minimum(t/.002,1)*np.minimum((d-t)/.010,1)
    return s.astype(np.float32)
def midi_write(path, title, bpm, events):
    # MIDI-1 exchange master: one tempo track plus five instrument roles. Timings
    # include the same swing and timing offsets used by the rendered performance.
    import struct
    def vlq(x):
        a=[x&127]; x>>=7
        while x:a.append(128+(x&127));x>>=7
        return bytes(reversed(a))
    def chunk(name,payload):return name+struct.pack('>I',len(payload))+payload
    def pack(track):
        prev=0; raw=bytearray()
        for tick,prior,b in sorted(track,key=lambda e:(e[0],e[1])):
            raw.extend(vlq(tick-prev));raw.extend(b);prev=tick
        return chunk(b'MTrk',bytes(raw)+b'\x00\xff\x2f\x00')
    tracks=[pack([(0,0,b'\xff\x51\x03'+round(60e6/bpm).to_bytes(3,'big')),(0,1,b'\xff\x58\x04\x04\x02\x18\x08')])]
    gm={'rhodes':4,'felt':0,'vibes':11,'nylon':24,'muted':28,'reed':66,'bell':10,'bass':32}
    for chan,name in [(0,'Harmony'),(1,'Lead'),(2,'Bass'),(3,'Answer'),(9,'Kit')]:
        e=[i for i in events if i[0]==chan]
        if not e:continue
        txt=name.encode(); tr=[(0,-2,b'\xff\x03'+vlq(len(txt))+txt)]
        if chan!=9:tr.append((0,-1,bytes([192+chan,gm[e[0][1]]])))
        for c,ins,b,ln,pit,vel in e:
            start=max(0,round(b*480));end=max(start+1,round((b+ln)*480))
            tr.append((start,2,bytes([144+chan,pit,max(1,min(127,round(vel)))])))
            tr.append((end,1,bytes([128+chan,pit,0])))
        tracks.append(pack(tr))
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_bytes(chunk(b'MThd',struct.pack('>HHH',1,len(tracks),480))+b''.join(tracks))

def render(dst,idx,spec):
    id,title,bpm,swing,(key,scale),(chinst,lead),astr,bstr,motif=spec
    night=id.startswith('night'); A=astr.split(); B=bstr.split(); seq=A+B+A
    beat=60/bpm; bars=len(seq); dur=bars*4*beat+1.6
    stereo=np.zeros((round(dur*SR),2),np.float32)
    rng=np.random.default_rng(5707+idx*881)
    midi=[]
    def add(src,b,amp,pan=0):
        i=max(0,round(b*beat*SR)); l=min(len(src),len(stereo)-i)
        if l<=0:return
        angle=(pan+1)*math.pi/4
        stereo[i:i+l,0]+=src[:l]*(amp*math.cos(angle))
        stereo[i:i+l,1]+=src[:l]*(amp*math.sin(angle))
    def chord(notes,b,hold,lvl):
        for j,n in enumerate(notes):
            offset=j*(.010+idx%3*.002)+rng.uniform(-.003,.003)
            midi.append((0,chinst,b+offset,hold,n,75-j*2))
            add(note(n,hold*beat,chinst,rng.uniform(.78,.97)),b+offset,lvl*(1.04-j*.038),-.30+j*.17)
    def degree(q):return key+scale[q%7]+12*(q//7)
    kit={k:[drum(k,rng,idx) for i in range(5)] for k in ('kick','snare','rim','hat','brush','shaker','open')}
    def perc(k,b,g,p):
        sample=kit[k][rng.integers(5)]; b+=rng.uniform(-.009,.009)
        midi.append((9,k,b,.12,{'kick':36,'snare':38,'rim':37,'brush':40,'hat':42,'open':46,'shaker':82}[k],min(108,43+g*171)))
        add(sample,b,g,p)
    for bar,symbol in enumerate(seq):
        root,vo=H[symbol]; nxt=H[seq[(bar+1)%bars]][0]; base=bar*4
        intro=bar<2; ending=bar>=22; bridge=8<=bar<16
        if bar==23:
            # Final tonic: independent end, so context shuffles never cut off a cadence.
            tonic=['CM','BbM','GM','FM','EbM','CM','Cm','Dm'][idx];root,vo=H[tonic]
        cpat=([(0,2.4,.175),(2+swing,.72,.10)] if bar%2==0 else [(0,1.3,.16),(1+swing,1.6,.139)])
        if idx in (2,4,5) and bar%2: cpat=[(.04,.77,.15),(1+swing,1.05,.14),(3+swing,.45,.10)]
        if bridge and bar%2==0: cpat=[(0,2.9,.18),(3+swing,.38,.096)]
        if intro or ending:cpat=[(0,2.8 if bar!=23 else 3.9,.157)]
        for pos,hold,lvl in cpat:chord(vo,base+pos,hold,lvl)
        if id=='day_02' or id=='editor_02':
            for j in (1,3):
                pn=vo[(j+bar)%len(vo)]; midi.append((0,chinst,base+j+swing,.64,pn,55))
                add(note(pn,.64*beat,chinst,.73),base+j+swing,.075,-.30)
        if not intro or bar==1:
            bassp=[(0,root,1.55),(2,root+(7 if bar%2==0 else 0),.64)]
            if bar%2 and not night: bassp.append((3+swing,nxt-1,.37))
            if bridge and bar%3==0:bassp=[(0,root,2.3),(2+swing,root+7,.89)]
            if ending:bassp=[(0,root,2.7)]
            for p,n,h in bassp:
                midi.append((2,'bass',base+p,h,n,85))
                add(note(n,beat*h,'bass',rng.uniform(.84,.98)),base+p,.37,0)
        if bar>=2 and bar<23:
            pos=[0,2+swing] if idx%3==0 else ([0,2] if idx%3==1 else [0,1+swing,2+swing])
            if night:pos=[0] if bar%2 else [0,2+swing]
            if ending:pos=[0]
            for i,p in enumerate(pos):perc('kick',base+p,(.35 if not night else .23)*(1 if i==0 else .69),0)
            for p in ([1,3] if not ending else [1]):
                typ=('brush' if night else ('rim' if idx in (1,3,5) else 'snare'))
                perc(typ,base+p+.024,.21 if not night else .16,.045)
            if bar%4==3 and not ending:perc('rim',base+3+swing,.047,-.14)
            for h in range(8):
                if (night and h in (2,4,6)) or (ending and h>3):continue
                k='open' if h==7 and bar%4==2 else ('shaker' if idx in (1,4,7) else 'hat')
                perc(k,base+h//2+(swing if h%2 else .006),(.09 if h%2 else .061)*rng.uniform(.8,1.16)*(.69 if night else 1),.26)
        # Written motifs in two-bar sentences. Each record has its own melody / rhythm.
        if bar in (0,23): 
            if bar==23:
                midi.append((1,lead,base+.032,1.7,vo[-1],69))
                add(note(vo[-1],1.7*beat,lead,.78),base+.032,.13,.25)
            continue
        if bar%2==0 or bar==1:
            phrase=motif[(2 if bridge else 0)+(bar//2%2)]
            pat=[(.54,.77),(1.54,.41),(2.03,1.12),(3.55,1.37)]
            if idx in (1,4,6):pat=[(.04,1.33),(1.56,.65),(2.55,.65),(3.57,1.0)]
            if idx in (3,5):pat=[(.05,.70),(1.04,1.02),(2.54,.39),(3.05,1.62)]
            if bridge:pat=[(.08,1.51),(1.58,.65),(2.53,.81),(3.55,1.17)]
            if bar>=16 and bar%4==2:phrase=[phrase[0],phrase[2],phrase[1],phrase[3]]
            if bar==1 or ending:pat=pat[:2]
            for j,(p,ln) in enumerate(pat):
                pitch=degree(phrase[j])
                if key<61:pitch+=12
                midi.append((1,lead,base+p,ln,pitch,76 if j in (0,3) else 70))
                # Allow the natural minor/major color; hand-calmed attacks, staggered retriggers.
                src=note(pitch,ln*beat,lead,.78 if j in (0,3) else .71)
                add(src,base+p,.163 if not night else .139,.16)
                add(src,base+p+.76,.029,-.27)
        elif bar%4==3 and not ending:
            # Breathing space after the phrases; only a quiet two-note response.
            for j,p in enumerate((2.02,3+swing)):
                n=vo[-(1+j)]+12
                midi.append((3,'muted' if lead!='nylon' else 'vibes',base+p,.60,n,57))
                add(note(n,.60*beat,'muted' if lead!='nylon' else 'vibes',.61),base+p,.084,-.23)
    # A short, decorrelated stereo room, not a stereo-widening phase trick.
    dry=stereo.copy()
    for sec,g,x in [(0.017,.082,0),(.031,.075,1),(.047,.054,1),(.083,.039,0),(.119,.028,1),(.188,.020,0),(.244,.014,1)]:
        k=int(SR*sec); stereo[k:] += dry[:-k,::(-1 if x else 1)]*g
    del dry
    # Gentle filtering/tape compression. Actual normalization below is constant gain.
    stereo=signal.sosfilt(signal.butter(2,34,btype='highpass',fs=SR,output='sos'),stereo,axis=0).astype(np.float32)
    stereo=signal.sosfilt(signal.butter(2,10300 if not night else 8200,btype='lowpass',fs=SR,output='sos'),stereo,axis=0).astype(np.float32)
    stereo=np.tanh(stereo*1.18).astype(np.float32)
    stereo[:int(.015*SR)]*=np.linspace(0,1,int(.015*SR))[:,None]
    end=int(1.34*SR);stereo[-end:]*=np.cos(np.linspace(0,math.pi/2,end))[:,None]**2
    with tempfile.TemporaryDirectory() as tmp:
        wav=Path(tmp)/'mix.wav'; wavfile.write(wav,SR,stereo)
        import re
        cmd=['ffmpeg','-hide_banner','-nostats','-i',str(wav),'-af','ebur128=peak=true','-f','null','-']
        log=subprocess.run(cmd,capture_output=True,check=True,text=True).stderr
        vals=re.findall(r'I:\s+(-?[\d.]+) LUFS',log)
        gain=min((-20.4 if night else -19.2)-float(vals[-1]),-2.0-20*np.log10(np.max(np.abs(stereo))))
        out=dst/(id+'.ogg')
        subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(wav),'-af',f'volume={gain:.3f}dB','-c:a','libvorbis','-q:a','3.0','-metadata','TITLE='+title,'-metadata','ALBUM=Atelier Sessions','-metadata','COMMENT=Original score for Blogger Life Atelier. CC0-1.0.',str(out)],check=True)
    midi_write(Path(__file__).resolve().parent/'scores'/(id+'.mid'),title,bpm,midi)
    print(f'{id}: {title}, {dur:.3f} sec, {bpm} BPM, {out.stat().st_size} bytes',flush=True)
if __name__=='__main__':
    dst=Path(sys.argv[1]);dst.mkdir(exist_ok=True,parents=True)
    for i,t in enumerate(TRACKS):
        if len(sys.argv)<=2 or t[0] in sys.argv[2:]:render(dst,i,t)
