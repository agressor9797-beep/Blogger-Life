extends SceneTree
# Standard wardrobe state and normal studio paths. No private preview switch.
const IDS=["KittySweatshirt","KittyPants","KittySlippers"]
var checks:=0
var failures:Array=[]
func check(v:bool,msg:String):
 checks+=1
 if not v:failures.append(msg);push_warning(msg)
func _initialize():go.call_deferred()
func go():
 var st=load("res://studio.tscn").instantiate();root.add_child(st)
 var base_mesh=st.parts.body.mesh;var head=st.morphs.head.mesh;var hair=st.parts.hair.mesh;var rig=st.rig
 var soles=st.SOLE_GEOMETRY
 check(not st.state.kittydreams and not st.kittydreams.installed,"legacy/fresh saves must not load Kitty")
 check(soles.flat_points.size()==4 and soles.support_cells.size()==3072,"old shoe cache unchanged before first preview")
 st.state.foot=4;st.state.hosiery=2;st.state.watch=true;st.state.chain=true;st.apply()
 var kept=st.state.duplicate(true);var prior_binds=st.morphs.bindings.size()
 st.kittydreams.prefetch();st.kittydreams.prefetch()
 check(IDS.all(func(id):return not st.parts.has(id)),"prefetch must not attach garment to inactive stages")
 st.state.kittydreams=true;st.apply()
 for id in IDS:
  if not st.parts.has(id):check(false,"missing "+id);finish(st);return
  var part:MeshInstance3D=st.parts[id]
  check(part.visible and part.skin==st.parts.body.skin and part.get_node(part.skeleton)==rig,"real visible #79 skinned garment "+id)
 check(st.visible_footwear()==5 and soles.kind(5)==4 and soles.support_cells.size()==3840,"dedicated slippers: calibrated hulls + all foot-IK cells")
 check(st.morphs.feet.bare.visible and not st.morphs.feet.covered.visible and not st.parts.Stride.visible,"open heel uses true visible heel, prior shoes hidden")
 check(not st.necklace.visible and not st.bracelet.visible and st.mats.body[0].get_shader_parameter("hosiery_mode")==0,"incompatible layers don't leak")
 var count=st.morphs.bindings.size()
 check(count-prior_binds==26,"exactly two sets of 13 extra active morph bindings")
 for fx in [0,50,100]:
  for key in st.morphs.body_keys:st.state[key]=fx
  st.apply()
  for id in [IDS[0],IDS[1]]:
   var m:MeshInstance3D=st.parts[id]
   check(m.get_blend_shape_count()==13,id+" has 13 source slots")
   for k in st.morphs.body_keys.size():
    var b=st.parts.body.find_blend_shape_by_name(st.morphs.body_keys[k])
    check(b>=0 and is_equal_approx(m.get_blend_shape_value(k),st.parts.body.get_blend_shape_value(b)),"%s %s at %s"%[id,st.morphs.body_keys[k],fx])
  check(st.morphs.bindings.size()==count,"no duplicate active bindings")
 check(rig==st.rig and base_mesh==st.parts.body.mesh and head==st.morphs.head.mesh and hair==st.parts.hair.mesh,"original One, face, hair and skeleton retained")
 st.set_towel_mode(true)
 check(st.visible_footwear()==0 and IDS.all(func(id):return not st.parts[id].visible) and st.morphs.bindings.all(func(z):return str(z[0].name) not in IDS),"towel hides complete Kitty and releases morph updates")
 st.set_towel_mode(false)
 check(st.visible_footwear()==5 and IDS.all(func(id):return st.parts[id].visible),"restore from towel")
 st.state.pinkcozy=true;st.state.rehearsal62=true;st.apply()
 check(st.parts.KittySweatshirt.visible and not (st.parts.has("PinkCozyHoodie") and st.parts.PinkCozyHoodie.visible) and not (st.parts.has("RehearsalTop") and st.parts.RehearsalTop.visible),"Kitty is sole visible overlay even when a previous set is retained")
 st.state.kittydreams=false;st.apply()
 check(st.parts.PinkCozyHoodie.visible and not st.parts.KittySweatshirt.visible and st.visible_footwear()==0 and st.mats.body[0].get_shader_parameter("hosiery_mode")==3,"prior PinkCozy plus nylon restored")
 st.state.pinkcozy=false;st.apply()
 check(st.parts.RehearsalTop.visible and not st.parts.PinkCozyHoodie.visible and st.visible_footwear()==2,"prior Rehearsal foot calibration restored")
 st.state=kept;st.apply()
 check(st.parts.Stride.visible and not st.morphs.feet.bare.visible and st.necklace.visible and st.bracelet.visible and st.visible_footwear()==4,"previous ordinary clothes/jewelry/shoes restored")
 check(st.morphs.bindings.all(func(z):return str(z[0].name) not in IDS) and IDS.all(func(id):return not st.parts[id].visible),"inactive Kitty costs zero visible draws and no morph writes")
 finish(st)
func finish(st):
 print("KITTY_RUNTIME: ",checks-failures.size(),"/",checks," failures=",failures)
 st.free();quit(0 if failures.is_empty() else 1)
