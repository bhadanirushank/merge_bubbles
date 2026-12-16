extends Node

## Central progression, economy, hearts, boosters, themes, and settings coordinator.

signal coins_changed(coins: int)
signal hearts_changed(hearts: int, max_hearts: int, seconds_until_next: int)
signal boosters_changed
signal theme_changed(theme_id: String)
signal settings_changed
signal progression_changed
signal map_state_changed

const StarRatingScript := preload("res://scripts/core/star_rating.gd")

const REVIVE_COIN_COST := 1500
const BOOSTER_COIN_COST := 1200
const REWARD_MILESTONES := [
	{"level_num": 2, "booster": "link", "amount": 1, "label": "Link"},
	{"level_num": 4, "booster": "lightbulb", "amount": 1, "label": "Lightbulb"},
	{"level_num": 7, "booster": "compass", "amount": 1, "label": "Compass"},
	{"level_num": 8, "booster": "hammer", "amount": 1, "label": "Magic Hammer"},
]

var state: Dictionary = {}
var _heart_state: Dictionary = {}
var _tick_accum := 0.0


func _ready() -> void:
	load_from_disk()


func _process(delta: float) -> void:
	if _heart_state.is_empty():
		return
	_tick_accum += delta
	if _tick_accum >= 1.0:
		_tick_accum = 0.0
		_sync_hearts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not state.is_empty():
			_sync_hearts()
			flush_save()


func _get_save_manager() -> Node:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null:
		return sm
	return null


func load_from_disk() -> void:
	var now_unix: int = int(Time.get_unix_time_from_system())
	var sm := _get_save_manager()
	if sm != null and sm.has_method("load_save"):
		state = sm.call("load_save", "", now_unix)
	else:
		var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
		state = save_cls.call("default_data", now_unix)
	_heart_state = HeartRules.init_with_data(
		int(state["hearts"]),
		int(state["last_heart_refill_unix"]),
		now_unix
	)
	state["hearts"] = int(_heart_state["hearts"])
	state["last_heart_refill_unix"] = int(_heart_state["last_refill_unix"])
	_apply_audio_settings()
	Localization.apply_language(str(get_setting("language", "English")))
	emit_all()


func flush_save() -> void:
	if state.is_empty():
		return
	var sm := _get_save_manager()
	if sm != null and sm.has_method("save_atomic"):
		sm.call("save_atomic", state)


func emit_all() -> void:
	coins_changed.emit(get_coins())
	hearts_changed.emit(get_hearts(), get_max_hearts(), get_seconds_to_next_heart())
	boosters_changed.emit()
	theme_changed.emit(get_selected_theme())
	settings_changed.emit()
	progression_changed.emit()


func get_current_level_index() -> int:
	return clampi(int(state.get("current_level_index", 0)), 0, maxi(LevelRepository.count() - 1, 0))


func get_current_level_number() -> int:
	return get_current_level_index() + 1


func get_completed_count() -> int:
	var completed: Dictionary = state.get("completed_levels", {})
	return completed.size()


func get_coins() -> int:
	return int(state.get("coins", 0))


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	state["coins"] = int(state["coins"]) + amount
	coins_changed.emit(get_coins())
	flush_save()


func spend_coins(amount: int) -> bool:
	if amount <= 0 or get_coins() < amount:
		return false
	state["coins"] = get_coins() - amount
	coins_changed.emit(get_coins())
	flush_save()
	return true


func get_hearts() -> int:
	return int(_heart_state.get("hearts", 5))


func get_max_hearts() -> int:
	return int(_heart_state.get("max_hearts", 5))


func get_seconds_to_next_heart() -> int:
	var now_unix: int = int(Time.get_unix_time_from_system())
	return HeartRules.seconds_until_next(_heart_state, now_unix)


func spend_heart() -> bool:
	var now_unix: int = int(Time.get_unix_time_from_system())
	_sync_hearts()
	if get_hearts() <= 0:
		return false
	_heart_state = HeartRules.spend_heart(_heart_state, now_unix)
	state["hearts"] = int(_heart_state["hearts"])
	state["last_heart_refill_unix"] = int(_heart_state["last_refill_unix"])
	hearts_changed.emit(get_hearts(), get_max_hearts(), get_seconds_to_next_heart())
	flush_save()
	return true


func refill_hearts_with_coins() -> bool:
	if get_hearts() >= get_max_hearts():
		return false
	if not spend_coins(HeartRules.DEFAULT_REFILL_COIN_COST):
		return false
	var now_unix: int = int(Time.get_unix_time_from_system())
	_heart_state = HeartRules.refill_full(_heart_state, now_unix)
	state["hearts"] = int(_heart_state["hearts"])
	state["last_heart_refill_unix"] = int(_heart_state["last_refill_unix"])
	hearts_changed.emit(get_hearts(), get_max_hearts(), 0)
	flush_save()
	return true


func grant_free_heart() -> void:
	var now_unix: int = int(Time.get_unix_time_from_system())
	_heart_state = HeartRules.add_hearts(_heart_state, 1, now_unix)
	state["hearts"] = int(_heart_state["hearts"])
	state["last_heart_refill_unix"] = int(_heart_state["last_refill_unix"])
	hearts_changed.emit(get_hearts(), get_max_hearts(), get_seconds_to_next_heart())
	flush_save()


func is_booster_unlocked(kind: String) -> bool:
	var unlocked: Dictionary = state.get("unlocked_boosters", {})
	return bool(unlocked.get(kind, false))


func get_booster_charges(kind: String) -> int:
	var boosters: Dictionary = state.get("boosters", {})
	return int(boosters.get(kind, 0))


func consume_booster(kind: String) -> bool:
	if not is_booster_unlocked(kind):
		return false
	var charges: int = get_booster_charges(kind)
	if charges > 0:
		state["boosters"][kind] = charges - 1
		boosters_changed.emit()
		flush_save()
		return true
	return false


func buy_and_consume_booster(kind: String) -> bool:
	if not is_booster_unlocked(kind):
		return false
	if spend_coins(BOOSTER_COIN_COST):
		return true
	return false


func add_booster_charges(kind: String, amount: int) -> void:
	if amount <= 0:
		return
	state["unlocked_boosters"][kind] = true
	state["boosters"][kind] = get_booster_charges(kind) + amount
	boosters_changed.emit()
	flush_save()


func get_discovered_categories() -> Array:
	return state.get("discovered_categories", []).duplicate()


func get_user_id() -> String:
	return str(state.get("user_id", "COH-10042"))


func record_discovered_category(title: String) -> void:
	if title == "":
		return
	var arr: Array = state.get("discovered_categories", [])
	if not arr.has(title):
		arr.append(title)
		state["discovered_categories"] = arr


func get_rescue_stats() -> Dictionary:
	var raw: Variant = state.get("rescue_stats", {})
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {"total_rescued": 0, "by_species": {}, "rewarded_levels": {}}


func get_total_animals_rescued() -> int:
	var raw: Variant = state.get("rescue_stats", {})
	if raw is Dictionary:
		return int((raw as Dictionary).get("total_rescued", 0))
	return 0


func get_level_best_stars(level_num: int) -> int:
	var stars_dict: Variant = state.get("level_stars", {})
	if stars_dict is Dictionary:
		var val := int((stars_dict as Dictionary).get(str(level_num), 0))
		if val > 0:
			return clampi(val, 1, 3)
	if is_level_completed(level_num):
		return 1
	return 0


func get_total_stars() -> int:
	var stars_dict: Variant = state.get("level_stars", {})
	var total := 0
	if stars_dict is Dictionary:
		for k in (stars_dict as Dictionary).keys():
			total += clampi(int((stars_dict as Dictionary)[k]), 1, 3)
	return total


func get_max_stars() -> int:
	return MapCatalog.TOTAL_CAMPAIGN_LEVELS * 3


func get_territory_star_progress(territory_id: String) -> Dictionary:
	var terr := MapCatalog.get_territory_by_id(territory_id)
	var sl := int(terr.get("start_level", 1))
	var el := int(terr.get("end_level", 1))
	var earned := 0
	for ln in range(sl, el + 1):
		earned += get_level_best_stars(ln)
	var max_s := maxi(el - sl + 1, 0) * 3
	return {
		"territory_id": str(terr["id"]),
		"earned": earned,
		"max": max_s,
	}


func get_kingdom_star_progress(kingdom: String) -> Dictionary:
	if kingdom == "" or kingdom == "all":
		return {"kingdom": "all", "earned": get_total_stars(), "max": get_max_stars()}
	var earned := 0
	var max_s := 0
	for terr in MapCatalog.get_territories_for_kingdom(kingdom):
		var sp := get_territory_star_progress(str(terr["id"]))
		earned += int(sp["earned"])
		max_s += int(sp["max"])
	return {"kingdom": kingdom, "earned": earned, "max": max_s}


func get_pending_map_celebration() -> Dictionary:
	var ms: Variant = state.get("map_state", {})
	if ms is Dictionary:
		var pc: Variant = (ms as Dictionary).get("pending_celebration", {})
		if pc is Dictionary and int((pc as Dictionary).get("level_num", 0)) >= 1:
			return (pc as Dictionary).duplicate(true)
	return {}


func clear_pending_map_celebration() -> void:
	var ms: Dictionary = state.get("map_state", {})
	if ms.has("pending_celebration") and not (ms["pending_celebration"] as Dictionary).is_empty():
		ms["pending_celebration"] = {}
		state["map_state"] = ms
		flush_save()


func is_level_completed(level_num: int) -> bool:
	var completed: Variant = state.get("completed_levels", {})
	if completed is Dictionary:
		return bool((completed as Dictionary).get(str(level_num), false))
	return false


func get_highest_unlocked_index() -> int:
	return clampi(maxi(int(state.get("highest_unlocked_index", 0)), get_current_level_index()), 0, maxi(LevelRepository.count() - 1, 0))


func is_level_unlocked(level_index: int) -> bool:
	return level_index >= 0 and level_index <= get_highest_unlocked_index()


func get_map_state() -> Dictionary:
	var raw: Variant = state.get("map_state", {})
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {"claimed_treasures": {}, "seen_territory_unlocks": {ThemeCatalog.DEFAULT_THEME_ID: true}, "last_scroll_level": 1, "last_kingdom_filter": "all"}


func is_treasure_claimed(treasure_id: String) -> bool:
	var ms: Dictionary = state.get("map_state", {})
	var claimed: Variant = ms.get("claimed_treasures", {})
	if claimed is Dictionary:
		return bool((claimed as Dictionary).get(treasure_id, false))
	return false


func can_claim_treasure(treasure_id: String) -> bool:
	var tr_spec: Dictionary = MapCatalog.get_treasure_by_id(treasure_id)
	if tr_spec.is_empty():
		return false
	if is_treasure_claimed(treasure_id):
		return false
	return is_level_completed(int(tr_spec["level_num"]))


func claim_map_treasure(treasure_id: String) -> Dictionary:
	if not can_claim_treasure(treasure_id):
		return {"ok": false}
	var tr_spec: Dictionary = MapCatalog.get_treasure_by_id(treasure_id)
	var ms: Dictionary = state.get("map_state", {"claimed_treasures": {}, "seen_territory_unlocks": {}, "last_scroll_level": 1, "last_kingdom_filter": "all"})
	var claimed: Dictionary = ms.get("claimed_treasures", {})
	claimed[treasure_id] = true
	ms["claimed_treasures"] = claimed
	state["map_state"] = ms

	var coin_amt: int = int(tr_spec.get("coins", 0))
	if coin_amt > 0:
		state["coins"] = get_coins() + coin_amt
		coins_changed.emit(get_coins())
	var bst_kind: String = str(tr_spec.get("booster", ""))
	var bst_amt: int = int(tr_spec.get("booster_amount", 0))
	if bst_kind != "" and bst_amt > 0:
		state["unlocked_boosters"][bst_kind] = true
		state["boosters"][bst_kind] = get_booster_charges(bst_kind) + bst_amt
		boosters_changed.emit()

	map_state_changed.emit()
	flush_save()
	return {"ok": true, "treasure": tr_spec}


func has_seen_territory_unlock(theme_id: String) -> bool:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	var ms: Dictionary = state.get("map_state", {})
	var seen: Variant = ms.get("seen_territory_unlocks", {})
	if seen is Dictionary:
		return bool((seen as Dictionary).get(canonical, false))
	return canonical == ThemeCatalog.DEFAULT_THEME_ID


func mark_territory_unlock_seen(theme_id: String) -> void:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	var ms: Dictionary = state.get("map_state", {"claimed_treasures": {}, "seen_territory_unlocks": {}, "last_scroll_level": 1, "last_kingdom_filter": "all"})
	var seen: Dictionary = ms.get("seen_territory_unlocks", {})
	if not bool(seen.get(canonical, false)):
		seen[canonical] = true
		ms["seen_territory_unlocks"] = seen
		state["map_state"] = ms
		map_state_changed.emit()
		flush_save()


func set_last_map_position(level_num: int, kingdom_filter: String = "all") -> void:
	var ms: Dictionary = state.get("map_state", {"claimed_treasures": {}, "seen_territory_unlocks": {}, "last_scroll_level": 1, "last_kingdom_filter": "all"})
	ms["last_scroll_level"] = clampi(level_num, 1, MapCatalog.TOTAL_CAMPAIGN_LEVELS)
	if kingdom_filter in ["all", "ocean", "fire", "ice", "heaven"]:
		ms["last_kingdom_filter"] = kingdom_filter
	state["map_state"] = ms
	flush_save()


func get_kingdom_map_progress(kingdom: String) -> Dictionary:
	var territories := MapCatalog.get_territories_for_kingdom(kingdom)
	var unlocked_terr := 0
	var total_levels := 0
	var completed_levels := 0
	var stars_earned := 0
	var completed_dict: Dictionary = state.get("completed_levels", {})
	for terr in territories:
		if is_theme_unlocked(str(terr["id"])):
			unlocked_terr += 1
		var sl: int = int(terr["start_level"])
		var el: int = int(terr["end_level"])
		total_levels += (el - sl + 1)
		for ln in range(sl, el + 1):
			if completed_dict.has(str(ln)):
				completed_levels += 1
			stars_earned += get_level_best_stars(ln)
	return {
		"kingdom": kingdom,
		"territories_total": territories.size(),
		"territories_unlocked": unlocked_terr,
		"levels_total": total_levels,
		"levels_completed": completed_levels,
		"stars_earned": stars_earned,
		"stars_max": total_levels * 3,
	}


func complete_level(level_index: int, coin_reward: int = 50, win_metrics: Dictionary = {}) -> Dictionary:
	var level_num: int = level_index + 1
	var completed: Dictionary = state.get("completed_levels", {})
	var first_time: bool = not completed.has(str(level_num))
	var prev_best_stars: int = get_level_best_stars(level_num)
	completed[str(level_num)] = true
	state["completed_levels"] = completed

	var earned_stars: int = 3
	if win_metrics.has("stars"):
		earned_stars = clampi(int(win_metrics["stars"]), 1, 3)
	elif not win_metrics.is_empty():
		earned_stars = StarRatingScript.calculate_stars(
			int(win_metrics.get("min_required_moves", 1)),
			int(win_metrics.get("initial_moves", 20)),
			int(win_metrics.get("moves_used", 0)),
			int(win_metrics.get("moves_from_revive", 0))
		)
	var best_stars: int = maxi(prev_best_stars, earned_stars)
	var stars_dict: Dictionary = state.get("level_stars", {})
	stars_dict[str(level_num)] = best_stars
	state["level_stars"] = stars_dict

	var rescue_bonus_coins: int = 0
	var lvl_spec: Dictionary = LevelRepository.get_level(level_index)
	var lvl_rescue: Variant = lvl_spec.get("rescue", {})
	if lvl_rescue is Dictionary and bool((lvl_rescue as Dictionary).get("enabled", false)):
		var rs_targets: Array = (lvl_rescue as Dictionary).get("targets", [])
		if not rs_targets.is_empty():
			var rstats: Dictionary = state.get("rescue_stats", {"total_rescued": 0, "by_species": {}, "rewarded_levels": {}})
			var rew_lvls: Dictionary = rstats.get("rewarded_levels", {})
			if not rew_lvls.has(str(level_num)):
				rew_lvls[str(level_num)] = true
				rstats["rewarded_levels"] = rew_lvls
				rstats["total_rescued"] = int(rstats.get("total_rescued", 0)) + rs_targets.size()
				var by_sp: Dictionary = rstats.get("by_species", {})
				var theme_dict := ThemeCatalog.get_theme(get_selected_theme())
				var def_mid := MascotCatalog.get_rescue_mascot_id_for_theme(theme_dict)
				for rt in rs_targets:
					var mid_r: String = str((rt as Dictionary).get("mascot_id", ""))
					if mid_r == "":
						mid_r = def_mid
					by_sp[mid_r] = int(by_sp.get(mid_r, 0)) + 1
				rstats["by_species"] = by_sp
				state["rescue_stats"] = rstats
				rescue_bonus_coins = 25 * rs_targets.size()
				coin_reward += rescue_bonus_coins

	var total_levels: int = LevelRepository.count()
	var next_frontier: int = mini(level_index + 1, total_levels - 1) if total_levels > 0 else 0
	var prev_highest: int = int(state.get("highest_unlocked_index", 0))
	var prev_cur: int = int(state.get("current_level_index", 0))
	state["highest_unlocked_index"] = maxi(prev_highest, next_frontier)
	state["current_level_index"] = maxi(maxi(prev_cur, next_frontier), int(state["highest_unlocked_index"]))

	# Check booster unlock milestones
	var unlocked_reward: Dictionary = {}
	if first_time:
		for m in REWARD_MILESTONES:
			if int(m["level_num"]) == level_num:
				var bk: String = str(m["booster"])
				if not is_booster_unlocked(bk):
					state["unlocked_boosters"][bk] = true
					state["boosters"][bk] = get_booster_charges(bk) + int(m["amount"])
					unlocked_reward = m.duplicate(true)

	# Check theme unlocks & record unseen milestone notifications once per theme
	var unlocked_themes: Array = state.get("unlocked_themes", [ThemeCatalog.DEFAULT_THEME_ID])
	var seen_unlocks: Array = state.get("seen_theme_unlocks", unlocked_themes.duplicate())
	var done_count: int = completed.size()
	var newly_unlocked_theme: Dictionary = {}
	for t in ThemeCatalog.all_themes():
		var tid: String = str(t["id"])
		if done_count >= int(t["unlock_levels"]):
			if not unlocked_themes.has(tid):
				unlocked_themes.append(tid)
			if not seen_unlocks.has(tid) and newly_unlocked_theme.is_empty():
				newly_unlocked_theme = t
	state["unlocked_themes"] = unlocked_themes
	state["seen_theme_unlocks"] = seen_unlocks

	var terr_done := MapCatalog.get_territory_for_level(level_num)
	var is_terr_end := (level_num == int(terr_done.get("end_level", -1)))
	var terr_completed_now := first_time and is_terr_end
	var next_lvl_num := mini(level_num + 1, maxi(total_levels, 1))
	var next_terr := MapCatalog.get_territory_for_level(next_lvl_num)
	var ms: Dictionary = state.get("map_state", {"claimed_treasures": {}, "seen_territory_unlocks": {}, "last_scroll_level": 1, "last_kingdom_filter": "all"})
	ms["pending_celebration"] = {
		"level_num": level_num,
		"stars": earned_stars,
		"prev_best": prev_best_stars,
		"best_stars": best_stars,
		"was_replay": not first_time,
		"territory_completed": terr_completed_now,
		"completed_territory_id": str(terr_done.get("id", "")),
		"next_territory_id": str(next_terr.get("id", "")),
		"next_level": next_lvl_num,
		"is_finale": (level_num == MapCatalog.TOTAL_CAMPAIGN_LEVELS),
	}
	state["map_state"] = ms

	flush_save()
	boosters_changed.emit()
	progression_changed.emit()
	map_state_changed.emit()

	return {
		"coin_reward": coin_reward,
		"rescue_bonus_coins": rescue_bonus_coins,
		"rescue_total": get_total_animals_rescued(),
		"unlocked_booster": unlocked_reward,
		"unlocked_theme": newly_unlocked_theme,
		"completed_count": done_count,
		"stars": earned_stars,
		"prev_best_stars": prev_best_stars,
		"best_stars": best_stars,
		"was_replay": not first_time,
		"territory_completed": terr_completed_now,
		"completed_territory": terr_done,
		"next_territory": next_terr,
		"moves_remaining": int(win_metrics.get("moves_remaining", 0)),
		"effective_remaining": int(win_metrics.get("effective_remaining", 0)),
		"total_stars": get_total_stars(),
	}


func get_reward_progress(level_num: int) -> Dictionary:
	for m in REWARD_MILESTONES:
		var target: int = int(m["level_num"])
		if level_num <= target:
			var prev: int = 0
			for p in REWARD_MILESTONES:
				if int(p["level_num"]) < target:
					prev = int(p["level_num"])
			return {
				"current": level_num - prev,
				"target": target - prev,
				"booster": str(m["booster"]),
				"label": str(m["label"]),
			}
	return {"current": 1, "target": 1, "booster": "compass", "label": "All Unlocked"}


func is_tutorial_seen(tut_id: String) -> bool:
	var seen: Dictionary = state.get("tutorials_seen", {})
	return bool(seen.get(tut_id, false))


func mark_tutorial_seen(tut_id: String) -> void:
	if tut_id == "":
		return
	var seen: Dictionary = state.get("tutorials_seen", {})
	seen[tut_id] = true
	state["tutorials_seen"] = seen
	flush_save()


func save_in_progress_board(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	state["in_progress_board"] = snap.duplicate(true)
	flush_save()


func get_in_progress_board(expected_level_id: int = -1) -> Dictionary:
	var raw: Variant = state.get("in_progress_board", {})
	if not (raw is Dictionary):
		return {}
	var d: Dictionary = raw
	if d.is_empty():
		return {}
	if expected_level_id > 0 and int(d.get("level_id", -1)) != expected_level_id:
		return {}
	return d.duplicate(true)


func clear_in_progress_board() -> void:
	if state.has("in_progress_board") and not (state["in_progress_board"] as Dictionary).is_empty():
		state["in_progress_board"] = {}
		flush_save()


func get_selected_theme() -> String:
	return ThemeCatalog.migrate_theme_id(str(state.get("selected_theme", ThemeCatalog.DEFAULT_THEME_ID)))


func get_selected_kingdom() -> String:
	var t := ThemeCatalog.get_theme(get_selected_theme())
	return str(t.get("kingdom", "ocean"))


func mark_theme_unlock_seen(theme_id: String) -> void:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	var seen: Array = state.get("seen_theme_unlocks", [])
	if not seen.has(canonical):
		seen.append(canonical)
		state["seen_theme_unlocks"] = seen
		flush_save()


func is_theme_unlocked(theme_id: String) -> bool:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	var arr: Array = state.get("unlocked_themes", [ThemeCatalog.DEFAULT_THEME_ID])
	return arr.has(theme_id) or arr.has(canonical)


func select_theme(theme_id: String) -> bool:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	if not is_theme_unlocked(canonical):
		return false
	state["selected_theme"] = canonical
	theme_changed.emit(canonical)
	flush_save()
	return true


func get_setting(key: String, fallback: Variant = true) -> Variant:
	var s: Dictionary = state.get("settings", {})
	return s.get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	if key == "language":
		value = Localization.apply_language(str(value))
	state["settings"][key] = value
	_apply_audio_settings()
	settings_changed.emit()
	flush_save()


func is_daily_spin_ready() -> bool:
	var now_unix: int = int(Time.get_unix_time_from_system())
	return DailySpinRules.is_spin_available(int(state.get("last_daily_spin_unix", 0)), now_unix)


func perform_daily_spin(seed_override: int = -1) -> Dictionary:
	var now_unix: int = int(Time.get_unix_time_from_system())
	var table: Array[Dictionary] = DailySpinRules.default_table()
	var s: int = seed_override if seed_override >= 0 else now_unix
	var idx: int = DailySpinRules.select_weighted_index(table, s)
	if idx < 0:
		return {}
	var reward: Dictionary = table[idx].duplicate(true)
	state["last_daily_spin_unix"] = now_unix
	if str(reward["kind"]) == "coins":
		add_coins(int(reward["amount"]))
	elif str(reward["kind"]) == "booster":
		add_booster_charges(str(reward["booster"]), int(reward["amount"]))
	reward["index"] = idx
	flush_save()
	return reward


func _sync_hearts() -> void:
	var now_unix: int = int(Time.get_unix_time_from_system())
	var before: int = get_hearts()
	_heart_state = HeartRules.sync_time(_heart_state, now_unix)
	var after: int = get_hearts()
	state["hearts"] = after
	state["last_heart_refill_unix"] = int(_heart_state["last_refill_unix"])
	if after != before or after < get_max_hearts():
		hearts_changed.emit(after, get_max_hearts(), get_seconds_to_next_heart())
	if after != before:
		flush_save()


func _apply_audio_settings() -> void:
	if Engine.has_singleton("AudioManager"):
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("apply_settings", bool(get_setting("music", true)), bool(get_setting("sfx", true)))
