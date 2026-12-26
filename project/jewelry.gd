extends Node3D
# Sweep a round wire along each strand, sharing one surface per finish.
func wire(path,radius,tint):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var side=Vector3.BACK
 for i in path.size():
  var tangent=(path[min(i+1,path.size()-1)]-path[max(0,i-1)]).normalized()
  if abs(tangent.dot(side))>.997:side=Vector3.UP
  side=side.slide(tangent).normalized()
  var cross=tangent.cross(side)
  for j in 8:
   var n=side*cos(j*PI/4)+cross*sin(j*PI/4)
   st.set_normal(n)
   st.add_vertex(path[i]+radius*n)
   if i>0:
    var a=i*8+j
    var b=i*8+(j+1)%8
    for v in [a-8,b-8,a,a,b-8,b]:st.add_index(v)
 var m=MeshInstance3D.new()
 m.mesh=st.commit()
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tint)
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 # A visibility-independent satin edge rather than a subpixel emissive wire.
 var dark:bool=mat.albedo_color.get_luminance()<.08
 mat.metallic=.18 if dark else .64
 mat.roughness=.64 if dark else .43
 mat.metallic_specular=.28
 m.material_override=mat
 add_child(m)
func mount(rig,key):
 var anchor=BoneAttachment3D.new()
 rig.add_child(anchor)
 anchor.bone_name=key
 anchor.add_child(self)
 transform=rig.get_bone_global_rest(rig.find_bone(key)).affine_inverse()
func chain(rig):
 mount(rig,"Chest")
 for i in 2:
  var path=[]
  for j in range(-32,33):
   var u=abs(j/32.)
   var h=lerp(1.256+i*.049,1.357,pow(u,1.22))
   var depth=lerp(.174-i*.034,.04,pow(u,1.9))
   path.append(Vector3(j*.002,h,depth))
  wire(path,.0017,"d2b292")
 wire([Vector3(0,1.256,.174),Vector3(0,1.213,.194)],.0033,"e9caac")
 wire([Vector3(-.013,1.237,.183),Vector3(.013,1.237,.183)],.003,"edd4b3")
func cuff(rig):
 mount(rig,"Hand.R")
 var wrist=rig.get_bone_global_rest(rig.find_bone("Hand.R")).origin
 var dir=Vector3.LEFT
 var a=dir.cross(Vector3.UP).normalized()
 var b=dir.cross(a)
 for i in 4:
  var path=[]
  for j in 33:
   path.append(wrist-dir*(.014+i*.007)+.036*a*cos(j*PI/16)+.033*b*sin(j*PI/16))
  wire(path,.004,"b99778" if i==2 else "211b26")
