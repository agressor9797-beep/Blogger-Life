from PIL import Image,ImageDraw,ImageFont
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',28)
for title,items in [('Comparison',['jacket','jeans','shoes']),('Fit',['top','min','max'])]:
 out=Image.new('RGB',(1348,2048),'#121e28');draw=ImageDraw.Draw(out)
 for col,p in enumerate(['before','after']):
  draw.text((col*678+30,20),['До','После'][col],font=font,fill=['white','#80f3ce'][col])
  for i,name in enumerate(items):
   out.paste(Image.open(p+name+'.png'),(col*678,72+659*i))
 out.save(title+'.jpg',quality=95)
