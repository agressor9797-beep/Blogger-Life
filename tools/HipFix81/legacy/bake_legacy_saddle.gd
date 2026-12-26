extends SceneTree
# Offline-only #80 originals -> repaired resource copies. Only halfword joint IDs and weights change.
# Example: HIP_OUTPUT=/output/root godot --headless --path /exact/80/project -s /path/to/this.gd -- --legacy56
var failures:Array=[]
var report={}
var targets={}
func ck(b:bool,m):
 if not b:failures.append(m);printerr(m)
func _initialize():go.call_deferred()
func patched(src:ArrayMesh,node:MeshInstance3D,rig:Skeleton3D,id:String)->ArrayMesh:
 var ids:Array=[]
 for name:String in ["Hips","Thigh.L","Thigh.R"]:
  var index=-1
  for i in node.skin.get_bind_count():
   var n=node.skin.get_bind_name(i)
   if n==&"":n=rig.get_bone_name(node.skin.get_bind_bone(i))
   if n==StringName(name):index=i;break
  ids.append(index)
 ck(ids.all(func(v):return v>=0),"Missing pelvis joints: "+id);if not failures.is_empty():return null
 var dst:=ArrayMesh.new();dst.blend_shape_mode=src.blend_shape_mode;dst.resource_name=src.resource_name
 for i in src.get_blend_shape_count():dst.add_blend_shape(src.get_blend_shape_name(i))
 var sets:Array=src._get_surfaces().duplicate();var touched:=0;var untouched:=0;var other_max:=0.;var palette=[]
 var width:float=float(OS.get_environment("HIP_WIDTH")) if OS.has_environment("HIP_WIDTH") else .115
 var center:float=float(OS.get_environment("HIP_CENTER")) if OS.has_environment("HIP_CENTER") else .30
 for s in sets.size():
  var data:Dictionary=sets[s].duplicate(false);var surf:=src.surface_get_arrays(s);var vertices:PackedVector3Array=surf[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=surf[Mesh.ARRAY_BONES];var w:PackedFloat32Array=surf[Mesh.ARRAY_WEIGHTS]
  var old:PackedByteArray=data["skin_data"];var buf:=old.duplicate()
  ck(old.size()==vertices.size()*16,"unsupported skin format");
  if not failures.is_empty():return null
  for i in vertices.size():
   var p=vertices[i];var ax:float=absf(p.x)
   var yr=p.y # y-up bind coordinates. Common field from the independently corrected body.
   var gate:float=smoothstep(.670,.835,yr)*(1.-smoothstep(.925,1.005,yr))*(1.-smoothstep(.82*width,width,ax))
   if gate<=.00001:untouched+=1;continue
   var h:float=0;var l:float=0;var r:float=0;var influences:Dictionary={}
   for k in 4:
    var off=i*4+k;var bi=j[off];var wi=w[off]
    ck(buf.decode_u16(i*16+k*2)==bi and absf(buf.decode_u16(i*16+8+k*2)/65535.-wi)<.00003,"unexpected joint packing "+id)
    if wi<=0:continue
    if bi==ids[0]:h+=wi
    elif bi==ids[1]:l+=wi
    elif bi==ids[2]:r+=wi
    else:influences[bi]=int(buf.decode_u16(i*16+8+k*2))
   var subtotal=h+l+r
   if subtotal<=.00002:untouched+=1;continue
   var share:float=smoothstep(-width,width,p.x)
   var support:float=(1.-smoothstep(0.,width,ax))*center
   var h1:float=h+gate*maxf(0.,subtotal*support-h)
   var l1:float=l+gate*((subtotal-maxf(h,subtotal*support))*share-l)
   var r1:float=maxf(0.,subtotal-h1-l1)
   if maxf(absf(l1-l),maxf(absf(r1-r),absf(h1-h)))<.000025:untouched+=1;continue
   var controlled:Array=[h1,l1,r1];var free:int=65535
   for v in influences.values():free-=v
   for k in 3:
    influences[ids[k]]=maxi(0,roundi(free*controlled[k]/subtotal))
   var keys:Array=influences.keys();keys.sort_custom(func(a,b):return influences[a]>influences[b])
   keys=keys.filter(func(a):return influences[a]>0)
   if keys.size()>4:
    ck(false,"more than 4 active influences in "+id);return null
   var sm:int=0;for k in keys:sm+=influences[k]
   var lead=ids[0] if h1>=l1 and h1>=r1 else (ids[1] if l1>=r1 else ids[2]);influences[lead]+=65535-sm
   for k in 4:
    var bid=keys[k] if k<keys.size() else 0;var val=influences[bid] if k<keys.size() else 0
    buf.encode_u16(i*16+k*2,bid);buf.encode_u16(i*16+8+k*2,val)
   touched+=1
  if buf!=old:
   var scratch=OS.get_environment("HIP_OUTPUT").path_join("raw")
   DirAccess.make_dir_recursive_absolute(scratch)
   for suffix in ["old","new"]:
    var fp=FileAccess.open(scratch.path_join("%s-%02d.%s"%[id,s,suffix]),FileAccess.WRITE)
    fp.store_buffer(old if suffix=="old" else buf)
  data["skin_data"]=buf;sets[s]=data
 dst.set("_surfaces",sets)
 for i in src.get_surface_count():
  if not src.surface_get_name(i).is_empty():dst.surface_set_name(i,src.surface_get_name(i))
 ck(dst.get_surface_count()==src.get_surface_count(),"surface count")
 ck(dst.get_blend_shape_count()==src.get_blend_shape_count(),"morph count")
 for i in sets.size():
  var a=src._get_surfaces()[i];var b=dst._get_surfaces()[i]
  for k in a:
   if k!="skin_data" and k!="material":ck(a[k]==b.get(k),"non-skin changed "+id+" "+str(i)+" "+str(k))
 report[id]={"changed":touched,"unchanged":untouched,"shape_count":dst.get_blend_shape_count(),"surfaces":dst.get_surface_count(),"bind_ids":ids,"width":width,"center":center};return dst
func go():
 var out=OS.get_environment("HIP_OUTPUT")
 if out.is_empty():printerr("Specify HIP_OUTPUT");quit(2);return
 var w=load("res://studio.tscn").instantiate();root.add_child(w)
 w.state.rehearsal62=true;w.apply()
 for id in ["RehearsalLeggings","Riviera"]:
  var rel="data/rehearsal62/fitted.res" if id=="RehearsalLeggings" else "data/fitted63/Riviera.res"
  var input:Resource=ResourceLoader.load("res://"+rel,"",ResourceLoader.CACHE_MODE_IGNORE)
  var mesh:ArrayMesh
  if input is MeshLibrary:
   mesh=input.get_item_mesh(input.find_item_by_name(id))
  else:mesh=input
  if not mesh:ck(false,"missing "+id);break
  var dst=patched(mesh,w.parts[id],w.rig,id)
  if dst==null or not failures.is_empty():break
  var output:Resource=dst
  if input is MeshLibrary:
   input.set_item_mesh(input.find_item_by_name(id),dst);output=input
  var op=out.path_join(rel);DirAccess.make_dir_recursive_absolute(op.get_base_dir())
  # Never reserialize a MeshLibrary outside its native path. Godot can turn
  # its built-in subresources into self-references; repack_legacy.py instead
  # replaces unique, same-length joint buffers in the actual original RSCC.
  # In particular the other outfit pieces and all materials remain *identical*.
  ck(report[id].changed>0,"empty edit "+id)
  print("HIP_FIXED ",id," ",report[id])
 var fp=FileAccess.open(out.path_join("legacy-weights.json"),FileAccess.WRITE);fp.store_string(JSON.stringify(report,"  "))
 w.queue_free();await process_frame
 quit(0 if failures.is_empty() else 1)
