# Garment binding, topstitching and inlaid belt hardware.
paths('Binding',(.023,.016,.023),.42,0,1.27)
for sg in (-1,1):
 line([point(sg*float(np.interp(t,[173,209,236,267,298],[34,31,24,13.2,0])),t,r=1.05) for t in range(174,299,2)],True)
paths('Flat fell',(.24,.32,.45),.77,0,.61)
for sg in (-1,1):
 for gap in (0,2.1):
  line([point(sg*(29+gap+40*u),369+27*u**.56+gap,r=.48) for u in np.linspace(0,1,25)])
paths('Flax',(.77,.59,.39),.74,0,.32)
for sg in [-1,1]:
 for j in range(14):
  line([point(sg*(29.7+40*u),370+27*u**.56,r=.8) for u in np.linspace(j/14,(j+.65)/14,3)])
 for j in range(13):
  line([point(sg*(20+57*u),458-18*u+1.6*sin(u*7),r=.62) for u in np.linspace(j/13,(j+.6)/13,3)])
paths('Brass',(.76,.415,.155),.28,.87,.94)
for sg in (-1,1):
 line([point(sg*(9+6*cos(a)),357+7*sin(a),r=1.35) for a in np.linspace(-2.39,2.39,22)])
line([point((12.6+1.74*cos(4*a))*sin(a),357+(11.2+1.74*cos(4*a))*cos(a),r=1.4) for a in np.linspace(0,tau,49)])
paths('Gilt stitching',(.52,.33,.2),.65,.2,.29)
for sg in (-1,1):
 for j in range(16):
  line([point(sg*x,356-.17*x,r=.56) for x in np.linspace(18+j*2.35,19.5+j*2.35,3)])
paths('Herringbone',(.65,.62,.56),.62,0,.61)
for sg in [-1,1]:
 for j in [-1,1]:
  line([point(sg*(46+j*(13+2*u)),900+30*u,r=.41) for u in np.linspace(0,1,14)])
 line([point(sg*(46+x),936-4*(x/18)**2,r=.41) for x in range(-18,19,2)])
# Nails follow the dorsal surface on each hand
nail=material('Shell pink',(.76,.38,.32),.29)
for sg in (-1,1):
 for d,t in [(10,512),(-1,516),(-12,512),(-22.35,502)]:
  def npatch(u,v):
   y=d+(u-.5)*3.91*(.8+.2*sin(pi*v));q=t+(v-.5)*6.8+1.8*(u-.5)**2
   hit,pt,n,i=o.ray_cast(P(187*sg,q,y),(-sg,0,0))
   if not hit or abs(pt.x)<.24:
    hit,pt,n,i=o.ray_cast(P(187*sg,q,d),(-sg,0,0));pt.y=-y/500
    assert hit and abs(pt.x)>.24
   return pt+V((sg*(.00035+.00081*sin(pi*u)*sin(pi*v)),0,0))
  ob=grid('Manicure',nail,6,6,npatch)
  if ob.data.polygons[16].normal.x*sg<0:ob.data.flip_normals()
