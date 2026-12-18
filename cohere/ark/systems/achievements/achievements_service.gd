class_name AchievementsService
extends RefCounted

## Phase 9 Achievements evaluator & toast queue (spec §6.8).

const DATA_PATH := "res://ark/data/achievements.json"

static var _catalog_cache: Array[Dictionary] = []
static var _pending_toasts: Array[Dictionary] = []


static func _ensure_loaded() -> void:
	if not _catalog_cache.is_empty():
		return
	if not FileAccess.file_exists(DATA_PATH):
		return
	var raw := FileAccess.get_file_as_string(DATA_PATH)
	var j := JSON.new()
	if j.parse(raw) != OK or not (j.data is Dictionary):
		return
	var arr: Variant = (j.data as Dictionary).get("achievements", [])
	if arr is Array:
		for item in (arr as Array):
			if item is Dictionary:
				_catalog_cache.append((item as Dictionary).duplicate(true))


static func get_catalog() -> Array[Dictionary]:
	_ensure_loaded()
	var out: Array[Dictionary] = []
	for item in _catalog_cache:
		out.append(item.duplicate(true))
	return out


static func clear_pending_toasts() -> void:
	_pending_toasts.clear()


static func pop_pending_toasts() -> Array[Dictionary]:
	var out: Array[Dictionary] = _pending_toasts.duplicate(true)
	_pending_toasts.clear()
	return out


static func evaluate(state: Dictionary, event: Dictionary = {}) -> Array[Dictionary]:
	_ensure_loaded()
	if not (state.get("achievements") is Dictionary):
		state["achievements"] = {}
	var unlocked_map: Dictionary = state["achievements"]

	var completed_count := (state.get("completed_levels", {}) as Dictionary).size() if state.get("completed_levels") is Dictionary else 0
	var total_stars := VoyageRankService.count_total_stars(state)
	var roster_count := (state.get("roster", []) as Array).size() if state.get("roster") is Array else 0
	var cs: Dictionary = state.get("combo_stats", {}) if state.get("combo_stats") is Dictionary else {}
	var best_combo := maxi(int(cs.get("best_combo", 0)), int(event.get("combo", 0)))
	var fw: Dictionary = state.get("fair_winds", {}) if state.get("fair_winds") is Dictionary else {}
	var best_streak := maxi(int(fw.get("best_streak", 0)), int(fw.get("streak", 0)))
	var coins := int(state.get("coins", 0))
	var ev_type := str(event.get("type", ""))
	var ev_stars := int(event.get("stars", 0))
	var has_three_star := ev_stars >= 3
	if not has_three_star and state.get("level_stars") is Dictionary:
		for sk in (state["level_stars"] as Dictionary).keys():
			if int((state["level_stars"] as Dictionary)[sk]) >= 3:
				has_three_star = true
				break

	var newly_unlocked: Array[Dictionary] = []
	for entry in _catalog_cache:
		var aid := str(entry.get("id", ""))
		if aid == "" or unlocked_map.has(aid):
			continue
		var matched := false
		match aid:
			"first_rescue":
				matched = completed_count >= 1
			"levels_5":
				matched = completed_count >= 5
			"levels_25":
				matched = completed_count >= 25
			"levels_100":
				matched = completed_count >= 100
			"levels_500":
				matched = completed_count >= 500
			"levels_1000":
				matched = completed_count >= 1000
			"levels_2350":
				matched = completed_count >= 2350
			"stars_60":
				matched = total_stars >= 60
			"stars_250":
				matched = total_stars >= 250
			"stars_700":
				matched = total_stars >= 700
			"stars_1500":
				matched = total_stars >= 1500
			"stars_3000":
				matched = total_stars >= 3000
			"stars_5000":
				matched = total_stars >= 5000
			"friends_3":
				matched = roster_count >= 3
			"friends_10":
				matched = roster_count >= 10
			"friends_20":
				matched = roster_count >= 20
			"friends_30":
				matched = roster_count >= 30
			"companion_switch":
				matched = ev_type == "companion_selected"
			"perfect_level":
				matched = has_three_star
			"ripple_combo_2":
				matched = best_combo >= 2
			"ripple_combo_4":
				matched = best_combo >= 4
			"fair_winds_3":
				matched = best_streak >= 3
			"fair_winds_7":
				matched = best_streak >= 7
			"name_it_first":
				matched = ev_type == "name_it_hit" or int(event.get("name_it_hits", 0)) > 0
			"daily_wheel_first":
				matched = ev_type == "daily_wheel_spun" or int(state.get("last_daily_spin_unix", 0)) > 0
			"supplies_first":
				matched = ev_type == "supplies_purchased"
			"backdrop_change":
				matched = ev_type == "backdrop_selected" or str(state.get("selected_theme", ThemeCatalog.DEFAULT_THEME_ID)) != ThemeCatalog.DEFAULT_THEME_ID
			"coin_hoard_1000":
				matched = coins >= 1000
		if matched:
			unlocked_map[aid] = {"unlocked_at": int(Time.get_unix_time_from_system())}
			var payload := entry.duplicate(true)
			newly_unlocked.append(payload)
			_pending_toasts.append(payload)

	state["achievements"] = unlocked_map
	return newly_unlocked


static func get_entries_with_status(state: Dictionary) -> Array[Dictionary]:
	_ensure_loaded()
	var unlocked_map: Dictionary = state.get("achievements", {}) if state.get("achievements") is Dictionary else {}
	var out: Array[Dictionary] = []
	for entry in _catalog_cache:
		var aid := str(entry.get("id", ""))
		var d := entry.duplicate(true)
		d["unlocked"] = unlocked_map.has(aid)
		out.append(d)
	return out
