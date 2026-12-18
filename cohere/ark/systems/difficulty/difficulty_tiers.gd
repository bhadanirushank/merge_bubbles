class_name DifficultyTiers
extends RefCounted

## Authoritative spec §6.6 difficulty tier helpers for Phase 8.
## Levels 1-5: Easy. Levels 6-15: Medium except Level 12 = Hard.
## Levels >= 16: 10-level cycle p = ((level-1) mod 10) + 1:
## 1-3 Easy, 4-6 Medium, 7 Hard, 8 Easy, 9 Medium, 10 Super Hard.


static func get_tier(level_num: int) -> String:
	return EconomyService.difficulty_tier_for_level(maxi(level_num, 1))


static func get_label(tier: String) -> String:
	match tier:
		"super_hard":
			return "Super Hard"
		"hard":
			return "Hard"
		"medium":
			return "Medium"
		_:
			return "Easy"


static func get_marker(tier: String) -> String:
	match tier:
		"super_hard":
			return "💀"
		"hard":
			return "🔥"
		_:
			return ""


static func get_reward_multiplier(tier: String) -> float:
	var cfg := EconomyService.get_config()
	return float(cfg.tier_multipliers.get(tier, 1.0))


static func get_buffer(tier: String) -> int:
	var cfg := EconomyService.get_config()
	return int(cfg.difficulty_buffers.get(tier, 8))
