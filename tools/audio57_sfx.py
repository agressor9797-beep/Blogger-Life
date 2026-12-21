#!/usr/bin/env python3
"""Atelier 57 • original offline Foley (no input samples), deterministic PCM16 renders.
Requires Python 3, numpy, scipy. Run from anywhere. Use --out for another directory.
All waveform, instrument and effect designs are in this source; no redistributable
third-party samples or SoundFonts are required. See audio57_sfx_LICENSE.txt.
"""
from pathlib import Path
import argparse, wave, hashlib, csv
import numpy as np
from scipy import signal
SR=32000
TWO=2*np.pi
ROOT=Path(__file__).resolve().parent
SURF=['wood','carpet','tile']
ACTIONS='cloth chair_sit chair_up eat yawn closet_open closet_close fridge_open fridge_close dress key mouse pc_on record_start record_end edit_done publish money purchase delivery notify level_up ui'.split()
TARGET={'step_wood_bare':-10.5,'step_wood_shoe':-8.5,'step_carpet_bare':-15.5,'step_carpet_shoe':-13.0,'step_tile_bare':-10,'step_tile_shoe':-8,'cloth':-15,'dress':-10,'key':-12.5,'mouse':-14,'ui':-13,'yawn':-11,'eat':-13,'level_up':-9,'notify':-10}
class Studio:
 def __init__(self,id):
  digest=hashlib.sha256(('atelier-fi/57/'+id).encode()).digest()
  self.r=np.random.default_rng(int.from_bytes(digest[:8],'little')); self.y=np.zeros(4*SR)
 def u(self,a,b):return self.r.uniform(a,b)
 def a(self,d):return np.arange(int(d*SR))/SR
 def put(self,t,x,g=1):
  s=round(t*SR); n=min(len(x),len(self.y)-s)
  if n>0: self.y[s:s+n]+=x[:n]*g
 def over(self,d,p,k):
  return np.interp(self.a(d)/d,p,k)
 def noise(self,t,lo,hi):
  x=self.r.normal(size=len(t))
  b=signal.butter(2,[max(18,lo),min(SR*.46,hi)],fs=SR,btype='bandpass',output='sos')
  x=signal.sosfilt(b,x); return x/max(.001,np.sqrt(np.mean(x*x)))
 def burst(self,s,g,lo,hi,dec,att=.002):
  t=self.a(dec*6+att*3); self.put(s,self.noise(t,lo,hi)*(-np.expm1(-t/att))*np.exp(-t/dec),g)
 def modal(self,s,g,modes,dec,att=.0018,drop=.04):
  t=self.a(dec*6); y=np.zeros_like(t)
  for f,w,m in modes:
   f*=self.u(.971,1.029); phi=TWO*f*(t-drop*.035*np.expm1(-t/.035))
   y+=np.sin(phi)*np.exp(-t/(m*dec))*w
  self.put(s,y*(-np.expm1(-t/att)),g)
 def brush(self,s,g,d,lo,hi):
  t=self.a(d); q=np.linspace(0,d,9); amp=np.interp(t,q,self.r.uniform(.24,1.0,9))
  n=self.noise(t,lo,hi); self.put(s,n*amp*np.sin(np.pi*t/d)**1.5,g)
 def box(self,s,g,mat='wood',hard=.7):
  modes={'wood':[(129,1,.95),(241,.5,.75),(386,.33,.79),(732,.19,.56),(1283,.12,.43)],'metal':[(178,.8,.9),(391,.55,.72),(638,.4,.85),(1122,.25,.58),(2233,.19,.64)],'tile':[(186,.70,.85),(543,.42,.76),(1035,.22,.71),(1853,.15,.55),(2963,.10,.46)],'soft':[(120,.85,.77),(262,.27,.54),(510,.07,.45)]}
  self.modal(s,g,modes[mat],.045,.0019);self.burst(s,g*hard*.48,135,2700*hard+320,.012)
 def click(self,s,g,low=660,high=3500):
  self.burst(s,g,low,high,.0044,.0005);self.modal(s,g*.7,[(low*.56,1,1),(low*1.35,.48,.8),(low*2.35,.2,.6)],.009,.0008)
 def reflections(self,taps):
  dry=self.y.copy()
  for d,w in taps:
   i=round(d*SR);self.y[i:]+=dry[:-i]*w
 def note(self,s,f,d,g,kind='felt'):
  # Additive struck glass/felt with tiny detune and separate key transient.
  t=self.a(d); y=np.zeros_like(t); partials={'felt':[(1,1,1),(2,.31,.52),(3,.13,.37),(4.03,.05,.22)],'glass':[(1,1,1),(2.01,.26,.7),(2.76,.14,.4),(4.09,.06,.3)],'pad':[(1,1,1),(2,.18,.61),(3,.055,.5)]}[kind]
  for mult,weight,ds in partials:
   fr=f*mult; env=np.exp(-t/(d*.245*ds));y+=weight*(.88*np.sin(TWO*t*fr)+.12*np.sin(TWO*t*fr*1.002))*env
  self.put(s,y*(-np.expm1(-t/(.009 if kind=='pad' else .004)))*np.minimum(1,(d-t)/.033),g)
 def step(self,mat,shoe):
  sc=self.u(.94,1.06); t0=.003; toe=self.u(.053,.081) if shoe else self.u(.038,.059)
  floor={'wood':[(99,1,1),(177,.73,.78),(319,.48,1),(562,.31,.6),(935,.17,.54)],'tile':[(162,1,.74),(371,.44,.7),(773,.23,.7),(1973,.12,.6)],'carpet':[(94,1,.78),(170,.52,.65),(289,.17,.53)]}[mat]
  for of,g in [(0,1.0),(toe,.49 if shoe else .65)]:
   self.modal(t0+of,g,[(f*sc,w,m) for f,w,m in floor],{'wood':.056,'tile':.037,'carpet':.032}[mat],.0028 if shoe else .005)
   self.burst(t0+of,g*(.55 if shoe else .60),72 if shoe else 115,{'wood':1250,'tile':2050,'carpet':480}[mat]*(1.41 if shoe else 1),.012 if shoe else .017,.0018 if shoe else .0035)
   self.burst(t0+of,g*.18,650,{'wood':3450,'tile':4900,'carpet':1200}[mat],.007 if shoe else .012)
  if mat=='tile':
   self.reflections([(.013,.18),(.028,.11),(.044,.075),(.076,.03)])
  if mat=='carpet':self.brush(.016,.14 if shoe else .083,self.u(.11,.155),320,1900)
  if shoe and mat!='carpet':self.brush(toe+.009,.067,.088,490,2500)
  if not shoe and mat=='tile':
   for k in range(3):self.burst(toe+self.u(.013,.032),.078,700,2450,.004,.0019)
 def cloth(self,s=0,g=1,d=.36):
  self.brush(s,g*.67,d,300,2150);self.brush(s+d*.31,g*.33,d*.55,1200,4800)
  for k in range(8):
   self.burst(s+self.u(.012,d*.78),g*.05,620,3400,self.u(.002,.006),.0014)
 def creak(self,s,g,d,f):
  t=self.a(d); cycles=np.cumsum(f*(.74+.44*np.sin(np.pi*t/d)+.11*np.sin(TWO*3.25*t)+.035*np.sin(TWO*26*t)))/SR
  pulse=signal.sawtooth(TWO*cycles,width=.82)
  tone=signal.sosfilt(signal.butter(2,[170,1950],btype='bandpass',fs=SR,output='sos'),pulse)
  self.put(s,tone*np.sin(np.pi*t/d)**2*(.49+.51*np.sin(TWO*(22*t+5*t*t))**2),g)
 def yawn(self):
  # Breath-first, soft fully synthesized voiced exhale; no samples/voice likeness.
  s=.04; d=self.u(1.47,1.64);t=self.a(d);q=t/d
  self.brush(.002,.14,.61,380,2700);air=self.noise(t,140,3300)
  f0=np.interp(q,[0,.19,.39,.66,.85,1],[144,170,174,151,126,116])*self.u(.96,1.03)
  phase=np.cumsum(f0*(1+.012*np.sin(TWO*4.6*t)))/SR
  f1=np.interp(q,[0,.31,.54,.88,1],[335,525,552,318,270]); f2=np.interp(q,[0,.25,.55,.9,1],[1560,1260,1110,928,890])
  y=np.zeros_like(t)
  for n in range(1,41):
   h=f0*n
   w=(.14*np.exp(-h/1250)+.98*np.exp(-.5*((h-f1)/112)**2)+.55*np.exp(-.5*((h-f2)/176)**2)+.22*np.exp(-.5*((h-2480)/250)**2))/(n**.87)
   y+=np.sin(TWO*n*phase)*w
  breath=np.interp(q,[0,.18,.45,.76,1],[.21,.11,.08,.19,.12])
  self.put(s,y*np.sin(np.pi*q)**1.35+air*breath*np.sin(np.pi*q)**1.5)
 def mech(self,name):
  if name.startswith('chair'):
   sit=name=='chair_sit'; at=.14 if sit else .025; self.cloth(.0,.5,.36)
   self.creak(.058,.54,.31 if sit else .24,self.u(160,194))
   self.box(at,.83 if sit else .42,'wood',.48); self.brush(.22,.15,.19,110,740);return
  if name in ('closet_open','closet_close','fridge_open','fridge_close'):
   opened=name.endswith('open'); fridge=name.startswith('fridge')
   latch=.008 if opened else .296
   if fridge:
    self.brush(.019 if opened else .09,.32,.24,180,1180)
    self.modal(latch,.8,[(88,1,1),(158,.51,.73),(275,.34,.65),(668,.18,.41)],.065,.0035)
    self.burst(latch+.012,.34,90,850,.024,.004)
    self.click(latch+.012,.19,470,1800)
    if not opened:self.box(.32,.44,'metal',.26)
   else:
    self.click(latch,.4,680,2460)
    self.creak(.05,.4,.23,self.u(170,207));self.box(latch+.012,.8,'wood',.68)
   return
  if name=='eat':
   for s in [0,.16,.34]:
    s+=self.u(.0,.035)
    self.burst(s,.37,310,1750,.018,.0018);self.brush(s+.008,.12,.08,615,2380)
    for k in range(5):self.burst(s+self.u(.001,.036),.19,1100,4900,self.u(.002,.008),.001)
   return
  if name=='key':
   self.click(.003,.8,self.u(760,1020),4100); self.box(.004,.25,'soft',.4)
   self.click(self.u(.047,.075),.41,1280,3800);return
  if name=='mouse':
   self.click(.002,.86,self.u(1200,1520),4800);self.click(self.u(.031,.053),.37,1100,4300);return
  if name=='yawn':self.yawn();return
  if name=='cloth':self.cloth(d=self.u(.22,.36));return
  if name=='dress':self.cloth(.0,.77,.33);self.cloth(.14,.46,.39);self.click(.48,.22,720,2500);return
  if name=='delivery':
   # Corrugated parcel base, paper and a quiet doorbell.
   self.note(.002,622.25,.42,.21,'felt');self.note(.148,466.16,.52,.17,'felt')
   self.box(.60,.54,'soft',.73);self.brush(.62,.27,.30,420,3100);return
  # Short own motifs, quiet attack and tails. Cue variants shift timbre and
  # interval timing slightly without changing identity.
  if name=='ui':self.click(.001,.3,820,2450);self.note(.002,568,.070,.40,'felt');return
  motifs={
   'pc_on':[(0,196,.48,.44),(.13,293.66,.47,.30),(.21,392,.53,.27)],
   'record_start':[(0,349.23,.14,.66),(.09,523.25,.24,.63)],
   'record_end':[(0,523.25,.14,.61),(.10,349.23,.22,.58)],
   'edit_done':[(0,392,.24,.55),(.099,493.88,.28,.51),(.196,587.33,.44,.50)],
   'publish':[(0,293.66,.24,.54),(.103,440,.30,.58),(.244,587.33,.47,.53),(.258,739.99,.40,.19)],
   'money':[(0,880,.13,.46),(.051,1318.51,.19,.30),(.118,987.77,.25,.37)],
   'purchase':[(0,523.25,.17,.55),(.079,392,.20,.53),(.163,493.88,.32,.44)],
   'notify':[(0,554.37,.23,.51),(.126,739.99,.37,.45)],
   'level_up':[(0,293.66,.29,.45),(.119,369.99,.27,.46),(.234,440,.28,.48),(.351,587.33,.55,.49),(.365,739.99,.53,.23)]}
  if name=='pc_on':self.click(.0,.27,490,2350);self.brush(.07,.04,.57,330,1700)
  for s,f,d,g in motifs[name]:
   self.note(s*self.u(.97,1.03),f*self.u(.998,1.002),d,g*self.u(.93,1.03),'glass' if name in ('money','notify') else ('pad' if name=='pc_on' else 'felt'))
 def finish(self,id):
  y=signal.sosfilt(signal.butter(2,38,btype='highpass',fs=SR,output='sos'),self.y)
  peak=max(abs(y));trim=np.flatnonzero(abs(y)>peak*.0008)[-1]+1
  y=y[:min(len(y),trim+round(SR*.012))];y[:24]*=np.linspace(0,1,24);y[-48:]*=np.linspace(1,0,48)
  y=np.tanh(y*(1.15/peak));y*=10**((TARGET.get(id,-9.5)+self.u(-1,.35))/20)/max(abs(y))
  return np.round(y*32767).astype('<i2')

def main():
 ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--out',type=Path,default=ROOT.parent/'project/audio/sfx');ap.add_argument('--audit',type=Path,default=ROOT/'audio57_sfx_measurements.csv'); args=ap.parse_args();args.out.mkdir(parents=True,exist_ok=True)
 found=set();rows=[];files=0
 for group,variants in [(f'step_{s}_{f}',4) for s in SURF for f in ('bare','shoe')]+[(name,3) for name in ACTIONS]:
  for v in range(1,variants+1):
   name=f'{group}_{v}';b=Studio(name)
   if group.startswith('step_'):
    _,mat,f=group.split('_');b.step(mat,f=='shoe')
   else:b.mech(group)
   x=b.finish(group);p=args.out/(name+'.wav')
   with wave.open(str(p),'wb') as w:w.setparams((1,2,SR,0,'NONE','not compressed'));w.writeframes(x.tobytes())
   with wave.open(str(p),'rb') as w:
    assert(w.getnchannels(),w.getsampwidth(),w.getframerate())==(1,2,SR)
    src=w.readframes(w.getnframes());y=np.frombuffer(src,'<i2').astype(float)/32768
   digest=hashlib.sha256(src).hexdigest();pk=np.max(abs(y));rms=np.sqrt(np.mean(y*y))
   assert .06<pk<.67 and rms>.002 and len(y)/SR<2.8 and abs(y[0])+abs(y[-1])<.001 and digest not in found,name
   found.add(digest);rows.append([p.name,f'{len(y)/SR:.4f}',f'{20*np.log10(pk):.2f}',f'{20*np.log10(rms):.2f}',digest]);files+=1
 with args.audit.open('w') as f:
  writer=csv.writer(f);writer.writerow(['file','seconds','peak_dBFS','rms_dBFS','sha256_pcm']);writer.writerows(rows)
 print(f'{files} validated unique mono PCM16 assets, {sum((args.out/i[0]).stat().st_size for i in rows):,} bytes; individual durations/levels in {args.audit.name}')
if __name__=='__main__':main()
