extends SceneTree
func _initialize():
 for i in ["res://AsterTop.res","res://data/ivory96/IvoryTop.res"]:
  var m=load(i);print(i," keys ",m.get_blend_shape_count()," s ",m.get_surface_count()," renderer ",RenderingServer.mesh_get_blend_shape_count(m.get_rid()))
  for p in m.get_property_list():
   if str(p.name).contains("surface"):
    var v=m.get(p.name);print("PROP ",p.name," type ",type_string(typeof(v)))
    if v is Array and v.size()>0 and v[0] is Dictionary:v=v[0]
    if v is Dictionary:
     for k in v:
      print(k," ", type_string(typeof(v[k])), " size ",v[k].size() if typeof(v[k])>=TYPE_ARRAY else "-")

 quit()
