from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
dirs=[Path('before'),Path('final')]
def frames(d):
 return [l for l in (d/'run.log').read_text().splitlines() if l.startswith('FRAME ')]
print("draw counts match",frames(dirs[0])==frames(dirs[1]),len(frames(dirs[1])))
data=[]
for p in sorted(dirs[1].glob('*.png')):
 a,b=[np.asarray(Image.open(d/p.name).convert('RGB'),dtype=np.int16) for d in dirs]
 x=np.abs(a-b);data.append(x)
 print(p.stem,round(x.mean(),6),x.max(),np.count_nonzero(x.max(axis=2)))
if data:
 y=np.stack(data)
 print('total',y.size//3,'MAE',y.mean(),'max',y.max(),'changed',np.count_nonzero(y.max(axis=-1)),'over 4',np.count_nonzero(y.max(axis=-1)>4))
if len(data)==15:
 img=Image.new('RGB',(1286,922),'#14222e');pen=ImageDraw.Draw(img);font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',22)
 for i,d in enumerate(dirs):
  pen.text((16+646*i,10),['№87   /   Light','№89   /   Ultra'][i],font=font,fill='white')
  for j,name in enumerate(['1125-0','780-1','1350-3']):
   img.paste(Image.open(d/(name+'.png')),(646*i,46+294*j))
 img.save('Comparison89.png')
