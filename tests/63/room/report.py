"""Generate contact sheet exclusively from actual Godot frame buffers. No retouch."""
from PIL import Image,ImageFont,ImageDraw
from pathlib import Path
import sys,json,numpy as np
p=Path(sys.argv[1]);out=Image.new('RGB',(1012,1280),'#1c2929');d=ImageDraw.Draw(out)
def font(size,bold=False): return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if bold else '')+'.ttf',size)
d.text((20,16),'Ателье • интерьер',font=font(35,True),fill='#eadfc8')
d.text((20,72),'№62 · до',font=font(24,True),fill='#d6c9b0')
d.text((514,72),'№63 · после',font=font(24,True),fill='#a8ded0')
rows=[('desk-0480','08:00'),('desk-0780','13:00'),('desk-1125','18:45'),('desk-1380','23:00'),('hall','Прихожая')]
a,b=[json.loads((p/v/'metrics.json').read_text()) for v in ['before','after']]
summary={}
for i,(k,label) in enumerate(rows):
 y=110+i*227
 for j,version in enumerate(['before','after']):
  im=Image.open(p/version/(k+'.png')).convert('RGB')
  if k.startswith('desk'):box=(248,196,744,416)
  else:box=(242,106,738,326)
  im=im.crop(box);out.paste(im,(12+j*500,y))
  d.rounded_rectangle((22+j*500,y+8,158+j*500,y+36),radius=8,fill='#283635')
  d.text((30+j*500,y+10),label,font=font(16,True),fill='white')
 x,yimg=[np.array(Image.open(p/v/(k+'.png')).convert('RGB')).astype('int16') for v in ['before','after']]
 diff=np.abs(x-yimg)
 assert a['frames'][k]['camera']==b['frames'][k]['camera']
 assert a['frames'][k]['dawn_gold_night']==b['frames'][k]['dawn_gold_night']
 summary[k]={'pixels_changed_above_3_255':int(((diff>3).any(2)).sum()),'total_pixels':x.shape[0]*x.shape[1],'average_abs_RGB_delta_per_channel_255':float(np.mean(diff)),'draw_calls':[f['frames'][k]['draw_calls'] for f in [a,b]],'reported_primitives':[f['frames'][k]['primitives'] for f in [a,b]]}
assert a['occlusion']==b['occlusion']
d.text((20,1248),'Кропы 1:1 из Godot 4.5.1 • GLES Compatibility • одинаковые камеры и настройки',font=font(16),fill='#c1cfc7')
out.save(p/'comparison-room63.jpg',quality=92,optimize=True)
(p/'comparison.json').write_text(json.dumps(summary,indent=2))
