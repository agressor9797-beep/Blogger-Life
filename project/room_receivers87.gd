extends RefCounted
## Refine Compatibility's omni-AABB broad phase without changing a single
## sample's nonzero illumination. The shaders' attenuation is exactly zero for
## distances >= omni_range. Only stationary room-owned meshes are partitioned.
## Body, moving wardrobe/skeleton, mirror camera layer 20, materials, positions,
## collision, shadow casters and geometry are never modified by this filter.
const TAG:=1<<10
const BANK:=TAG|(1<<11)|(1<<12)|(1<<13)|(1<<14)
const PAD:=0.035
var lamps:Array=[]
var original_lamp_masks:Array[int]=[]
var nodes:Array[MeshInstance3D]=[]
var masks:Array[int]=[]
var rejected_pairs:=0
var original_pairs:=0
var is_active:=false

func _inside(box:AABB, lamp:OmniLight3D)->bool:
	var p:=lamp.position
	var nearest:=p.clamp(box.position,box.end)
	return nearest.distance_squared_to(p)<=pow(lamp.omni_range+PAD,2.0)

func _admit(box:AABB)->int:
	var out:=TAG
	for j in lamps.size():
		if _inside(box,lamps[j]):out|=1<<(11+j)
	return out

func configure(room:Node3D, allowed:Array)->void:
	select(false)
	nodes.clear();masks.clear();lamps.clear();original_lamp_masks.clear()
	rejected_pairs=0;original_pairs=0
	lamps=room._practicals.duplicate()
	lamps.append(room._light)
	if lamps.size()!=4:return
	for cand in lamps:
		var l:=cand as OmniLight3D
		# Only known unscaled points, in this room's coordinates. Reject unknown
		# masks; don't usurp an independently customized lighting setup.
		if not l or l.get_parent()!=room or l.shadow_enabled or not l.scale.is_equal_approx(Vector3.ONE) or (l.light_cull_mask&1)==0:
			lamps.clear();original_lamp_masks.clear();return
		original_lamp_masks.append(l.light_cull_mask)
	var recipe_masks:Dictionary={}
	# Generated architecture batches contain many non-neighboring disjoint
	# solids. Their exact original box union is tighter than the batch AABB.
	# The mild inflation exceeds imported position quantization and rounding.
	if room._fast51:
		for recipe in room._boxes51:
			var center:Vector3=recipe[1];var size:Vector3=recipe[2]
			var key:String=room._batch_key51(recipe[0],center,recipe[4])
			recipe_masks[key]=int(recipe_masks.get(key,TAG))|_admit(AABB(center-size*.5,size))
	var from_world:=room.global_transform.affine_inverse()
	for raw in room.find_children("*","MeshInstance3D",true,false):
		var mi:=raw as MeshInstance3D
		if not mi or not mi.mesh or mi.layers!=1 or mi.material_override not in allowed:continue
		var local_bounds:AABB=(from_world*mi.global_transform)*mi.get_aabb()
		# Kitchen and rug have alternative #55 meshes. They remain on their
		# original layer through swaps and need no changes at transitions.
		if mi==room._rug_instance55 or mi==room._kitchen_instance55:continue
		var candidate:=int(recipe_masks.get(str(mi.name).trim_prefix("Built_"),_admit(local_bounds))) if str(mi.name).begins_with("Built_") else _admit(local_bounds)
		var removed:=0
		for i in lamps.size():
			var p:Vector3=lamps[i].position
			var radius:float=lamps[i].omni_range
			# Count only potential broad-phase pairs; the system may already
			# skip others when hidden/camera-culled. Not a physical FPS metric.
			if local_bounds.intersects(AABB(p-Vector3.ONE*radius,Vector3.ONE*2.*radius)):
				original_pairs+=1
				if (candidate&(1<<(11+i)))==0:removed+=1
		if removed>0:
			nodes.append(mi);masks.append(candidate);rejected_pairs+=removed

func select(enabled:bool)->void:
	is_active=enabled and lamps.size()==4 and original_lamp_masks.size()==4 and not nodes.is_empty()
	for i in original_lamp_masks.size():
		if is_instance_valid(lamps[i]):
			lamps[i].light_cull_mask=((original_lamp_masks[i]&~BANK)|(1<<(11+i))) if is_active else original_lamp_masks[i]
	for i in nodes.size():
		if is_instance_valid(nodes[i]):nodes[i].layers=masks[i] if is_active else 1
