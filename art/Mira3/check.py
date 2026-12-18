exec(open('init.py').read())
exec(open('cloth.py').read())
exec(open('hair.py').read())
s.cycles.samples=7
render('bust',-15,.716,.55,600,660)
render('rearhair',152,.628,.76,500,680)
render('side',78,.12,.65,500,640)
render('waist',0,.12,.58,600,540)
