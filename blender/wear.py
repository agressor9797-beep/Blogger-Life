from PIL import Image
from pathlib import Path
import numpy as np
r=np.random.default_rng(71)
def grain(power):
    f=np.fft.fftfreq(512)
    a=np.fft.ifft2(np.fft.fft2(r.normal(size=(512,512)))*(f[:,None]**2+f[None,:]**2+.00005)**(-power/2)).real
    return (a-a.mean())/a.std()
a=grain(1.38)
b=grain(.69)
c=grain(.2)
Image.fromarray((128+np.stack((a,b,c),2)*43).clip(0,255).astype('uint8')).save(Path(__file__).resolve().parents[1]/'project/data/wear.png')
