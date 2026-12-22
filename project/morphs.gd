extends RefCounted

# The order also defines the slider groups in the editor.
const GROUPS={
 "Контур":{"face":"Ширина лица","jaw":"Форма челюсти","cheekHeight":"Высота скул","cheeks":"Выраженность скул","chin":"Длина подбородка","chinWidth":"Ширина подбородка"},
 "Глаза":{"eyeSize":"Размер глаз","eyeTilt":"Наклон глаз","spacing":"Расстояние между глазами","browHeight":"Высота бровей","arch":"Изгиб бровей"},
 "Нос и губы":{"nose":"Выступ носа","noseLength":"Длина носа","noseWidth":"Ширина носа","lips":"Объём губ","mouth":"Ширина губ"},
 "Фигура":{"height":"Рост","weight":"Телосложение","muscle":"Мускулатура","waist":"Талия"},
 "Пропорции":{"shoulder":"Ширина плеч","arms":"Объём рук","legs":"Объём ног","legLength":"Длина ног","torso":"Длина туловища"},
 "Формы":{"chest":"Объём груди","chestLift":"Высота груди","chestSpacing":"Расстояние между грудями","hip":"Ширина бёдер","seatCurve":"Объём ягодиц","seatLift":"Высота ягодиц"}}
const PRESETS={
 "Мягкий":{"face":64,"jaw":60,"chin":32,"cheeks":67,"eyeSize":65,"eyeTilt":37,"browHeight":59,"mouth":57,"height":39,"weight":57,"hip":61,"shoulder":34,"waist":46,"chest":65,"seatCurve":69,"chestSpacing":54},
 "Спортивный":{"face":47,"jaw":71,"chinWidth":69,"eyeSize":34,"eyeTilt":63,"arch":33,"nose":56,"mouth":64,"height":58,"muscle":82,"shoulder":69,"arms":62,"legs":65,"waist":41,"torso":61,"seatLift":69,"seatCurve":60,"chestLift":64},
 "Утончённый":{"face":24,"jaw":26,"chin":63,"cheekHeight":69,"cheeks":71,"eyeTilt":74,"browHeight":63,"arch":73,"noseWidth":30,"lips":60,"height":63,"weight":25,"waist":23,"legLength":73,"shoulder":39,"seatCurve":36,"chest":39,"chestSpacing":44}}
# Only these measurements change when choosing a physique. Face, height,
# leg length, colours and the active outfit are deliberately untouched.
const PHYSIQUES={
 "Стройная":[23,24,35,27,37,35,43,32,41],
 "Атлетичная":[47,86,71,36,49,49,58,68,66],
 "Пышная":[77,32,47,63,76,78,79,61,73],
 "Груша":[48,35,31,34,88,41,73,46,74]}
const MEASUREMENTS=["weight","muscle","shoulder","waist","hip","chest","seatCurve","arms","legs"]
var defaults={}
var bindings=[]
var face_keys=[]
# Stable mesh order is independent of the order of tabs and sliders.
const body_keys=["weight","muscle","waist","hip","shoulder","chest","arms","legs","chestCompact","chestLift","chestSpacing","seatCurve","seatLift"]
const SCULPT=["chest","chestCompact","chestLift","chestSpacing","seatCurve","seatLift"]
var head:MeshInstance3D
var feet=preload("res://feet.gd").new()
var leg_scale=1.
var rise=0.

func setup(state):
 for group in GROUPS:
  for key in GROUPS[group]:
   if not state.has(key):state[key]=50
   defaults[key]=state[key]
   if GROUPS.keys().find(group)<3:face_keys.append(key)

static func bell(v):
 return exp(-v*v)

# Local millimetres. Keep the eye UV reference and the expression targets
# in the original coordinates, including when several shapes are combined.
func face_offsets(p):
 var x=abs(p.x)
 var s=sign(p.x)
 var y=p.y
 var front=smoothstep(30.,83.,p.z)
 var jaw=bell((y-1482.)/34.)
 var cheek=bell((x-68.)/29.)*bell((y-1515.)/20.)*front
 var chin=bell(x/36.)*bell((y-1441.)/20.)*front
 var eye=bell((x-49.)/36.)*bell((y-1544.)/21.)*front
 var brow=bell((x-50.)/40.)*bell((y-1580.)/10.)*front
 var nose=bell(x/16.)*bell((y-1507.)/18.)*front
 var lip=bell(x/23.)*bell((y-1477.)/11.)*front
 return [
  Vector3(p.x*.095*smoothstep(1435.,1510.,y),0,0),
  Vector3(p.x*.124*jaw,0,0),Vector3(0,7*cheek,0),Vector3(s*5*cheek,0,6*cheek),
  Vector3(0,-9*chin,2*chin),Vector3(p.x*.26*chin,0,0),
  Vector3(s*(x-49.)*.24*eye,(y-1544.)*.31*eye,0),
  Vector3(0,(x-49.)*.22*eye,0),Vector3(s*7*eye,0,0),
  Vector3(0,7*brow,0),Vector3(0,(10*bell((x-58.)/18.)-4)*brow,0),
  Vector3(0,0,7*nose),Vector3(0,-7*nose,0),Vector3(.48*p.x*nose,0,0),
  Vector3(0,(y-1477.)*.52*lip,5*lip),Vector3(p.x*.36*lip,0,0)]

# Two artist-authored Blender endpoints share the anterior torso cage with the
# garments. Positive weights avoid extrapolating upper-pole normals at minimum.
# Rest/detail: tools/sculpt_thorax40.py; identical field: thorax_field40.py.
func chest_delta(p:Vector3,compact:bool=false)->Vector3:
 var x=absf(p.x)
 var y=p.y
 if y<=1.11 or y>=1.362 or x>=.172 or p.z<=.005:return Vector3.ZERO
 var w=smoothstep(.005,.09,p.z)*(1.-smoothstep(.114,.172,x))*smoothstep(1.11,1.162,y)*(1.-smoothstep(1.308,1.362,y))
 var lower=bell((x-.061)/.063)*bell((y-1.194)/.057)
 var upper=bell((x-.056)/.069)*bell((y-1.241)/.055)
 var outer=bell((x-.092)/.043)*bell((y-1.215)/.060)
 var mid=bell(x/.031)*bell((y-1.222)/.072)
 if compact:
  return w*Vector3((-.0029*lower-.0011*outer)*tanh(p.x/.033),.0042*lower+.0009*outer,-.0160*lower-.0056*upper-.0007*outer+.0014*mid)
 return w*Vector3((.0048*lower+.0016*outer)*tanh(p.x/.033),-.0062*lower-.0012*outer,.0160*lower+.0099*upper+.0037*outer-.0036*mid)

# Smooth bind-space fields shared by skin, lining and outer clothes (metres).
# The centre and armholes stay pinned as the paired lobes move.
func sculpt(p:Vector3,key:String)->Vector3:
 if key=="chest" or key=="chestCompact":
  return chest_delta(p,key=="chestCompact")*1.23
 var x:=absf(p.x)
 var y:=p.y
 if key=="chestLift" or key=="chestSpacing":
  if y<=1.09 or y>=1.36 or p.z<=.007 or x>=.17:return Vector3.ZERO
  var w:=smoothstep(.007,.082,p.z)*(1.-smoothstep(.108,.17,x))
  w*=smoothstep(1.09,1.18,y)*(1.-smoothstep(1.245,1.36,y))
  if key=="chestLift":return Vector3.UP*.021*w
  return Vector3.RIGHT*.012*tanh(p.x/.042)*w
 if y<=.64 or y>=1.066 or p.z>=-.009 or x>=.222:return Vector3.ZERO
 var w:=smoothstep(.009,.098,-p.z)*(1.-smoothstep(.15,.222,x))
 w*=smoothstep(.64,.77,y)*(1.-smoothstep(.963,1.066,y))
 var lobe:float=bell((x-.076)/.103)*bell((y-.837)/.118)
 if key=="seatLift":
  # Shift the apex up/down, with opposite depth changes above and below.
  return Vector3(0,.018,-.009*tanh((y-.837)/.069))*w*lobe
 return Vector3(.008*tanh(p.x/.085),.004,-.039)*w*lobe

func body_offsets(p,loose_sleeve=false):
 var x=abs(p.x)
 var y=p.y
 var s=sign(p.x)
 var radial=Vector3(p.x,0,p.z)
 var arm=smoothstep(.15,.23,x)*smoothstep(1.16,1.26,y)
 var trunk=(1.-arm)*(1.-smoothstep(1.33,1.44,y))
 var upper=bell((y-1.30)/.094)
 var bicep=bell((x-.29)/.088)
 var limb=Vector3(0,y-1.328,p.z+.061)*arm*(1.-smoothstep(.48,.58,x))
 if loose_sleeve:limb*=.58
 # Keep the complete ankle seam outside the leg morph falloff.
 var thigh=Vector3(p.x-s*.092,0,p.z)*smoothstep(.012,.065,x)*smoothstep(.135,.30,y)*(1.-smoothstep(.79,.94,y))
 return [
  radial*.086*trunk*smoothstep(.46,.81,y)+limb*.09+thigh*.07,
  limb*.19*bicep+thigh*(.11*bell((y-.67)/.13)+.10*bell((y-.34)/.09))+radial*.036*upper*trunk,
  radial*.102*bell((y-1.075)/.093),
  Vector3(p.x*.102,0,p.z*.026)*bell((y-.899)/.117),
  Vector3(s*.020*upper*smoothstep(.05,.18,x)*(1.-smoothstep(.20,.36,x)),0,0),
  sculpt(p,"chest"),limb*.18,thigh*.16,sculpt(p,"chestCompact"),
  sculpt(p,"chestLift"),sculpt(p,"chestSpacing"),sculpt(p,"seatCurve"),sculpt(p,"seatLift")]

func add_targets(mesh,arrays,keys,face_part,expression=null,add_reference=false,loose_sleeve=false):
 var points=arrays[Mesh.ARRAY_VERTEX]
 var targets:Array[Array]=[]
 var vertices=[]
 var indices=[]
 for key in keys:
  indices.append(indices.size() if face_part else body_keys.find(key))
  vertices.append(points.duplicate())
 var reference=PackedVector2Array()
 for i in points.size():
  var p=points[i]
  var offsets
  if face_part:
   p*=1000.
   reference.append(Vector2(p.x,p.y-1500.))
   var opening=arrays[Mesh.ARRAY_TEX_UV2][i].x*10.
   offsets=expression.offsets(p,opening,not add_reference)
   offsets.append_array(face_offsets(p))
  else:
   offsets=body_offsets(p,loose_sleeve)
  for j in keys.size():
   vertices[j][i]+=offsets[indices[j]]*(.001 if face_part else 1.)
 if add_reference:arrays[Mesh.ARRAY_TEX_UV2]=reference
 for j in vertices.size():
  var values=vertices[j]
  var target=[]
  target.resize(Mesh.ARRAY_MAX)
  target[Mesh.ARRAY_VERTEX]=values
  target[Mesh.ARRAY_NORMAL]=arrays[Mesh.ARRAY_NORMAL]
  target[Mesh.ARRAY_TANGENT]=arrays[Mesh.ARRAY_TANGENT]
  if keys[j] in SCULPT:
   # The shape key carries the changed normals/tangents as well as positions.
   # Transform the existing artist's tangent frame; do not smooth across UV seams.
   var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL].duplicate()
   var tangent:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT].duplicate()
   for i in points.size():
    var p:Vector3=points[i]
    var off:Vector3=values[i]-p
    if off.length_squared()<1e-12:continue
    const EPS=.00018
    var jac=Basis(Vector3.RIGHT+(sculpt(p+Vector3.RIGHT*EPS,keys[j])-off)/EPS,
      Vector3.UP+(sculpt(p+Vector3.UP*EPS,keys[j])-off)/EPS,
      Vector3.BACK+(sculpt(p+Vector3.BACK*EPS,keys[j])-off)/EPS)
    normals[i]=(jac.inverse().transposed()*normals[i]).normalized()
    if tangent.size()>=4*i+4:
     var t:Vector3=jac*Vector3(tangent[4*i],tangent[4*i+1],tangent[4*i+2])
     t=(t-normals[i]*t.dot(normals[i])).normalized()
     tangent[4*i]=t.x;tangent[4*i+1]=t.y;tangent[4*i+2]=t.z
   target[Mesh.ARRAY_NORMAL]=normals
   target[Mesh.ARRAY_TANGENT]=tangent
  targets.append(target)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,targets)

func install(parts,mats,expression):
 # Separate the existing two surfaces to keep facial animation off the torso.
 var body=parts.body
 mats.body[0].set_shader_parameter("skin_visibility",preload("res://data/studio/body_visibility.png"))
 mats.body[1].set_shader_parameter("skin_visibility",preload("res://data/studio/face_visibility.png"))
 head=MeshInstance3D.new()
 head.name="Portrait"
 body.get_parent().add_child(head)
 head.transform=body.transform
 head.skin=body.skin
 head.skeleton=body.skeleton
 head.extra_cull_margin=.5
 var original=body.mesh
 var arrays=original.surface_get_arrays(1)
 expression.mesh_node=head
 expression.material=mats.body[1]
 expression.material.set_shader_parameter("portrait",true)
 expression.material.set_shader_parameter("eye_uv",expression.make_lookup(arrays[0],arrays[Mesh.ARRAY_TEX_UV],arrays[Mesh.ARRAY_INDEX]))
 # Baked from the exact imported vertex order. Neutral skin/face UVs, topology,
 # expressions, weights and all existing shape names/indices remain unchanged.
 # Each target now transports the authored normal + tangent along its UV patch.
 var portrait:ArrayMesh=load("res://data/studio/face63_body.res")
 head.mesh=portrait
 head.set_surface_override_material(0,mats.body[1])
 var mouth=parts.mouth
 var anatomy=mouth.mesh
 var fitted:ArrayMesh=load("res://data/studio/face63_mouth.res")
 mouth.mesh=fitted
 for surface in anatomy.get_surface_count():
  mouth.set_surface_override_material(surface,anatomy.surface_get_material(surface))
 expression.mouth=mouth
 for node in [head,mouth]:
  for key in face_keys:bindings.append([node,node.find_blend_shape_by_name(key),key])
  for key in ["lips_min63","nose_min63"]:bindings.append([node,node.find_blend_shape_by_name(key),key])
 for part in ["body","shirt","shorts","hair"]:
  var node=parts[part]
  var surface=node.mesh.surface_get_arrays(0)
  if part=="body":feet.install(node,surface,mats.body[0])
  if part=="hair":
   # Studio meshes follow animated head space in the hair shader.
   node.skin=null
   node.set_surface_override_material(0,mats.hair[0])
  else:build(node,surface,body_keys,mats[part][0])

func build(node,arrays,keys,mat):
 var coords=PackedVector2Array()
 for p in arrays[Mesh.ARRAY_VERTEX]:coords.append(Vector2(abs(p.x),p.y))
 if node.name=="body":
  # Keep the front/back mask in bind space through skeletal animation.
  var depth=PackedColorArray()
  for p in arrays[Mesh.ARRAY_VERTEX]:depth.append(Color(p.z+.5,0,0))
  arrays[Mesh.ARRAY_COLOR]=depth
 arrays[Mesh.ARRAY_TEX_UV2]=coords
 var mesh=ArrayMesh.new()
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 for key in keys:mesh.add_blend_shape(key)
 add_targets(mesh,arrays,keys,false)
 node.mesh=mesh
 node.set_surface_override_material(0,mat)
 for i in keys.size():
  if defaults.has(keys[i]) or keys[i]=="chestCompact":bindings.append([node,i,keys[i]])

func apply(state,rig):
 # Each normalized slider value is computed once even though as many
 # as seventeen meshes may bind it. Compare in the engine's exact real_t
 # representation before queuing a renderer blend-shape update.
 lift_bindings.clear()
 var weights={}
 var engine_float=PackedFloat32Array([0.])
 for binding in bindings:
  var key=binding[2]
  if not weights.has(key):
   var source_key="chest" if key=="chestCompact" else key
   if key=="lips_min63":source_key="lips"
   elif key=="nose_min63":source_key="nose"
   var delta=state[source_key]-defaults[source_key]
   var span=100.-defaults[source_key] if delta>0 else float(defaults[source_key])
   var value=clampf(delta/span,-1.,1.)
   # Same endpoints, same mathematical drive, then one engine float conversion.
   if key=="chest" or key=="chestCompact":
    value=maxf(0.,-value if key=="chestCompact" else value)
    value*=smoothstep(0.,.10,value)
   elif key=="seatCurve":
    # Neutral projection (~18 mm) stays consistent across wardrobe changes.
    value=.47+.53*value
   elif value<-.9:value=-.9+(value+.9)*.8
   # Negative end shapes avoid extrapolating a *positive* local tangent frame.
   # Keep the existing −.98 slider endpoint, and the neutral artist geometry.
   if key=="lips_min63" or key=="nose_min63":value=maxf(0.,-value)
   elif key=="lips" or key=="nose":value=maxf(0.,value)
   engine_float[0]=value
   weights[key]=engine_float[0]
  if key=="chestLift" or key=="seatLift":
   var axis=0 if key=="chestLift" else 1
   neutral_lift[axis]=weights[key]
   lift_bindings.append([binding[0],binding[1],axis])
  var value:float=weights[key]
  if binding[0].get_blend_shape_value(binding[1])!=value:
   binding[0].set_blend_shape_value(binding[1],value)
 leg_scale=1.+(state.legLength-50)*.00135
 var torso_delta=(state.torso-50)*.00072
 rise=(leg_scale-1.)*.82+torso_delta
 for side in [".L",".R"]:
  rig.set_bone_pose_scale(rig.find_bone("Thigh"+side),Vector3.ONE*leg_scale)
  rig.set_bone_pose_scale(rig.find_bone("Foot"+side),Vector3.ONE/leg_scale)
 for key in ["Spine","Chest"]:
  var id=rig.find_bone(key)
  rig.set_bone_pose_position(id,rig.get_bone_rest(id).origin+Vector3.UP*torso_delta*.5)

# Two damped modes driven by the animated hip velocity, in metres and seconds.
# Reuse the two lift channels on visible meshes; no extra morph buffers on mobile.
var last_height:=0.
var last_speed:=0.
var displacement:=Vector2.ZERO
var velocity:=Vector2.ZERO
var lift_bindings=[]
var neutral_lift:=Vector2.ZERO
var moving:=false

func step_inertia(dt:float,height:float,walk:float):
 if dt<=0.:return
 if not moving:
  if walk<=0.:return
  last_height=height
  moving=true
 var speed:=clampf((height-last_height)/dt,-.65,.65)
 last_height=height
 velocity-=Vector2(.23,.18)*(speed-last_speed)*walk
 last_speed=speed
 var steps:=maxi(1,ceili(dt*120.))
 var h:=dt/steps
 for i in steps:
  velocity-=(Vector2(784.,1024.)*displacement+Vector2(32.,40.)*velocity)*h
  displacement=(displacement+velocity*h).clamp(Vector2(-.0035,-.0026),Vector2(.0035,.0026))
 if walk<=0. and displacement.length_squared()<1.e-10 and velocity.length_squared()<1.e-7:
  moving=false
  displacement=Vector2.ZERO
  velocity=Vector2.ZERO
  last_speed=0.
 var lift:=(neutral_lift+displacement/Vector2(.021,.018)).clamp(Vector2(-.98,-.98),Vector2.ONE)
 for item in lift_bindings:
  if item[0].visible:
   item[0].set_blend_shape_value(item[1],lift[item[2]])
