# Export a second LOD using the editable master; discard secondary thread and ribbon accents.
exec(open('init.py').read())
src=open('../Mira2/publish.py').read()
exec(src[src.index('def export'):src.index('extras=')])
exec(src[src.index('def copy'):src.index('mob=copy')])
exec(src[src.index('def dec'):src.index('dec(mob')])
exec(src[src.index('def compact'):src.index('metal=[ob')])
base=[q for q in s.objects if q.type=='MESH']
main=[q for q in base if q.name.endswith(' shell')]
shorts=B['Shorts'];loops=B['Belt loops'];locks=B['Strands'];orn=B['Hardware']
mob=combine([copy(q) for q in main],'Base')
dec(mob,.48,True)
gar=combine([copy(shorts),copy(loops)],'Jeans');dec(gar,.53)
h=copy(locks);dec(h,.32)
metal=[orn,B['Fine silver']]
parts=[q for q in base if q not in main+metal+[shorts,loops,locks,B['Flyaway']]]
lite=compact(parts,'Detail',.51);dec(lite,.45)
gold=compact(metal,'Jewels',.32,.68);dec(gold,.46)
for nm in ['silk','denim']:
 mat=b.data.materials[nm];nt=mat.node_tree
 tex=next(node for node in nt.nodes if node.type=='TEX_IMAGE')
 im=b.data.images.new(nm+' LOD',512,512,alpha=False)
 im.pixels.foreach_set(np.fromfile(nm+'.bin','f').reshape(512,2,512,2,4).mean(axis=(1,3)).ravel())
 im.filepath_raw=os.path.abspath(nm+'-lod.png');im.file_format='PNG';im.save();im.pack();tex.image=im
select([mob,gar,h,lite,gold]);export('Mira-mobile')
