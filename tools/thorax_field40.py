"""One, #40. Anatomical sculpt cage in original glTF metres (+Y up, +Z front).
rest_sculpt(p): #39 -> #40 rest. endpoint_delta(p,compact): #40 -> key displacement.
No global scale, no correction outside anterior thorax. All arrays Nx3.
"""
import numpy as np
def gate(a,b,x):
 t=np.clip((x-a)/(b-a),0.,1.);return t*t*(3.-2.*t)
def bell(x):return np.exp(-x*x)
def rest_sculpt(p):
 x,y,z=p.T; u=np.abs(x)
 w=gate(.008,.088,z)*(1-gate(.104,.156,u))*gate(1.122,1.173,y)*(1-gate(1.309,1.365,y))
 # Redistribute rather than inflate: lower carried pole; broaden lateral wall,
 # pare the pointed center; retain the sternum & stay out of clavicle/underarm.
 core=bell((u-.054)/.052)*bell((y-1.213)/.049)
 upper=bell((u-.060)/.070)*bell((y-1.256)/.047)
 lower=bell((u-.064)/.052)*bell((y-1.183)/.040)
 flank=bell((u-.094)/.034)*bell((y-1.208)/.052)
 front=-.0103*core-.0066*upper+.0033*lower+.0038*flank
 lateral=(.0035*core+.0018*lower)*np.tanh(x/.03)
 vertical=-.0073*core-.0028*lower+.0008*upper
 return p+w[:,None]*np.column_stack([lateral,vertical,front])
def endpoint_delta(p,compact=False):
 x,y,z=p.T;u=np.abs(x)
 w=gate(.005,.09,z)*(1-gate(.114,.172,u))*gate(1.11,1.162,y)*(1-gate(1.308,1.362,y))
 # Two independently shaped targets. Larger volume expands footprint laterally
 # and inferiorly; compact pose redistributes volume up against chest wall.
 lower=bell((u-.061)/.063)*bell((y-1.194)/.057)
 upper=bell((u-.056)/.069)*bell((y-1.241)/.055)
 outer=bell((u-.092)/.043)*bell((y-1.215)/.060)
 mid=bell(x/.031)*bell((y-1.222)/.072)
 if compact:
  dz=-.0160*lower-.0056*upper-.0007*outer+.0014*mid
  dy=.0042*lower+.0009*outer;dx=(-.0029*lower-.0011*outer)*np.tanh(x/.033)
 else:
  dz=.0160*lower+.0099*upper+.0037*outer-.0036*mid
  dy=-.0062*lower-.0012*outer;dx=(.0048*lower+.0016*outer)*np.tanh(x/.033)
 return w[:,None]*np.column_stack([dx,dy,dz])
