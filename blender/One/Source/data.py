import numpy as np,sys,json,struct
from pathlib import Path
from hair_gradient63 import parse,attr
j,buf=parse(Path('base/one.glb'));buf=bytearray(buf)
def read(p,k):return attr(j,buf,p['attributes'][k])
