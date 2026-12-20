"""Outer bodice section in mm. Section roughness is a diagnostic of local bends (not a beauty score).
At fixed angular locations of original/rest dress, compare the second central difference at ±6 mm
through the transition below the bust. Reports the median, 95th percentile and rms across measurements.
Uses face-interior intersections with the same radial chart and selection on both versions.
"""
import numpy as np,sys,json
from pathlib import Path
from refit_upper40 import stream,projected_body,AS,YS,DA,DY
from scipy.ndimage import map_coordinates
base,final,output=map(Path,sys.argv[1:4]);rows=[]
for k in ['tennisdress','sportbra']:
 for label,D in [('40',base),('41',final)]:
  v,f=stream(D/'data/batch1'/(k+'.json'),20);m=projected_body(v[:,:3].astype(float),f)
  a=np.linspace(.27,.96,27);y=np.arange(1.165,1.261,.002)
  yc,ac=np.meshgrid(y,a,indexing='ij')
  def sample(d):return map_coordinates(m,[(yc+d-YS)/DY,(ac-AS)/DA],order=1,prefilter=False,mode='nearest')
  second=abs(sample(-.006)-2*sample(0)+sample(.006))*1000
  d=dict(cut=k,version=label,n=second.size,mean_abs_roundness_mm=round(second.mean(),3),p95_mm=round(np.quantile(second,.95),3));rows.append(d);print(d)
output.write_text(json.dumps(rows,indent=2))
