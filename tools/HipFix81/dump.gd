extends SceneTree
# QA readback of *actual baked* morph buffers (Godot 4.5.1 normalized, non-quantized floats)
# Godot dummy renderer's legacy surface_get_blend_shape_arrays() drops them; not reconstructing from author fields.
var w;var r
var directory: String
var objects={}
var meta={"frames":[],"soles":[]}
func _initialize():run.call_deferred()
func save_bytes(file:String,bytes:PackedByteArray):
 var fp=FileAccess.open(directory.path_join(file),FileAccess.WRITE);fp.store_buffer(bytes)
func trans(t:Transform3D)->Array:return [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z,0.,0.,0.,1.]
func write_meta():
 var out=FileAccess.open(directory.path_join("scene.json"),FileAccess.WRITE);out.store_string(JSON.stringify(meta))
func emit_resource(obj:MeshInstance3D,kind:String)->bool:
 var m=obj.mesh;var skin=obj.skin
 var info={"bind":[],"bone_ids":[],"surfaces":[]}
 for i in skin.get_bind_count():
  info.bind.append(trans(skin.get_bind_pose(i)))
  var key=skin.get_bind_name(i)
  info.bone_ids.append(w.rig.find_bone(key) if key!=&"" else skin.get_bind_bone(i))
 for s in m.get_surface_count():
  var a=m.surface_get_arrays(s);var I:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  var V:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var J=a[Mesh.ARRAY_BONES];var W=a[Mesh.ARRAY_WEIGHTS];var UV=a[Mesh.ARRAY_TEX_UV]
  var name_="%s-%02d"%[kind,s]
  if I.is_empty():
   for i in V.size():I.append(i)
  save_bytes(name_+".i32",I.to_byte_array());save_bytes(name_+".v3",V.to_byte_array());save_bytes(name_+".uv",UV.to_byte_array());save_bytes(name_+".weights",W.to_byte_array());save_bytes(name_+".bones",J.to_byte_array())
  var shape_names=[];var num=m.get_blend_shape_count();var n=m.surface_get_array_len(s)
  if num:
   var packed:PackedByteArray=m._get_surfaces()[s].get("blend_shapes",PackedByteArray())
   if m.surface_get_format(s)&Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES or packed.size()%(num*n)!=0:
    printerr("Unsupported compressed shape stream ",kind," ",packed.size());return false
   var stride=packed.size()/num
   if stride<n*12:printerr("Missing shape positions");return false
   for k in num:
    var shape=str(m.get_blend_shape_name(k));shape_names.append(shape)
    save_bytes(name_+"_"+shape+".v3",packed.slice(stride*k,stride*k+n*12))
  var mat=obj.get_active_material(s);var entry={"name":name_,"shapes":shape_names,"relative":m.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE,"material_name":mat.resource_name if mat else "","vertex_count":n,"triangle_count":I.size()/3}
  info.surfaces.append(entry)
 meta[kind]=info;return true
func record_pose(tick:int,full:bool):
 var bones=[]
 for i in w.rig.get_bone_count():bones.append(trans(w.rig.get_bone_global_pose(i)))
 var xf=trans(w.parts.body.global_transform)
 var ground_contacts=[];var planted=[]
 if r.walk.data_pose:
  ground_contacts=[r.walk.contacts[0],r.walk.contacts[1]]
  for p in w.mocap.planted_point:planted.append([p.x,p.y,p.z])
 var frame={"tick":tick,"state":r.walk.state_key,"bones":bones,"world":xf,"contacts":ground_contacts,"planted":planted,"weights":{}}
 for item in objects:
  var p=objects[item];var ww=[]
  for k in p.get_blend_shape_count():ww.append(p.get_blend_shape_value(k))
  frame.weights[item]=ww
 meta.soles.append({"tick":tick,"bones":bones,"world":xf,"contacts":ground_contacts,"state":r.walk.state_key,"weights":{"shoes":frame.weights.get("shoes",[])}})
 if full:meta.frames.append(frame)
func run():
 directory=OS.get_environment("KITTY_QA_DUMP");if directory.is_empty():quit(2);return
 DirAccess.make_dir_recursive_absolute(directory)
 w=load("res://studio.tscn").instantiate();root.add_child(w)
 var g=w.career_game
 if not g.is_created():g.confirm_creation();g._select_start_mode("sandbox");g._finish_creation()
 if not is_instance_valid(w.roam):g.open_world()
 await physics_frame
 r=w.roam;r.set_physics_process(false)
 var sku=OS.get_environment("HIP_SKU")
 var names={"kittydreams":"KittyPants","rehearsal62":"RehearsalLeggings","Contour":"Contour","Jeans":"Jeans","shorts":"shorts"}
 if not names.has(sku) or not g.items.has(sku):printerr("Missing store SKU ",sku);quit(2);return
 if sku not in g.life.s.wardrobe.get("owned",[]):
  var bought=g.buy_clothes(sku)
  if not bought.ok:printerr("Purchase failed ",bought);quit(2);return
 if not w.panel.lookbook.apply_item(w.state,g.items[sku]):printerr("Wear failed");quit(2);return
 var lookup={"body":"body","pants":names[sku]}
 var profile=OS.get_environment("KITTY_QA_PROFILE");meta["profile"]=profile
 if profile=="min" or profile=="max":
  for k in w.morphs.body_keys:
   if k!="chestCompact":w.state[k]=0 if profile=="min" else 100
 w.apply()
 meta["shoe_kind"]=w.visible_footwear();meta["toe_mesh_visible"]=w.morphs.feet.bare.visible;meta["covered_feet_visible"]=w.morphs.feet.covered.visible
 meta["engine"]=Engine.get_version_info().string
 for key in lookup:
  var p=w.parts.get(lookup[key])
  if not is_instance_valid(p) or not p.visible:printerr("Missing active piece ",key);quit(2);return
  objects[key]=p
 if w.morphs.feet.bare.visible:objects["feet"]=w.morphs.feet.bare
 elif w.morphs.feet.covered.visible:objects["feet"]=w.morphs.feet.covered
 for key in objects:
  if not emit_resource(objects[key],key):quit(3);return
 r.body.position=Vector3(-.72,0,2.22)
 for tick in 176:
  await physics_frame
  var direction:=Vector3.ZERO
  if tick>=20 and tick<84:direction=Vector3.RIGHT
  if tick>=84 and tick<138:direction=Vector3.FORWARD
  var command:Vector3=direction.rotated(Vector3.UP,-r.movement_yaw())*.8
  r.hud.stick=Vector2(command.x,command.z);r._physics_process(1./60.)
  record_pose(tick,tick in [17,35,47,63,79,91,107,131,145,174])
 write_meta();print("KITTY_QA_EXPORT ",profile," frames ",meta.frames.size()," ankle frames ",meta.soles.size())
 w.queue_free()
 for i in 12:await process_frame
 quit()
