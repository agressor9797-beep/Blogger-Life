"""Original 1k sRGB atlas for the sunset study. All decoration is painted by this source.
Pillow >= 9. 0–1 herbarium prints; 2–6 original travel snapshots; 7 laptop;
8 foliage; 9 woven stripe; 10 warm walnut; 11 cork; last strip: index swatches."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import math, random, json
from PIL import ImageFilter
P=Path(__file__).parent
random.seed(5422)
S=256
atlas=Image.new("RGB",(1024,1024),(116,110,93))
pal={
'shelf':'985d40','frameraised':'b77b51','framegold':'c3a36a','framelight':'dfbb81','framedark':'5e493a','paper':'eee5c9','shadow':'5d614c','brass':'997442','bronze':'67513b','dark':'3a3f39','stem':'70834e','leafback':'597149','olive':'78864e','soil':'594434','green':'456455','leathergreen':'486b5e','leatherred':'ad5947','leathertan':'b58b5e','leatherblue':'627d82','lettuce':'819251','ink':'394941','linen':'d0c3a2','ceramic':'e2cfad','potshade':'b59c7d','snow':'f3e5c4','glaze':'c9a989','peach':'d19a76','cabinet':'829079','cablight':'a6ae93','sage':'758975','tea':'744d35','latte':'aa7950','crema':'d8ad76','steel':'96a399','espresso':'483b2d','moss':'839b5a','darkleaf':'586c44','edge':'9ba267','pages':'e1ceac'}
pos={k:(int(i%16)*64+32,768+int(i/16)*64+32) for i,k in enumerate(pal)}
def font(sz,serif=True):
 f='/usr/share/fonts/truetype/dejavu/DejaVu'+('Serif' if serif else 'Sans')+'.ttf'
 try: return ImageFont.truetype(f,sz)
 except: return ImageFont.load_default(size=sz)
def sub(im,slot):
 atlas.paste(im,(slot%4*256,slot//4*256))
def stipple(im,n,alpha):
 d=ImageDraw.Draw(im,'RGBA')
 for i in range(n):
  x=random.randrange(256);y=random.randrange(256)
  d.point((x,y),fill=((80,68,34,alpha) if i%2 else (245,235,201,alpha)))
for idx in range(2):
 im=Image.new('RGB',(256,256),'#e7d8b7' if not idx else '#e9d8bd'); d=ImageDraw.Draw(im)
 d.rectangle((12,12,243,243),outline='#beaa88',width=1)
 d.text((24,23),'ATELIER  •  BOTANIQUE',font=font(9,False),fill='#756c53')
 d.text((222,23),str(idx+1).zfill(2),font=font(8,False),fill='#756c53')
 d.line((27,38,227,38),fill='#b9ac8c')
 if idx==0:
  # Raised arch of a split-leaf philodendron. Background slits belong to the print.
  leaf=[(126,185),(108,176),(84,157),(60,122),(54,103),(55,83),(69,68),(90,72),(105,81),(105,66),(117,54),(133,52),(149,63),(164,80),(175,104),(169,141),(153,169)]
  d.polygon(leaf,fill='#536b50'); d.line([(126,202),(127,167),(123,128),(109,87)],fill='#9ba376',width=3)
  for yy,xlen in [(162,27),(148,45),(134,58),(120,60),(106,45),(93,34)]:
   cx=128-max(0,int((150-yy)*.21)); d.line([(cx,yy),(cx-xlen+4,yy-14),(cx-xlen,yy-23)],fill='#95a07b',width=2)
   d.line([(cx,yy),(cx+int(xlen*.65),yy-16),(cx+int(xlen*.76),yy-28)],fill='#94a27a',width=2)
  for sx,sy,ex,ey in [(55,91,93,110),(70,140,109,145),(78,154,109,156),(170,109,143,125),(176,127,144,141),(161,151,143,157)]:
   d.polygon([(sx,sy-5),(sx,sy+5),(ex,ey)],fill='#e7d8b7')
 else:
  d.line([(102,199),(112,153),(139,103),(156,62)],fill='#788264',width=3)
  for j in range(7):
   y=169-j*16; x=112+j*6; v=(-1)**j; tip=(x+v*(30+((j*11)%16)),y-29)
   pts=[(x,y),(x+v*15,y-2),(tip[0],tip[1]+11),tip,(tip[0]-v*8,tip[1]+3),(x+v*6,y-16)]
   d.polygon(pts, fill=['#657650','#889567','#617657'][j%3]);d.line([(x,y),tip],fill='#a0a77e',width=1)
 d.text((28,211),'Monstera deliciosa' if not idx else 'Salvia officinalis',font=font(15),fill='#566148')
 d.text((28,232),'ÉTUDE AU JARDIN   /   COLLECTION  ONE',font=font(6,False),fill='#756d55')
 stipple(im,13000,18);sub(im,idx)
def grad(a,b,t):return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
for j in range(5):
 im=Image.new('RGB',(S,S));d=ImageDraw.Draw(im)
 skies=[((106,155,168),(235,202,161)),((167,123,136),(250,203,146)),((148,159,165),(239,210,177)),((111,131,169),(239,171,153)),((143,175,154),(235,195,131))]
 a,b=skies[j]
 for y in range(S): d.line((0,y,255,y),fill=grad(a,b,y/265))
 cx=[176,77,136,188,100][j];cy=[82,83,72,76,88][j];r=[24,18,21,30,18][j];d.ellipse((cx-r,cy-r,cx+r,cy+r), fill='#ffe9b1')
 for i in range(13):
  x=random.randrange(-20,240); y=random.randrange(20,115); d.rounded_rectangle((x,y,x+random.randrange(10,55),y+random.randrange(1,3)),radius=2,fill=grad(a,b,.72))
 for n in range(3):
  color=[['#879a97','#688b8a','#315f64'],['#ca9a89','#a27073','#715a66'],['#a7ac9a','#7f927a','#5d7158'],['#a392a2','#80758e','#554f6a'],['#bac092','#8e9b71','#687d65']][j][n]
  pts=[(-1,260)];h0=133+n*22
  for x in range(-10,275,2):
   yy=h0+16*math.sin(x*.019+n*2+j)+9*math.sin(x*.06+j+n*4)+3*math.sin(x*.115)
   pts.append((x,yy))
  pts.append((260,260));d.polygon(pts,fill=color)
 d.polygon([(0,228),(45,205),(125,194),(167,189),(256,180),(265,256),(0,256)],fill=grad(a,b,.60))
 for k in range(45):
  x=random.randint(0,255);y=random.randint(218,255);d.line((x,y,x+random.randint(4,22),y),fill=grad(a,b,.75))
 for k in range(22):
  x=random.choice([random.randint(-10,43),random.randint(216,265)]);y=random.randint(215,241);s=random.randint(5,36);d.polygon([(x,y-s),(x-s*.28,y),(x+s*.28,y)],fill=['#345c57','#73514d','#506550','#514965','#526745'][j])
 stipple(im,6000,15);sub(im,2+j)
# Active editor laptop, in-universe software, no copied screenshots.
im=Image.new('RGB',(256,256),'#25313d');d=ImageDraw.Draw(im)
d.rectangle((7,10,249,21),fill='#394650');d.text((12,10),'АТЕЛЬЕ    /    МОНТАЖ',font=font(7,False),fill='#dce8df')
pic=atlas.crop((512,0,768,256)).resize((162,106));im.paste(pic,(12,30));d.rectangle((183,29,245,136),fill='#35444f');d.text((188,34),'КЛИПЫ',font=font(7,False),fill='#9cabbd')
for k in range(4):d.rectangle((189,51+k*19,209,65+k*19),fill=['#cba77f','#a5b8ab','#c08675','#93a8af'][k]);d.line((214,56+k*19,237,56+k*19),fill='#798a96')
for k in range(7):
 Y=154+k*12; d.line((12,Y,246,Y), fill='#4a535a')
 for a in range(2+(k%2)):
  x=27+a*66+(k%3)*8;d.rounded_rectangle((x,Y+2,x+45+(k*7)%27,Y+9),2,fill=['#79a49c','#bf897f','#9a8ab1','#d0a76e'][k%4])
d.line((141,148,141,243),fill='#ffd887',width=2);sub(im,7)
# Continuous opaque leaf painting. Geometry, not alpha, gives leaf silhouette.
im=Image.new('RGB',(256,256));d=ImageDraw.Draw(im)
for y in range(256):
 for x in range(256):
  dist=abs(x-128)/128;t=y/255;grain=2*math.sin(50*t+dist*8)+random.gauss(0,1.5)
  a=(96,119,63) if x<128 else (80,106,58);im.putpixel((x,y),tuple(max(0,min(255,int(c+(1-dist)*(12 if i<2 else 4)+t*8+grain))) for i,c in enumerate(a)))
for yy in range(29,251,29):
 for s in (-1,1):d.line([(128,yy),(128+s*35,yy-8),(128+s*81,yy-24),(128+s*120,yy-42)], fill='#83975c',width=2)
d.line([(128,254),(129,190),(125,106),(128,0)],fill='#a4ab73',width=3)
sub(im,8)
im=Image.new('RGB',(256,256),'#d9c8a9');d=ImageDraw.Draw(im)
for Y in (14,24,222,230):d.rectangle((0,Y,255,Y+3),fill='#68817a')
for x in range(0,256,2): d.line((x,0,x,255), fill=None) if False else None
for y in range(256):
 for x in range(256):
  c=im.getpixel((x,y));off=(3 if ((x//2+y//2)%2)==0 else -2)+random.randrange(-3,4);im.putpixel((x,y),tuple(max(0,min(255,i+off)) for i in c))
sub(im,9)
im=Image.new('RGB',(256,256));d=ImageDraw.Draw(im)
for y in range(256):
 for x in range(256):
  pat=5*math.sin(y*.28+.73*math.sin(x*.040+y*.01))+2*math.sin(y*1.08+math.sin(x*.034))+random.uniform(-3,3)
  im.putpixel((x,y),(int(168+pat),int(120+pat),int(84+pat)))
sub(im,10)
im=Image.new('RGB',(256,256),'#ae805e');d=ImageDraw.Draw(im)
for k in range(25000):
 x=random.randrange(256);y=random.randrange(256);s=random.choice((1,1,1,2,2,3));v=random.randrange(-13,15);d.rectangle((x,y,x+s,y+1),fill=(174+v,128+v,94+v))
sub(im,11)
d=ImageDraw.Draw(atlas)
for k,xy in pos.items():x,y=xy;d.rectangle((x-32,y-32,x+31,y+31),fill='#'+pal[k])
atlas.save(P/'sunset_decor_atlas.png',optimize=True)
(P/'sunset_palette.json').write_text(json.dumps(pos))
