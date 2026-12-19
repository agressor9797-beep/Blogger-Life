from PIL import Image,ImageDraw,ImageFont
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',23)
def sheet(out,views):
 page=Image.new('RGB',(439*len(views),732),'#121e28');draw=ImageDraw.Draw(page)
 for i,(name,caption) in enumerate(views):
  draw.text((i*439+18,18),caption,font=font,fill='#80f3ce')
  page.paste(Image.open(name+'.jpg').crop((128,0,562,666)),(i*439,62))
 page.save(out+'.jpg',quality=96)
sheet('wardrobe',[('start','Базовый комплект'),('cover2','Худи'),('jeans','Плиссе'),('boots','Кроссовки')])
sheet('tests',[('small','Минимум'),('cover2','Обычные пропорции'),('large','Максимум')])
sheet('look',[('cover2','Спереди'),('side','Профиль'),('rear','Со спины')])
