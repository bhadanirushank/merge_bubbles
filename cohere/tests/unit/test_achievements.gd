extends RefCounted

const ACHIEVEMENTS_SCRIPT_PATH := "res://ark/systems/achievements/achievements_service.gd"


func run_suite(_tree: SceneTree) -> Dictionary:
	if not ResourceLoader.exists(ACHIEVEMENTS_SCRIPT_PATH):
		return {"passed": 0, "failed": 1, "errors": ["Missing %s" % ACHIEVEMENTS_SCRIPT_PATH]}
	var AchievementsScript := load(ACHIEVEMENTS_SCRIPT_PATH) as GDScript
	if AchievementsScript == null:
		return {"passed": 0, "failed": 1, "errors": ["Failed to load %s" % ACHIEVEMENTS_SCRIPT_PATH]}

	var p := 0
	var f := 0
	var errs: Array[String] = []

	AchievementsScript.call("clear_pending_toasts")
	var catalog: Array[Dictionary] = AchievementsScript.call("get_catalog")
	if catalog.size() >= 25:
		p += 1
	else:
		f += 1
		errs.append("Expected >= 25 achievements in achievements.json, got %d" % catalog.size())

	var st := SaveService.default_data(1700000000)
	st["completed_levels"] = {"1": true}
	st["level_stars"] = {"1": 3}
	st["roster"] = ["mascot_ocean_octopus"]

	var unlocked1: Array[Dictionary] = AchievementsScript.call("evaluate", st, {"type": "level_won", "level_num": 1, "stars": 3, "combo": 2})
	if not unlocked1.is_empty() and (st.get("achievements", {}) as Dictionary).size() == unlocked1.size():
		p += 1
	else:
		f += 1
		errs.append("Completing first level should unlock at least 1 achievement cleanly")

	# Pending toast queue received entries
	var toasts: Array = AchievementsScript.call("pop_pending_toasts")
	if toasts.size() == unlocked1.size():
		p += 1
	else:
		f += 1
		errs.append("Expected %d pending achievement toasts, got %d" % [unlocked1.size(), toasts.size()])

	# Re-evaluating same state must NOT unlock duplicates or emit duplicate toasts
	var count_before := (st.get("achievements", {}) as Dictionary).size()
	var unlocked_dup: Array[Dictionary] = AchievementsScript.call("evaluate", st, {"type": "level_won", "level_num": 1, "stars": 3, "combo": 2})
	var toasts_dup: Array = AchievementsScript.call("pop_pending_toasts")
	if unlocked_dup.is_empty() and toasts_dup.is_empty() and (st.get("achievements", {}) as Dictionary).size() == count_before:
		p += 1
	else:
		f += 1
		errs.append("Achievements must unlock only once without duplicate toasts")

	# Persistence through SaveService.validate_and_sanitize preserves achievements
	var sanitized := SaveService.validate_and_sanitize(st, 1700000100)
	if (sanitized.get("achievements", {}) as Dictionary).size() == count_before:
		p += 1
	else:
		f += 1
		errs.append("SaveService.validate_and_sanitize must preserve unlocked achievements")

	# Additional triggers unlock distinct achievements (Sailor rank, Daily Spin, Supplies, Companion switch)
	for i in range(1, 25):
		st["completed_levels"][str(i)] = true
		st["level_stars"][str(i)] = 3
	st["voyage_rank"] = "Sailor"
	st["last_daily_spin_unix"] = 1766050000
	var extra_u: Array[Dictionary] = AchievementsScript.call("evaluate", st, {"type": "daily_wheel_spun"})
	if not extra_u.is_empty() and (st.get("achievements", {}) as Dictionary).size() > count_before:
		p += 1
	else:
		f += 1
		errs.append("Subsequent progression milestones should unlock additional achievements")

	return {"passed": p, "failed": f, "errors": errs}
