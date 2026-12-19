exec(open('init.py').read())
for k in ['body','shirt','sneakers']:
 x,y,z=np.array([v.co[:] for v in B[k].data.vertices]).T*1000
 print(k,x.max(),z.min(),z.max())
 for h in range(50,1400,50):
  i=(abs(z-h)<15)&(x>0)
  if i.any():print(h,*[round(t) for t in (x[i].min(),x[i].max(),-y[i].max(),-y[i].min())])
