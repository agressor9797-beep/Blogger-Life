# Recess the sockets beneath the temples. Preserve the underlying UV.
for v in m.vertices:
 x,t,d=loc(v.co);a=abs(x)
 if 68<t<118 and a<30 and d>21:
  q=min(1,(d-21)/8,max(0,(30-a)/7),max(0,(a-3)/6),max(0,(t-68)/21),max(0,(118-t)/11))
  target=40.9-.017*a*a-.081*(t-89)-1.04*exp(-((t-98)/4)**2)+1.4*exp(-((t-105)/5)**2)
  v.co=P(x,t,d+(target-d)*q*.92)
 if 138<t<201 and 28<a<74 and d< -3:
  v.co.z+=.004*sin((x+14)*.11)*exp(-((t-172)/14)**2)
m.update();b.context.view_layer.update()
