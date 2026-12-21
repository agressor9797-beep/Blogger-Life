#!/usr/bin/env python3
"""Build original CC0 room sounds. Requires numpy, scipy, FFmpeg (libvorbis).
No sample library, recorded performance, model or online service is used.
Run: python tools/audio57_ambience.py [project/audio/room_tone]
"""
import os, sys, subprocess
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt

OUT = Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'project/audio/room_tone'
OUT.mkdir(parents=True,exist_ok=True)
R=24000
rng=np.random.default_rng(576204)
tau=2*np.pi

def time(sec): return np.arange(round(sec*R))/R
def tone(t,f,phase=0): return np.sin(tau*f*t+phase)
def noise(t,lo,hi,slope=0):
    """Band-limited periodic noise with raised spectral shoulders (no loop seam)."""
    N=len(t); f=np.fft.rfftfreq(N,1/R)
    weights=(np.maximum(f,lo)/max(1,lo))**(-slope)
    weights *= (1-np.exp(-(f/max(1,lo))**4))*np.exp(-(f/hi)**4)
    sp=(rng.normal(size=len(f))+1j*rng.normal(size=len(f)))*weights; sp[0]=0
    x=np.fft.irfft(sp,n=N); return x/max(1e-8,np.sqrt(np.mean(x*x)))
def env(t,hit,end):
    return np.sin(.5*np.pi*np.clip(t/hit,0,1))**2*np.sin(.5*np.pi*np.clip((t[-1]-t)/end,0,1))**2
def render(name,data,target=.17):
    signal=np.asarray(data); signal-=np.mean(signal)
    signal*=min(target/(np.sqrt(np.mean(signal**2))+1e-9),.80/(max(abs(signal))+1e-9))
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','f32le','-ar',str(R),'-ac','1','-i','-','-map_metadata','-1','-c:a','libvorbis','-q:a','3','-metadata','artist=Blogger Life Atelier','-metadata','license=CC0-1.0',str(OUT/(name+'.ogg'))],input=signal.astype('<f4').tobytes(),check=True)
    print(name, round(len(signal)/R,2), round(np.sqrt(np.mean(signal**2)),3))
def loop_osc(t,cycles,depth): return 1+depth*np.sin(tau*cycles*t/(len(t)/R))

# Window leakage: low-pass road wash below conversation level; two independent noise fields.
t=time(16); skyline=noise(t,40,360,.5)*.8*loop_osc(t,2,.19)+noise(t,240,850,.55)*.17*loop_osc(t,3,.3)
render('window_city',skyline,.135)
# Indoor refrigerator: mains partials, unequal compressor pulsation and cabinet resonance.
t=time(8)
compressor=(tone(t,50,.2)*.24+tone(t,100,.35)*.38+tone(t,150,.7)*.15+tone(t,201.25)*.035+tone(t,246.5,.4)*.03)
compressor*=loop_osc(t,21,.07)
render('fridge_motor',compressor+noise(t,55,390,.55)*.2+noise(t,410,820,.2)*.015,.145)
# PC fan: air passing the blades; distinct from the stable, bassier refrigerator.
t=time(9)
fan=(noise(t,185,1700,.45)*.55+noise(t,1150,2650,.1)*.085)*loop_osc(t,4,.09)
fan+=tone(t,192)*.105+tone(t,384,.8)*.04+tone(t,578)*.013
render('pc_air',fan,.14)
# Night: quieter exterior with distant insects and wind in the trees, no bright hiss.
t=time(16)
night=noise(t,110,620,.55)*.35*loop_osc(t,1,.27)
night+=.10*(tone(t,2010)+.33*tone(t,2103.5))*(.5+.5*tone(t,25))**4*(.5+.5*tone(t,.1875))**4
night+=.04*noise(t,790,1650,.3)*loop_osc(t,3,.25)
render('night_air',night,.12)
# Each car has its own crossing trajectory, tyre texture, speed and engine band.
for i,secs in enumerate([4.7,6.15,5.25],1):
    t=time(secs); u=t/secs
    shift=.5*(1+np.tanh((u-.48)*6.5)); base=[111,87,132][i-1]*(1-.30*shift+.014*np.sin(3*u))
    phase=tau*np.cumsum(base)/R; engine=np.sin(phase)+.39*np.sin(2*phase+.3)+.19*np.sin(3*phase+.7)+.09*np.sin(4*phase+.2)
    distance=(.19+.81*np.exp(-((u-.52)/.29)**2))*env(t,secs*.21,secs*.28)
    tyres=noise(t,245,1430,.48)*(.22+.34*np.exp(-((u-.51)/.22)**2))
    render('car_%d'%i,(engine*.24+tyres+noise(t,50,180,.2)*.16)*distance,.145)
# Finch-like chirps with individual phrasing, semitone glides, breath gaps and vibrato.
for i,(notes,pitches) in enumerate([
    ([.06,.22,.52,.71],[3100,2650,3300,2990]),
    ([.08,.42,.55,.9],[2450,2770,3020,2580]),
    ([.04,.18,.39,.82,1.02],[3060,3140,2900,2600,2850]),
],1):
    out=np.zeros(round((notes[-1]+.29)*R))
    for j,(start,hz) in enumerate(zip(notes,pitches)):
        dur=[.112,.084,.144,.115,.092][j]; t=time(dur); u=t/dur
        f=hz*(1+.19*np.sin(np.pi*u+.1*j)-.11*u+.014*np.sin(2*np.pi*20*t))
        phase=tau*np.cumsum(f)/R; s=np.sin(phase)+.13*np.sin(phase*2+.45)
        e=np.sin(np.pi*u)**1.4
        k=round(start*R); out[k:k+len(t)] += s*e*(.78+.22*np.cos(j))
    render('birds_%d'%i,out,.135)
# Quiet building details, picked from two stationary physical source positions at runtime.
for i in [1,2,3]:
    t=time(1.1); f=[282,421,334][i-1]
    tap=np.zeros(len(t))
    for j,off in enumerate([.08,.24+.025*i]):
        dt=np.maximum(0,t-off); gate=(t>=off)*np.minimum(1,dt/.008)
        tap+=gate*np.exp(-dt*(18+4*j))*(tone(dt,f)*.32+tone(dt,f*2.35)*.16+noise(t,240,1250,.3)*.16)*(.5**j)
    render('house_%d'%i,tap*env(t,.01,.16),.073)
