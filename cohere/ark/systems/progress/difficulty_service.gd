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
	var streak: int = FairWindsSystem.get_streak(state)
	var count := FairWindsSystem.get_pre_equip_count(streak)
	var names: Array[String] = []
	if count >= 3:
		names = ["Kin Thread", "Lantern", "Compass"]
	elif count > 0:
		names = ["%d random helper%s" % [count, "" if count == 1 else "s"]]
	return {
		"streak": streak,
		"booster_count": count,
		"booster_names": names,
	}
