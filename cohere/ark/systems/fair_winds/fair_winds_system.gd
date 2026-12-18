class_name FairWindsSystem
extends RefCounted

## Phase 7 Fair Winds win-streak system (spec §6.5):
## Consecutive first-attempt wins: 3 -> 1 random booster, 5 -> 2, 7+ -> 3 (one of each).
## Losing or quitting a level resets streak to 0 and marks that level dirty so a
## retry win does not count as a first-attempt win. Pre-equipped boosters are free
## for that attempt only and never alter permanent inventory.

const BOOSTER_POOL := ["link", "lightbulb", "compass"]


static func get_streak(state: Dictionary) -> int:
	var fw: Variant = state.get("fair_winds", {})
	if fw is Dictionary:
		return maxi(int((fw as Dictionary).get("streak", 0)), 0)
	return 0


static func get_best_streak(state: Dictionary) -> int:
	var fw: Variant = state.get("fair_winds", {})
	if fw is Dictionary:
		return maxi(int((fw as Dictionary).get("best_streak", 0)), 0)
	return 0


static func get_pre_equip_count(streak: int) -> int:
	var cfg := EconomyService.get_config()
	var best_cnt := 0
	for k in cfg.fair_winds_thresholds.keys():
		var req := int(k)
		var amt := int(cfg.fair_winds_thresholds[k])
		if streak >= req and amt > best_cnt:
			best_cnt = amt
	return mini(best_cnt, BOOSTER_POOL.size())


static func select_pre_equipped_boosters(streak: int, seed_val: int = -1) -> Array[String]:
	var count := get_pre_equip_count(streak)
	var out: Array[String] = []
	if count <= 0:
		return out
	if count >= BOOSTER_POOL.size():
		for b in BOOSTER_POOL:
			out.append(b)
		return out

	var pool := BOOSTER_POOL.duplicate()
	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	while out.size() < count and not pool.is_empty():
		var idx := rng.randi_range(0, pool.size() - 1)
		out.append(str(pool[idx]))
		pool.remove_at(idx)
	return out


static func _ensure_fw_dict(state: Dictionary) -> Dictionary:
	var fw: Variant = state.get("fair_winds", {})
	if not (fw is Dictionary):
		fw = {"streak": 0, "best_streak": 0, "dirty_level": 0}
	var d := fw as Dictionary
	if not d.has("streak"):
		d["streak"] = 0
	if not d.has("best_streak"):
		d["best_streak"] = 0
	if not d.has("dirty_level"):
		d["dirty_level"] = 0
	state["fair_winds"] = d
	return d


static func record_win(state: Dictionary, level_num: int) -> int:
	var fw := _ensure_fw_dict(state)
	var dirty_lvl := int(fw.get("dirty_level", 0))
	if dirty_lvl == level_num and level_num > 0:
		fw["dirty_level"] = 0
		fw["streak"] = 0
		return 0

	fw["dirty_level"] = 0
	var next_streak := maxi(int(fw.get("streak", 0)), 0) + 1
	fw["streak"] = next_streak
	fw["best_streak"] = maxi(int(fw.get("best_streak", 0)), next_streak)

	var cs: Variant = state.get("combo_stats", {})
	if cs is Dictionary:
		(cs as Dictionary)["longest_win_streak"] = maxi(int((cs as Dictionary).get("longest_win_streak", 0)), next_streak)
	return next_streak


static func record_loss_or_quit(state: Dictionary, level_num: int) -> void:
	var fw := _ensure_fw_dict(state)
	fw["streak"] = 0
	if level_num > 0:
		fw["dirty_level"] = level_num


static func next_milestone_info(streak: int) -> Dictionary:
	var s := maxi(streak, 0)
	if s < 3:
		return {"next_target": 3, "remaining": 3 - s, "reward_count": 1}
	if s < 5:
		return {"next_target": 5, "remaining": 5 - s, "reward_count": 2}
	if s < 7:
		return {"next_target": 7, "remaining": 7 - s, "reward_count": 3}
	return {"next_target": 7, "remaining": 0, "reward_count": 3}
