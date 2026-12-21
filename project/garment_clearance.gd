extends RefCounted
# Filter the existing pose only when a lowered hand would pass inside the dress.
# All distances below are metres in hips' bind space. No gravity/feet corrections,
# no animation clocks or per-frame integration; consequently works at any FPS.
var groups=[]
var hips=-1
var rest_hip=Transform3D.IDENTITY
func install(r):
 hips=r.find_bone("Hips");rest_hip=r.get_bone_global_rest(hips)
 for side in [".L",".R"]:
  var bones=[]
  # Sample the palm and fingers separately: a point on the wrist alone missed
  # the index and thumb during weight transfer on the original stitched hem.
  for pair in [["Hand",.030],["Thumb2",.018],["Index2",.019],["Middle2",.017],["Ring2",.016],["Little2",.017],["Middle3",.015],["Index3",.015]]:
   bones.append([r.find_bone(pair[0]+side),pair[1]])
  groups.append([r.find_bone("UpperArm"+side),bones])
func apply(app):
 # Street Signal already has authored clearance. Hidden old wardrobe slots
 # must not steer the arms once the integrated look is being worn.
 if app.street_signal_is_worn():return
 var dress=app.state.get("batch_top","")=="tennisdress"
 var lower=int(app.state.denims)
 # These four authored silhouettes individually intersected the hands. Keep
 # leggings, hosiery, underwear and bare poses exactly as they were.
 if not dress and (lower<1 or lower>4):return
 var narrow=not dress and lower!=4
 var r=app.rig
 if hips<0:install(r)
 var to_hip=rest_hip*r.get_bone_global_pose(hips).affine_inverse()
 var spin_axis=(to_hip.basis.inverse()*Vector3.BACK).normalized()
 var shape=1.+.105*app.parts.body.get_blend_shape_value(0)+.082*app.parts.body.get_blend_shape_value(3)
 for i in 2:
  var side=1. if i==0 else -1.
  var upper=groups[i][0];var U=r.get_bone_global_pose(upper)
  var upper_y=(to_hip*U.origin).y
  var rot=0.
  for pair in groups[i][1]:
   var at=r.get_bone_global_pose(pair[0]).origin
   var p=to_hip*at
   # Raised hands / a hand operating the phone are never steered sideways.
   if p.y>1.12 or p.y<.62:continue
   var rib=1.-smoothstep(1.005,1.12,p.y)
   var rx=lerpf(.177,.256,1.-smoothstep(.81,1.035,p.y))*shape
   var rz=.207*shape
   if narrow:
    # Straight denim/shorts vs. A-line flare; prevent a needless outward
    # offset on narrow pieces, and only steer while alongside the garment.
    rx=lerpf(.152,.216,1.-smoothstep(.868,1.057,p.y))*shape
    rz=.175*shape
   elif not dress:
    rx+=.010*shape;rz+=.006*shape
   var z=absf(p.z+.004)
   if z>=rz+.017:continue
   var x=rx*pow(maxf(0.,1.-(z/rz)**3.),1./3.)
   var missing=(x+float(pair[1])+.025-p.x*side)*rib
   var lever=maxf(.19,upper_y-p.y)
   rot=maxf(rot,clampf(missing/lever,0.,.27))
  if rot>.00001:
   # The sampled clip remains authoritative; apply only a bounded local-space
   # additive to the released upper arm. The fingers, shoulder swing, hips, legs
   # and hand holding/raising the phone retain their original animation.
   var parent=r.get_bone_global_pose(r.get_bone_parent(upper)).basis.orthonormalized()
   r.set_bone_pose_rotation(upper,(parent.inverse()*Basis(spin_axis,side*rot)*U.basis.orthonormalized()).get_rotation_quaternion().normalized())
