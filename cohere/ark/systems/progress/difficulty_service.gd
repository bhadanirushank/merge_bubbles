class_name DifficultyService
extends RefCounted

## Phase 5 pure difficulty-tier stub over spec §6.6 formula and Fair Winds preview.
## Phase 8 builds full move rebalancing on top of this same tier contract.


static func get_tier(level_num: int) -> String:
	return EconomyService.difficulty_tier_for_level(maxi(level_num, 1))


static func get_tier_label(tier: String) -> String:
	match tier:
		"super_hard":
			return "Super Hard"
		"hard":
			return "Hard"
		"medium":
			return "Medium"
		_:
			return "Easy"


static func get_tier_marker(tier: String) -> String:
	match tier:
		"super_hard":
			return "💀"
		"hard":
			return "🔥"
		_:
			return ""


static func get_fair_winds_preview(state: Dictionary) -> Dictionary:
	var fw: Variant = state.get("fair_winds", {})
	var streak: int = 0
	if fw is Dictionary:
		streak = maxi(int((fw as Dictionary).get("streak", 0)), 0)
	var count := 0
	if streak >= 7:
		count = 3
	elif streak >= 5:
		count = 2
	elif streak >= 3:
		count = 1
	var names: Array[String] = []
	if count >= 1:
		names.append("Kin Thread")
	if count >= 2:
		names.append("Lantern")
	if count >= 3:
		names.append("Compass")
	return {
		"streak": streak,
		"booster_count": count,
		"booster_names": names,
	}
