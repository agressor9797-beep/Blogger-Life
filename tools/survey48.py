"""Identify candidates using measured movement, turns, cadence, and toe minima."""
import sys,pathlib
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.signal import find_peaks
from bvh_fk import load
for path in sorted(pathlib.Path(sys.argv[1]).glob('Female1_*.bvh')):
 if not any(k in path.name for k in ('_B','_C02','_C03','_C04','_C05','_D1','_A01')):continue
 dt,_,p,r,_=load(path)
 h=p["Hips"]*.01;n=len(h)
 vel=gaussian_filter1d(np.gradient(h[:,[0,2]],axis=0),4,axis=0)/dt
 heading=np.unwrap(np.arctan2(vel[:,0],vel[:,1]))*180/np.pi
 speed=np.linalg.norm(vel,axis=1)
 print('\n',path.name,n,'direction and m/s:',[(i,round(speed[i],2),round(heading[i])) for i in range(0,n,15)])
 for s in ["Left","Right"]:
  T=p[s+"ToeBaseEnd"]*.01
  footv=np.linalg.norm(np.gradient(T[:,[0,2]],axis=0),axis=1)/dt
  print(s,'swingvel',find_peaks(footv,distance=9,prominence=.30)[0].tolist())
