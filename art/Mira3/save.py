exec(open('check.py').read().split('s.cycles.samples=7')[0])
src=open('../Mira2/publish.py').read()
exec(src[src.index('def export'):src.index('extras=')])
exec(src[src.index('def copy'):src.index('mob=copy')])
exec(src[src.index('def dec'):src.index('dec(mob')])
exec(src[src.index('def compact'):src.index('metal=[ob')])
select([q for q in s.objects if q.type=='CURVE']);b.ops.object.convert(target='MESH')
def collect(keys,name):
 return combine([q for q in s.objects if q.name.split('.')[0] in keys],name)
locks=collect(['Silk'],'Strands')
loops=collect(['Loop'],'Belt loops')
seams=collect(['Seam','Thread','Saddle','Selvedge'],'Stitching')
orn=collect(['Clasp','Filigree','Hardware','Enamel','Leather edge'],'Hardware')
strap=collect(['Belt','Waistband'],'Leather')
base=[q for q in s.objects if q.type=='MESH']
select(base);export('Mira')
aim(cam,(0,-4,0),(0,0,0));cam.data.ortho_scale=2;s.render.resolution_x=720;s.render.resolution_y=1440
s.cycles.samples=32
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Mira.blend'),compress=True)
