"""Use the matching #81 body/grading field identically on the Kitty Dreams sewing mesh."""
from hip_field import change
def field(p,w,l,r,h):
 out=w.copy();ids=[h,l,r];out[:,ids]=change(p,*w[:,ids].T,half_width=.115,center_hip=.30,low=(.670,.835),high=(.925,1.005));return out
