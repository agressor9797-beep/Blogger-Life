extends RefCounted
## Only save-format compatibility. No obsolete items are registered or instantiated.
## The old outfit was an overlay: its underlying slots, colours and accessories
## belong to the player. Keep them; fill uncovered slots only for an active overlay.
const REMOVED_ID := "ash_v2"

static func valid_legacy_flag(wear: Dictionary) -> bool:
	return not wear.has(REMOVED_ID) or wear[REMOVED_ID] is bool

static func clean_wear(wear: Variant) -> bool:
	if not wear is Dictionary or not wear.has(REMOVED_ID):return false
	var active: bool = wear[REMOVED_ID] is bool and wear[REMOVED_ID]
	wear.erase(REMOVED_ID)
	if active:
		var dress: bool = wear.get("batch_top", "") == "tennisdress"
		var top: bool = dress or wear.get("batch_top", "") == "sportbra" or int(wear.get("vest", 0)) in [1,2,3,4]
		var bottom: bool = dress or int(wear.get("denims", 0)) in [1,2,3,4,5]
		if not top:wear["vest"] = 2  # Starter tee, not a new purchase.
		if not bottom:wear["denims"] = 2  # Starter shorts.
		if int(wear.get("foot", 0)) not in [1,2,3,4]:wear["foot"] = 2
	return true

static func clean_state(state: Dictionary) -> bool:
	var changed := false
	var profile: Variant = state.get("profile")
	if profile is Dictionary:changed = clean_wear(profile.get("appearance"))
	var wardrobe: Variant = state.get("wardrobe")
	if wardrobe is Dictionary:
		if clean_wear(wardrobe.get("wear")):changed = true
		var owned: Variant = wardrobe.get("owned")
		if owned is Array:
			for i in range(owned.size()-1,-1,-1):
				if owned[i] == REMOVED_ID:
					owned.remove_at(i)
					changed = true
	return changed
