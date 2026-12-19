extends RefCounted

const NAMES=["Прямые","Хвост","Каре","Волны","Пучок"]
var source:Array
var node:MeshInstance3D
var current=-1
var extra:MeshInstance3D

func install(hair):
 node=hair
 source=node.mesh.surface_get_arrays(0)
 extra=MeshInstance3D.new()
 extra.name="Updo"
 node.add_child(extra)
 extra.extra_cull_margin=.55
 extra.material_override=node.get_surface_override_material(0)

static func shape(p:Vector3,style:int,front:bool)->Vector3:
 var d=maxf(0.,1.515-p.y)
 var f=smoothstep(0.,.16,d)
 if style==2:
  p.y+=d*(.76 if not front else .47)
  p.x*=1.-.29*f
  p.z*=1.-.10*f
 elif style==3:
  var phase=d*48.+p.x*23.
  p.x+=f*(.013*sin(phase)+signf(p.x)*.012)
  p.z+=f*.013*cos(phase)
 elif style==1 or style==4:
  if front:
   p.y+=d*.53
   p.x*=1.-.12*f
  else:
   var gather=smoothstep(0.,.255,d)
   var temple=smoothstep(.058,.125,absf(p.x))
   var taper=smoothstep(0.,.168,maxf(0.,1.581-p.y))
   p.x*=1.-.51*gather-.44*taper
   p.y+=d*.80+.025*gather+.028*temple*taper
   p.z=lerpf(p.z,-.036,maxf(gather,.75*taper))
 return p

func select(style):
 if current==style:return
 current=style
 var a=source.duplicate()
 var positions=source[Mesh.ARRAY_VERTEX].duplicate()
 var coords=PackedVector2Array()
 var normals=source[Mesh.ARRAY_NORMAL].duplicate()
 for i in positions.size():
  var p=positions[i]
  var front=p.z>-.018
  coords.append(Vector2(p.x,p.y))
  positions[i]=shape(p,style,front)
  if style!=0 and p.y<1.516:
   var n=normals[i]
   var t=n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
   var b=n.cross(t)
   var dt=shape(p+t*.0005,style,front)-positions[i]
   var db=shape(p+b*.0005,style,front)-positions[i]
   var normal=dt.cross(db).normalized()
   if normal.length_squared()>.9:normals[i]=normal
 a[Mesh.ARRAY_VERTEX]=positions
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_TEX_UV2]=coords
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var mat=extra.material_override
 node.mesh=mesh
 node.set_surface_override_material(0,mat)
 extra.visible=style in [1,4]
 extra.mesh=updo(style) if extra.visible else null

# Tapered locks swept along the tail or wound around a tilted bun.
static func center(style,i,u):
 var a=i*2.39996
 var r=sqrt((i+.5)/24.)
 if style==4:
  var theta=a+u*4.4
  var radius=.063*sin(PI*u)*(.58+.42*r)
  return Vector3(radius*cos(theta),1.63+.136*u+radius*.42*sin(theta),-.081-.068*u+radius*.89*sin(theta))
 var radius=r*(.013+.033*sin(PI*u))*(.48+.52*smoothstep(.115,.26,u))
 return Vector3(cos(a+u)*radius+.016*sin(u*6.),1.638+.064*sin(PI*minf(1.,u*2.7))-.438*u*u*(.88+.12*r),-.107-.116*sin(minf(1.,u*2.4)*1.57)+radius*sin(a+u)+.026*u*u)

func updo(style):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 24:
  for j in 33:
   var u=j/32.
   var c=center(style,i,u)
   var axis=(center(style,i,u+.001)-center(style,i,u-.001)).normalized()
   var side=axis.cross(Vector3.RIGHT if style==1 else Vector3.FORWARD).normalized()
   var cross=axis.cross(side)
   var width=(.017 if style==1 else .018)*(1.-.96*smoothstep(.70,1.,u))
   for k in 9:
    var angle=k*TAU/8.
    var n=cos(angle)*side+sin(angle)*cross
    st.set_normal(n)
    st.set_uv(Vector2(k/8.,u))
    st.set_uv2(Vector2(2.+i/24.,u))
    st.add_vertex(c+n*width)
    if k>0 and j>0:
     var id=(i*33+j)*9+k
     for index in [id-10,id-1,id,id-10,id,id-9]:st.add_index(index)
 st.generate_tangents()
 return st.commit()
