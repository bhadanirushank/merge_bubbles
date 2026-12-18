class_name DailyRescueService
extends RefCounted

## Phase 10 Daily Rescue system (spec §5.7 & §6.9):
## - Unlocks after completing 5 campaign levels; costs 0 hearts.
## - Deterministic puzzle selection per YYYY-MM-DD from Medium-difficulty pool.
## - 7-day flame track with Streak Shields (max 2) guarding 1 missed day.
## - Clock-rollback manipulation guard (rejects dates < saved last_date).

const MAX_SHIELDS := 2

static var _medium_pool: Array[int] = []


static func _ensure_pool() -> void:
	if not _medium_pool.is_empty():
		return
	var total := LevelRepository.count()
	# Prefer Levels 10..600 Medium pool first for fast init & balanced variety
	var cap := mini(total, 600)
	for i in range(9, cap):
		if DifficultyService.get_tier(i + 1) == "medium":
			_medium_pool.append(i)
	if _medium_pool.is_empty():
		for i in range(9, total):
			_medium_pool.append(i)


static func local_date_str(date_override: String = "") -> String:
	if date_override != "":
		return normalize_date_str(date_override)
	return Time.get_date_string_from_system(false)


static func normalize_date_str(raw: String) -> String:
	var s := raw.strip_edges()
	if s.length() == 8 and s.is_valid_int():
		return "%s-%s-%s" % [s.substr(0, 4), s.substr(4, 2), s.substr(6, 2)]
	return s


static func _date_to_days(date_str: String) -> int:
	var norm := normalize_date_str(date_str)
	var parts := norm.split("-")
	if parts.size() != 3:
		return -1
	var y := int(parts[0])
	var m := int(parts[1])
	var d := int(parts[2])
	if y <= 0 or m < 1 or m > 12 or d < 1 or d > 31:
		return -1
	# Howard Hinnant civil-from-days integer conversion (proleptic Gregorian, timezone-free)
	var adj_y := y - (1 if m <= 2 else 0)
	var era := adj_y / 400
	var yoe := adj_y - era * 400
	var m_prime := m + (-3 if m > 2 else 9)
	var doy := (153 * m_prime + 2) / 5 + d - 1
	var doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe - 719468


static func is_unlocked(state: Dictionary) -> bool:
	var completed: Variant = state.get("completed_levels", {})
	return (completed is Dictionary) and (completed as Dictionary).size() >= 5


static func uses_hearts() -> bool:
	return false


static func get_daily_level_index(date_override: String = "") -> int:
	_ensure_pool()
	if _medium_pool.is_empty():
		return 0
	var d_str := local_date_str(date_override)
	var h := int(abs(d_str.hash()))
	return _medium_pool[h % _medium_pool.size()]


static func is_completed_today(state: Dictionary, date_override: String = "") -> bool:
	var today := local_date_str(date_override)
	var dy: Dictionary = state.get("daily", {}) if state.get("daily") is Dictionary else {}
	var last_d := normalize_date_str(str(dy.get("last_date", "")))
	return last_d != "" and last_d == today


static func is_clock_tampered(state: Dictionary, date_override: String = "") -> bool:
	var today := local_date_str(date_override)
	var dy: Dictionary = state.get("daily", {}) if state.get("daily") is Dictionary else {}
	var last_d := normalize_date_str(str(dy.get("last_date", "")))
	if last_d == "":
		return false
	var last_days := _date_to_days(last_d)
	var today_days := _date_to_days(today)
	if last_days < 0 or today_days < 0:
		return false
	return today_days < last_days


static func can_play(state: Dictionary, date_override: String = "") -> bool:
	if not is_unlocked(state):
		return false
	if is_clock_tampered(state, date_override):
		return false
	if is_completed_today(state, date_override):
		return false
	return true


static func get_status(state: Dictionary, date_override: String = "") -> Dictionary:
	var today := local_date_str(date_override)
	var dy: Dictionary = state.get("daily", {}) if state.get("daily") is Dictionary else {}
	var streak := maxi(int(dy.get("streak", 0)), 0)
	var shields := clampi(int(dy.get("shields", 0)), 0, MAX_SHIELDS)
	var last_d := normalize_date_str(str(dy.get("last_date", "")))
	var unlocked := is_unlocked(state)
	var completed_n := (state.get("completed_levels", {}) as Dictionary).size() if state.get("completed_levels") is Dictionary else 0
	var tampered := is_clock_tampered(state, today)
	var done_today := is_completed_today(state, today)
	var day_in_cycle := streak % 7
	if streak > 0 and day_in_cycle == 0 and done_today:
		day_in_cycle = 7
	return {
		"unlocked": unlocked,
		"remaining_to_unlock": maxi(5 - completed_n, 0),
		"date": today,
		"last_date": last_d,
		"completed_today": done_today,
		"clock_tampered": tampered,
		"can_play": can_play(state, today),
		"level_index": get_daily_level_index(today),
		"streak": streak,
		"shields": shields,
		"flame_day": day_in_cycle,
		"next_reward": EconomyService.daily_rescue_reward(streak),
	}


static func record_completion(state: Dictionary, date_override: String = "") -> Dictionary:
	var today := local_date_str(date_override)
	if not is_unlocked(state):
		return {"ok": false, "reason": "locked"}
	if is_clock_tampered(state, today):
		return {"ok": false, "reason": "clock_guard"}
	if is_completed_today(state, today):
		return {"ok": false, "reason": "already_completed"}

	if not (state.get("daily") is Dictionary):
		state["daily"] = {"last_date": "", "streak": 0, "shields": 0}
	var dy: Dictionary = state["daily"]
	var last_d := normalize_date_str(str(dy.get("last_date", "")))
	var streak := maxi(int(dy.get("streak", 0)), 0)
	var shields := clampi(int(dy.get("shields", 0)), 0, MAX_SHIELDS)
	var shield_used := false
	var shield_earned := false

	if last_d == "":
		streak = 1
	else:
		var gap := _date_to_days(today) - _date_to_days(last_d)
		if gap == 1:
			streak += 1
		elif gap == 2 and shields > 0:
			shields -= 1
			shield_used = true
			streak += 1
		else:
			streak = 1

	if streak > 0 and streak % 7 == 0 and shields < MAX_SHIELDS:
		shields += 1
		shield_earned = true

	var reward_coins := EconomyService.daily_rescue_reward(streak - 1)
	dy["last_date"] = today
	dy["streak"] = streak
	dy["shields"] = shields
	state["daily"] = dy

	return {
		"ok": true,
		"date": today,
		"streak": streak,
		"shields": shields,
		"shield_used": shield_used,
		"shield_earned": shield_earned,
		"reward_coins": reward_coins,
	}
