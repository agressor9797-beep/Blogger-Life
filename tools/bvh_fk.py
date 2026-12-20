import numpy as np, pathlib, sys
from scipy.spatial.transform import Rotation as R
def load(path):
 h,m=path.read_text().split('MOTION'); names=[]; parent=[]; off=[]; channels=[]; st=[]
 for line in h.splitlines():
  w=line.split()
  if not w:continue
  if w[0] in ('ROOT','JOINT','End'):
   names.append(w[1] if w[0]!='End' else names[st[-1]]+'End'); parent.append(st[-1] if st else -1); channels.append([]); off.append([]); st.append(len(names)-1)
  elif w[0]=='}':st.pop()
  elif w[0]=='OFFSET': off[-1]=list(map(float,w[1:]))
  elif w[0]=='CHANNELS':channels[-1]=w[2:]
 lines=m.strip().splitlines(); dt=float(lines[1].split()[-1]); x=np.loadtxt(lines[2:]); n=len(x); loc={}; glob={}; pos={}; k=0
 for i,(nm,p,offset,ch) in enumerate(zip(names,parent,off,channels)):
  a=x[:,k:k+len(ch)]; k+=len(ch)
  rot=R.from_euler('ZXY',a[:,-3:],degrees=True) if len(ch) else R.from_quat([[0,0,0,1]]*n)
  par=names[p];loc[nm]=rot
  glob[nm]=glob[par]*rot if p>=0 else rot
  pos[nm]=pos[par]+glob[par].apply(offset) if p>=0 else a[:,:3]
 return dt,names,pos,glob,loc
