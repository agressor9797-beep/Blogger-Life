from PIL import Image
import numpy as np
rng=np.random.default_rng(42)
x,y=np.indices((512,512))
def noise(n):
 return np.asarray(Image.fromarray(rng.normal(0,1,(n,n)).astype('f')).resize((512,512),Image.Resampling.BICUBIC))
v=noise(512)*.094+np.sin((x+y*2)*np.pi/6)*.19+noise(112)*.067+.5
a=.5+noise(15)*.086+noise(40)*.05+noise(5)*.10
Image.fromarray(np.uint8(255*np.clip(np.stack([.5+np.roll(v,1,0)-v,.5+np.roll(v,1,1)-v,v,a],2),0,1))).save('fiber.png')
