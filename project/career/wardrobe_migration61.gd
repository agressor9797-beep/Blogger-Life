extends RefCounted
const RETIRED=["ash_v2","kittydreams","pinkcozy","rehearsal62","vest","denims","foot","rider","belt","chain","watch","hosiery","hosiery_color","satin_top","satin_bottom","linen","color","trouser","trainer","leather","strap","top","bottom","shoe","glasses","band"]

static func valid_legacy_flag(wear:Dictionary)->bool:
 return not wear.has("ash_v2") or wear.ash_v2 is bool

static func shade(wear:Dictionary)->int:
 var n=wear.get("aster_color",0)
 return clampi(int(n),0,3) if typeof(n) in [TYPE_INT,TYPE_FLOAT] else 0

static func clean_wear(appearance:Variant)->bool:
 if not appearance is Dictionary:return false
 var before=appearance.duplicate()
 for key in appearance.keys():
  if key in RETIRED or str(key).begins_with("batch_"):appearance.erase(key)
 appearance.aster_color=shade(appearance)
 return before!=appearance

static func clean_state(state:Dictionary)->bool:
 var profile=state.get("profile")
 if not profile is Dictionary or not profile.get("created",false):return false
 var appearance=profile.get("appearance",{})
 var changed=clean_wear(appearance)
 var wardrobe=state.get("wardrobe",{})
 var wear=wardrobe.get("wear",{})
 var source=wear if wear is Dictionary and wear.has("aster_color") else appearance
 var current={"owned":["aster"],"wear":{"aster_color":shade(source)}}
 state.wardrobe=current
 return changed or current!=wardrobe
