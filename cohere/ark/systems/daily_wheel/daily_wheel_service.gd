class_name DailyWheelService
extends RefCounted

## Phase 9 Daily Wheel (spec §6.8):
## 1 free weighted spin per local calendar day using DailySpinRules.default_table(),
## transparent odds table, and countdown until next local day.


static func local_date_str(today_override: String = "") -> String:
	if today_override != "":
		return today_override
	return Time.get_date_string_from_system(false)


static func is_available(state: Dictionary, today_override: String = "") -> bool:
	var today := local_date_str(today_override)
	var saved_date := str(state.get("last_daily_spin_date", ""))
	if saved_date != "":
		return saved_date != today
	var last_unix := int(state.get("last_daily_spin_unix", 0))
	if last_unix <= 0:
		return true
	var last_date := Time.get_date_string_from_unix_time(last_unix)
	return last_date != today


static func spin(state: Dictionary, today_override: String = "", now_unix_override: int = -1, seed_override: int = -1) -> Dictionary:
	if not is_available(state, today_override):
		return {"ok": false, "reason": "cooldown"}

	var today := local_date_str(today_override)
	var now_unix := now_unix_override if now_unix_override >= 0 else int(Time.get_unix_time_from_system())
	var table := DailySpinRules.default_table()
	var seed_val := seed_override if seed_override >= 0 else int(hash("%s:%d" % [today, now_unix]))
	var idx := DailySpinRules.select_weighted_index(table, seed_val)
	if idx < 0 or idx >= table.size():
		return {"ok": false, "reason": "invalid_table"}

	var reward: Dictionary = table[idx].duplicate(true)
	reward["index"] = idx
	state["last_daily_spin_unix"] = now_unix
	state["last_daily_spin_date"] = today

	var kind := str(reward.get("kind", ""))
	var amt := maxi(int(reward.get("amount", 0)), 0)
	if kind == "coins":
		EconomyService.grant(state, amt)
	elif kind == "booster":
		var bk := str(reward.get("booster", ""))
		if bk != "":
			if not (state.get("boosters") is Dictionary):
				state["boosters"] = {}
			var boosters: Dictionary = state["boosters"]
			boosters[bk] = maxi(int(boosters.get(bk, 0)), 0) + amt
			state["boosters"] = boosters

	return {
		"ok": true,
		"index": idx,
		"reward": reward,
		"date": today,
	}


static func display_label(entry: Dictionary) -> String:
	var kind := str(entry.get("kind", ""))
	var amt := int(entry.get("amount", 0))
	if kind == "coins":
		return "%d Coins" % amt
	var bk := str(entry.get("booster", ""))
	var bnames := {"link": "Kin Thread", "lightbulb": "Lantern", "compass": "Compass", "hammer": "Mallet"}
	if bnames.has(bk):
		return "%s ×%d" % [bnames[bk], amt]
	return str(entry.get("label", "Prize"))


static func get_odds_table() -> Array[Dictionary]:
	var table := DailySpinRules.default_table()
	var total_w := 0.0
	for entry in table:
		total_w += maxf(float(entry.get("weight", 0.0)), 0.0)
	var out: Array[Dictionary] = []
	for entry in table:
		var d := entry.duplicate(true)
		var w := maxf(float(entry.get("weight", 0.0)), 0.0)
		d["percent"] = (w / total_w * 100.0) if total_w > 0.0 else 0.0
		d["display_label"] = display_label(entry)
		out.append(d)
	return out


static func seconds_until_next_local_day(hour: int = -1, minute: int = -1, second: int = -1) -> int:
	var h := hour
	var m := minute
	var s := second
	if h < 0 or m < 0 or s < 0:
		var dt := Time.get_datetime_dict_from_system(false)
		h = int(dt.get("hour", 0))
		m = int(dt.get("minute", 0))
		s = int(dt.get("second", 0))
	var elapsed := h * 3600 + m * 60 + s
	return maxi(86400 - elapsed, 0)


static func format_countdown(seconds: int) -> String:
	var s := maxi(seconds, 0)
	var h := s / 3600
	var m := (s % 3600) / 60
	var rem := s % 60
	return "%02d:%02d:%02d" % [h, m, rem]
