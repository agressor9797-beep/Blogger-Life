from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
dirs=[Path('before'),Path('final')]
def frames(d):
 return [l for l in (d/'run.log').read_text().splitlines() if l.startswith('FRAME ')]
print("draw and primitive rows identical",frames(dirs[0])==frames(dirs[1]),len(frames(dirs[1])))
data=[]
for p in sorted(dirs[1].glob('*.png')):
 a,b=[np.asarray(Image.open(d/p.name).convert('RGB'),dtype=np.int16) for d in dirs]
 x=np.abs(a-b);data.append(x)
 print(p.stem,round(x.mean(),6),x.max(),np.count_nonzero(x.max(axis=2)))
if data:
 y=np.stack(data)
 print('total',y.size//3,'MAE',y.mean(),'max',y.max(),'changed',np.count_nonzero(y.max(axis=-1)),'over 4',np.count_nonzero(y.max(axis=-1)>4))
if len(data)==24:
 img=Image.new('RGB',(1286,922),'#14222e');pen=ImageDraw.Draw(img);font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',22)
 for i,d in enumerate(dirs):
  pen.text((16+646*i,10),['№89   /   Ultra','№90   /   GPU'][i],font=font,fill='white')
  for j,name in enumerate(['1125-5','780-1','1350-3']):
   img.paste(Image.open(d/(name+'.png')),(646*i,46+294*j))
 img.save('Comparison90.png')

for k in dirs:
 f=[l.split() for l in frames(k)]
 print(k,'draws',sum(int(x[-2]) for x in f),'primitives',sum(int(x[-1]) for x in f))
 if len(f)==24:print('entry',f[5])
