"""Generate Russian shop-thumbnail miniature from approved, actually rendered front/rear PNG pair."""
import sys
from PIL import Image,ImageOps
from pathlib import Path
src1,src2,out=map(Path,sys.argv[1:]); canvas=Image.new('RGB',(480,480),(201,182,174))
for i,p in enumerate((src1,src2)):
 im=Image.open(p).convert('RGB');w,h=im.size
 # Original editorial shots contain the full outfit. Crop only redundant side margins.
 im=im.crop((int(w*.15),int(h*.03),int(w*.85),int(h*.97)))
 im=ImageOps.fit(im,(239,480),method=Image.Resampling.LANCZOS)
 canvas.paste(im,(i*241,0))
canvas.save(out,quality=92,optimize=True)
