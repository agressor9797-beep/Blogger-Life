exec(open('common.py').read())
def select(obs):
 b.ops.object.select_all(action='DESELECT')
 for ob in obs:ob.select_set(True)
 b.context.view_layer.objects.active=obs[0]
def combine(obs,name):
 select(obs)
 if len(obs)>1:b.ops.object.join()
 ob=obs[0];ob.name=name;return ob
exec(open('../Mira2/face.py').read().split('white=material')[0])
exec(open('../Mira2/details.py').read().split("paths('Cotton")[0])
exec(open('../Mira2/groom.py').read().split('def lock')[0])
B=b.data.objects
