extends RefCounted

const WHEEL_SCRIPT_PATH := "res://ark/systems/daily_wheel/daily_wheel_service.gd"


func run_suite(_tree: SceneTree) -> Dictionary:
	if not ResourceLoader.exists(WHEEL_SCRIPT_PATH):
		return {"passed": 0, "failed": 1, "errors": ["Missing %s" % WHEEL_SCRIPT_PATH]}
	var WheelScript := load(WHEEL_SCRIPT_PATH) as GDScript
	if WheelScript == null:
		return {"passed": 0, "failed": 1, "errors": ["Failed to load %s" % WHEEL_SCRIPT_PATH]}

	var p := 0
	var f := 0
	var errs: Array[String] = []

	var st := SaveService.default_data(1700000000)
	st["coins"] = 100

	if bool(WheelScript.call("is_available", st, "2026-12-18")):
		p += 1
	else:
		f += 1
		errs.append("Fresh player should have Daily Wheel available")

	var spin1: Dictionary = WheelScript.call("spin", st, "2026-12-18", 1766050000, 11)
	if bool(spin1.get("ok", false)) and str(st.get("last_daily_spin_date", "")) == "2026-12-18":
		p += 1
	else:
		f += 1
		errs.append("Daily Wheel spin should succeed and record today date, got %s" % str(spin1))

	# Verify reward actually landed in state
	var reward: Dictionary = spin1.get("reward", {})
	var landed := false
	if str(reward.get("kind", "")) == "coins":
		landed = int(st["coins"]) == 100 + int(reward.get("amount", 0))
	elif str(reward.get("kind", "")) == "booster":
		var bk := str(reward.get("booster", ""))
		landed = int((st["boosters"] as Dictionary).get(bk, 0)) >= int(reward.get("amount", 0))
	if landed:
		p += 1
	else:
		f += 1
		errs.append("Daily Wheel reward %s did not apply to state" % str(reward))

	# Second spin same local day must be blocked without changing balances
	var coins_snap := int(st["coins"])
	var spin_dup: Dictionary = WheelScript.call("spin", st, "2026-12-18", 1766050120, 12)
	if not bool(WheelScript.call("is_available", st, "2026-12-18")) and not bool(spin_dup.get("ok", false)) and int(st["coins"]) == coins_snap:
		p += 1
	else:
		f += 1
		errs.append("Second Daily Wheel spin on same local day must be blocked")

	# Remaining time calculation until local midnight
	var rem_secs := int(WheelScript.call("seconds_until_next_local_day", 23, 58, 30))
	var fmt := str(WheelScript.call("format_countdown", rem_secs))
	if rem_secs == 90 and fmt == "00:01:30":
		p += 1
	else:
		f += 1
		errs.append("Expected 90s -> 00:01:30 countdown, got %ds -> %s" % [rem_secs, fmt])

	# Next local day resets availability
	if bool(WheelScript.call("is_available", st, "2026-12-19")):
		var spin2: Dictionary = WheelScript.call("spin", st, "2026-12-19", 1766105000, 15)
		if bool(spin2.get("ok", false)):
			p += 1
		else:
			f += 1
			errs.append("Daily Wheel should allow spin on next local day")
	else:
		f += 1
		errs.append("Daily Wheel should be available on 2026-12-19")

	# Odds table sums to ~100%
	var odds: Array[Dictionary] = WheelScript.call("get_odds_table")
	var pct_sum := 0.0
	for entry in odds:
		pct_sum += float(entry.get("percent", 0.0))
	if odds.size() == DailySpinRules.default_table().size() and absf(pct_sum - 100.0) <= 0.5:
		p += 1
	else:
		f += 1
		errs.append("Wheel odds percentages should sum to ~100%%, got %.2f" % pct_sum)

	return {"passed": p, "failed": f, "errors": errs}
