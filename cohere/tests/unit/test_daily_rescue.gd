extends RefCounted

const DailyScript := preload("res://ark/systems/daily/daily_rescue_service.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# 1. Deterministic Medium-tier selection per calendar date
	var lvl_a := DailyScript.get_daily_level_index("2026-12-18")
	var lvl_a2 := DailyScript.get_daily_level_index("2026-12-18")
	var lvl_b := DailyScript.get_daily_level_index("2026-12-19")
	if lvl_a == lvl_a2 and lvl_a >= 0 and lvl_a < LevelRepository.count() and lvl_a != lvl_b:
		p += 1
	else:
		f += 1
		errs.append("Daily level selection must be deterministic per date (%d vs %d)" % [lvl_a, lvl_b])

	var tier := DifficultyService.get_tier(lvl_a + 1)
	if tier == "medium":
		p += 1
	else:
		f += 1
		errs.append("Daily Rescue pool level %d should be medium tier, got %s" % [lvl_a + 1, tier])

	# 2. Locked below 5 completed levels; does not consume hearts
	var st_locked := SaveService.default_data(1700000000)
	if not DailyScript.is_unlocked(st_locked) and not DailyScript.uses_hearts():
		p += 1
	else:
		f += 1
		errs.append("Daily Rescue must unlock after L5 and use 0 hearts")

	# 3. Completing Daily Rescue advances streak and blocks same-day replay
	var st := SaveService.default_data(1700000000)
	for i in range(1, 6):
		st["completed_levels"][str(i)] = true
	var r1: Dictionary = DailyScript.record_completion(st, "2026-12-10")
	var r1_dup: Dictionary = DailyScript.record_completion(st, "2026-12-10")
	if bool(r1.get("ok", false)) and int(st["daily"]["streak"]) == 1 and int(r1.get("reward_coins", 0)) >= EconomyService.daily_rescue_reward(0) and not bool(r1_dup.get("ok", false)):
		p += 1
	else:
		f += 1
		errs.append("Daily Rescue must award once per date and block replay, got %s / %s" % [str(r1), str(r1_dup)])

	# 4. 7-day consecutive run earns a Streak Shield (up to 2)
	for day_i in range(11, 17):
		DailyScript.record_completion(st, "2026-12-%02d" % day_i)
	if int(st["daily"]["streak"]) == 7 and int(st["daily"]["shields"]) >= 1:
		p += 1
	else:
		f += 1
		errs.append("7-day Daily Rescue streak should award a Streak Shield, got %s" % str(st["daily"]))

	# 5. Missing 1 day uses a Streak Shield and preserves streak
	var shields_before := int(st["daily"]["shields"])
	var r_gap: Dictionary = DailyScript.record_completion(st, "2026-12-18")
	if bool(r_gap.get("ok", false)) and bool(r_gap.get("shield_used", false)) and int(st["daily"]["streak"]) == 8 and int(st["daily"]["shields"]) == shields_before - 1:
		p += 1
	else:
		f += 1
		errs.append("Skipped day with shield should consume 1 shield and preserve streak, got %s / %s" % [str(r_gap), str(st["daily"])])

	# 6. Skipping a day with 0 shields resets streak cleanly to 1
	st["daily"]["shields"] = 0
	var r_miss: Dictionary = DailyScript.record_completion(st, "2026-12-20")
	if bool(r_miss.get("ok", false)) and int(st["daily"]["streak"]) == 1:
		p += 1
	else:
		f += 1
		errs.append("Skipped day with 0 shields must reset streak to 1, got %s" % str(st["daily"]))

	# 7. Clock rollback / backdate manipulation guard
	st["daily"]["last_date"] = "2026-12-25"
	var can_backdated := DailyScript.can_play(st, "2026-12-18")
	var r_back: Dictionary = DailyScript.record_completion(st, "2026-12-18")
	if not can_backdated and not bool(r_back.get("ok", false)) and str(r_back.get("reason", "")) == "clock_guard":
		p += 1
	else:
		f += 1
		errs.append("Backdated clock check must block reward farming")

	return {"passed": p, "failed": f, "errors": errs}
