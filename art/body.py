import numpy as np
f=open("body.bin","rb")
def arr(t):
 return np.frombuffer(f.read(int.from_bytes(f.read(4),"little")),dtype=t)
P=arr('f').reshape(-1,3)
F=arr('i').reshape(-1,3)
B=arr('i').reshape(len(P),-1)
W=arr('f').reshape(len(P),-1)
names=f.read().decode().splitlines()
