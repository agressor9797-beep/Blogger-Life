extends SceneTree
func _initialize():
 for item in ["IvoryTop","IvoryShort"]:
  var m:Mesh=load("res://data/ivory96/"+item+".res")
  print("item ",item, "names ",m.get_blend_shape_count())
  for prop in m.get_property_list():
   if "surface" in prop.name or "blend" in prop.name:
    print("property ",prop.name," ",prop.type)
  var d=RenderingServer.mesh_get_surface(m.get_rid(),0)
  for k in d:print(k," type ",type_string(typeof(d[k]))," size ",d[k].size() if d[k] is Array or d[k] is PackedByteArray else d[k])
  var a=m.get("_surfaces")
  print("_surfaces type=",type_string(typeof(a)))
  if a is Array:
   for k in a[0]:print(k, " size ",a[0][k].size() if a[0][k] is Array or a[0][k] is PackedByteArray else type_string(typeof(a[0][k])))
 quit()
