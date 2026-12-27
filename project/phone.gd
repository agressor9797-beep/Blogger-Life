extends Node3D
# Rounded aluminium frame, glass and camera rings in metres.
func plate(w,h,r,depth,center,color,metal=0.,lit=false):
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rim=[]
 for corner in 4:
  var mid=Vector3(1 if corner in [0,3] else -1,1 if corner<2 else -1,0)
  mid*=Vector3(w*.5-r,h*.5-r,0)
  for step in 6:
   var a=(corner+step/5.)*PI*.5
   rim.append(mid+Vector3(cos(a),sin(a),0)*r)
 var z=Vector3.BACK*depth*.5
 for i in rim.size():
  var a=rim[i-1]
  var b=rim[i]
  for signum in [-1,1]:
   mesh.set_normal(Vector3.BACK*signum)
   for p in [Vector3.ZERO,a,b]:mesh.add_vertex(p+signum*z)
  mesh.set_normal((b-a).cross(z).normalized())
  for p in [a-z,b-z,b+z,b+z,a+z,a-z]:mesh.add_vertex(p)
 var node=MeshInstance3D.new()
 node.mesh=mesh.commit()
 var mat=StandardMaterial3D.new()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.albedo_color=Color(color)
 mat.roughness=.28
 mat.metallic=metal
 if lit:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 node.material_override=mat
 add_child(node)
 node.position=center

func _ready():
 plate(.074,.151,.011,.008,Vector3.ZERO,"937591",.65)
 plate(.072,.149,.010,.001,Vector3(0,0,.004),"64445e",.25)
 plate(.070,.147,.009,.001,Vector3(0,0,-.004),"161327")
 plate(.066,.141,.008,.0004,Vector3(0,0,-.0047),"343454",0.,true)
 for i in 3:
  plate(.055,.018,.004,.0002,Vector3(0,.04-.025*i,-.005),"87668d",0.,true)
  plate(.033,.002,.001,.0002,Vector3(-.005,.04-.025*i,-.0052),"ffebdd",0.,true)
 for y in [.058,.038]:
  plate(.018,.018,.009,.003,Vector3(.021,y,.006),"c299ae",.7)
  plate(.015,.015,.0075,.001,Vector3(.021,y,.008),"131425",.4)
 visible=false

func follow(rig,amount):
 visible=amount>.001
 if not visible:return
 var id=rig.find_bone("Hand.R")
 var hand=rig.get_bone_global_pose(id)
 var axes=hand.basis*rig.get_bone_global_rest(id).basis.inverse()
 transform=Transform3D(Basis(-axes.z,-axes.x,axes.y),hand.origin+axes*Vector3(-.099,-.023,0))
 scale=Vector3.ONE*maxf(.001,smoothstep(0.,.32,amount))
