extends Node3D
var props=Node3D.new()
func prepare(night):
 decorate(int(night))
 var result=ArrayMesh.new()
 for lit in [true,false]:
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for part in props.get_children():
   var mat=part.material_override
   if (mat.shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL)!=lit:continue
   var arrays=part.mesh.surface_get_arrays(0)
   var positions=arrays[Mesh.ARRAY_VERTEX]
   var normals=arrays[Mesh.ARRAY_NORMAL]
   var indices=arrays[Mesh.ARRAY_INDEX]
   for i in indices:
    st.set_color(mat.albedo_color)
    st.set_normal((part.basis*normals[i]).normalized())
    st.add_vertex(part.transform*positions[i])
  var material=StandardMaterial3D.new()
  material.vertex_color_use_as_albedo=true
  material.vertex_color_is_srgb=true
  if not lit:material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  st.set_material(material)
  st.index()
  st.commit(result)
 props.free()
 var rendered=MeshInstance3D.new()
 rendered.mesh=result
 rendered.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(rendered)

func mesh(geometry,pos,col,shining=false):
 var item=MeshInstance3D.new()
 item.mesh=geometry
 item.position=pos
 var material=StandardMaterial3D.new()
 material.albedo_color=Color(col)
 material.roughness=.74
 if shining:material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 item.material_override=material
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 props.add_child(item)
 return item
func wire(a,b,r,color,light=false):
 var geo=CylinderMesh.new()
 geo.radial_segments=12
 geo.top_radius=r
 geo.bottom_radius=r
 geo.height=a.distance_to(b)
 var item=mesh(geo,(a+b)*.5,color,light)
 item.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return item
func slab(pos,size,col,light=false):
 var g=BoxMesh.new()
 g.size=size
 return mesh(g,pos,col,light)
func dot3(pos,r,col,light=false):
 var g=SphereMesh.new()
 g.radius=r
 g.height=r*2
 g.radial_segments=14
 g.rings=8
 return mesh(g,pos,col,light)
func loop3(pos,r,thick,col,light=false):
 var g=TorusMesh.new()
 g.inner_radius=r-thick
 g.outer_radius=r+thick
 g.rings=56
 g.ring_segments=12
 var node=mesh(g,pos,col,light)
 node.rotation.x=PI*.5
 return node
func lights_wire(a,b,n,drop,night):
 var last=a
 for i in range(1,n+1):
  var w=float(i)/n
  var p=a.lerp(b,w)-Vector3.UP*(drop*4*w*(1.-w))
  wire(last,p,.0037,"5d3d37")
  if i%2==1:
   wire(p,p-Vector3.UP*.021,.006,"45302a")
   var bulb=p-Vector3.UP*.032
   dot3(bulb,.015,"fff6b8" if night else "fce3a8",true)
  last=p
func decorate(mode):
 var bright=mode==1
 # A string of bulbs above the window, with a second dip over the postcards
 lights_wire(Vector3(-2.87,2.52,-2.00),Vector3(-.84,2.42,-1.975),22,.345,bright)
 lights_wire(Vector3(-.84,2.42,-1.975),Vector3(.51,2.20,-2.045),14,.254,bright)
 # A small tabletop ring lamp with phone and clamp
 var x=.213
 var z=-1.988
 var foot=Vector3(x,.777,z)
 wire(foot,foot+Vector3.UP*.015,.081,"2b2630")
 wire(foot,foot+Vector3.UP*.428,.010,"242535")
 wire(foot+Vector3.UP*.136,foot+Vector3.UP*.18,.014,"534751")
 var center=foot+Vector3.UP*.44
 loop3(center,.187,.0165,"252332")
 loop3(center+Vector3.BACK*.007,.187,.0125,"ffeed4" if bright else "e5dfce",bright)
 slab(center+Vector3.BACK*.021,Vector3(.086,.163,.019),"17182b")
 slab(center+Vector3.BACK*.032,Vector3(.076,.144,.006),"405668")
 slab(center+Vector3(.021,.055,.036),Vector3(.025,.027,.005),"191c21")
 dot3(center+Vector3(.021,.055,.038),.008,"6a8785")
 slab(center+Vector3(0,-.031,.02),Vector3(.103,.014,.026),"181722")
 # USB microphone 
 var p=Vector3(-.678,.771,-1.576)
 wire(p,p+Vector3.UP*.012,.065,"252631")
 wire(p,p+Vector3.UP*.14,.009,"363643")
 for s in [-1,1]:
  wire(p+Vector3.UP*.095,p+Vector3(.049*s,.117,0),.005,"31323d")
  wire(p+Vector3(.049*s,.117,0),p+Vector3(.049*s,.153,0),.005,"31323d")
  wire(p+Vector3(.049*s,.153,0),p+Vector3(.034*s,.153,0),.009,"514550")
 wire(p+Vector3.UP*.125,p+Vector3.UP*.21,.034,"252534")
 dot3(p+Vector3.UP*.211,.034,"44485b")
 for i in 6:wire(p+Vector3.UP*(.191+.006*i),p+Vector3.UP*(.193+.006*i),.034,"777382")
 dot3(p+Vector3(0,.162,.033),.0045,"62fdd7",true)
 # Small graphic prints 
 for i in 5:
  var card=Vector3(-.516+i*.151,1.664-.205*(i%2),-2.107)
  var sky=["6b969f","c87364","9c9b95","837a9a","d6a168"][i]
  var mid=["4b7882","9c554d","778077","585573","b27652"][i]
  var tree=["234c56","663b41","3e5048","38314a","6e4639"][i]
  slab(card,Vector3(.134,.14,.001),sky)
  dot3(card+Vector3(-.02+.025*(i%3),.028,.002),.020,"fee7bc").scale.z=.08
  var peak=slab(card+Vector3(.006,-.013,.003),Vector3(.083,.068,.001),mid)
  peak.rotation.z=.51+.124*i
  for k in 6:
   var height=.024+.024*(1.+cos(2.4*k+i))*.5
   slab(card+Vector3((k-2.5)*.0215,height*.5-.07,.006),Vector3(.022,height,.001),tree)
