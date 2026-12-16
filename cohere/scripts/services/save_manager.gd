extends Node

## Atomic, versioned JSON persistence with backup fallback and schema migration.

const SAVE_VERSION := 1
const DEFAULT_SAVE_PATH := "user://cohere_save.json"

var save_path: String = DEFAULT_SAVE_PATH


static func default_data(now_unix: int = 0) -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"current_level_index": 0,
		"highest_unlocked_index": 0,
		"completed_levels": {},
		"level_stars": {},
		"coins": 1500,
		"hearts": 5,
		"last_heart_refill_unix": now_unix,
		"boosters": {
			"link": 0,
			"lightbulb": 0,
			"compass": 0,
			"hammer": 0,
		},
		"unlocked_boosters": {
			"link": false,
			"lightbulb": false,
			"compass": false,
			"hammer": false,
		},
		"tutorials_seen": {},
		"unlocked_themes": [ThemeCatalog.DEFAULT_THEME_ID],
		"seen_theme_unlocks": [ThemeCatalog.DEFAULT_THEME_ID],
		"selected_theme": ThemeCatalog.DEFAULT_THEME_ID,
		"discovered_categories": [],
		"rescue_stats": {
			"total_rescued": 0,
			"by_species": {},
			"rewarded_levels": {},
		},
		"map_state": {
			"claimed_treasures": {},
			"seen_territory_unlocks": {ThemeCatalog.DEFAULT_THEME_ID: true},
			"last_scroll_level": 1,
			"last_kingdom_filter": "all",
			"pending_celebration": {},
		},
		"in_progress_board": {},
		"settings": {
			"music": true,
			"sfx": true,
			"haptics": true,
			"language": "English",
			"tap_assist": false,
		},
		"last_daily_spin_unix": 0,
		"user_id": "COH-10042",
	}


func save_atomic(data: Dictionary, path: String = "") -> Error:
	var target: String = path if path != "" else save_path
	var payload: Dictionary = validate_and_sanitize(data)
	var tmp: String = target + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	if not f.store_string(JSON.stringify(payload, "\t")):
		f.close()
		return ERR_FILE_CANT_WRITE
	f.close()

	var abs_target: String = ProjectSettings.globalize_path(target)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp)
	var abs_bak: String = abs_target + ".bak"
	if FileAccess.file_exists(target):
		if FileAccess.file_exists(target + ".bak"):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.rename_absolute(abs_target, abs_bak)
	return DirAccess.rename_absolute(abs_tmp, abs_target)


func load_save(path: String = "", now_unix: int = 0) -> Dictionary:
	var target: String = path if path != "" else save_path
	for candidate in [target, target + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var raw: String = FileAccess.get_file_as_string(candidate)
		var json := JSON.new()
		if json.parse(raw) != OK:
			continue
		if not (json.data is Dictionary):
			continue
		var parsed: Dictionary = json.data
		var ver: int = int(parsed.get("version", 0))
		if ver <= 0 or ver > SAVE_VERSION:
			continue
		return validate_and_sanitize(parsed, now_unix)
	return default_data(now_unix)


static func validate_and_sanitize(raw: Dictionary, now_unix: int = 0) -> Dictionary:
	var out: Dictionary = default_data(now_unix)
	out["version"] = SAVE_VERSION
	out["current_level_index"] = maxi(int(raw.get("current_level_index", 0)), 0)
	out["highest_unlocked_index"] = maxi(int(raw.get("highest_unlocked_index", out["current_level_index"])), 0)
	if raw.get("completed_levels") is Dictionary:
		out["completed_levels"] = (raw["completed_levels"] as Dictionary).duplicate(true)
	var sanitized_stars := {}
	if raw.get("level_stars") is Dictionary:
		var raw_stars: Dictionary = raw["level_stars"]
		for sk in raw_stars.keys():
			var ln_i := int(sk)
			var st_i := int(raw_stars[sk])
			if ln_i >= 1 and st_i >= 1:
				sanitized_stars[str(ln_i)] = clampi(st_i, 1, 3)
	for ck in (out["completed_levels"] as Dictionary).keys():
		if bool((out["completed_levels"] as Dictionary)[ck]):
			var skey := str(ck)
			if not sanitized_stars.has(skey):
				# Conservative single-star default migrated once for legacy completed levels
				sanitized_stars[skey] = 1
	out["level_stars"] = sanitized_stars
	out["coins"] = maxi(int(raw.get("coins", 1500)), 0)
	out["hearts"] = clampi(int(raw.get("hearts", 5)), 0, HeartRules.DEFAULT_MAX_HEARTS)
	out["last_heart_refill_unix"] = int(raw.get("last_heart_refill_unix", now_unix))

	var raw_boosters: Variant = raw.get("boosters", {})
	if raw_boosters is Dictionary:
		for k in ["link", "lightbulb", "compass", "hammer"]:
			out["boosters"][k] = maxi(int((raw_boosters as Dictionary).get(k, 0)), 0)

	var raw_unlocked: Variant = raw.get("unlocked_boosters", {})
	if raw_unlocked is Dictionary:
		for k in ["link", "lightbulb", "compass", "hammer"]:
			out["unlocked_boosters"][k] = bool((raw_unlocked as Dictionary).get(k, false))
		# Migrate existing saves that passed Level 8 before Hammer existed without disturbing fresh saves
		if not (raw_unlocked as Dictionary).has("hammer") and out["completed_levels"].size() >= 8:
			out["unlocked_boosters"]["hammer"] = true
			if int(out["boosters"].get("hammer", 0)) == 0:
				out["boosters"]["hammer"] = 1

	if raw.get("tutorials_seen") is Dictionary:
		out["tutorials_seen"] = (raw["tutorials_seen"] as Dictionary).duplicate(true)

	if raw.get("unlocked_themes") is Array:
		var themes: Array = []
		for t in raw["unlocked_themes"]:
			var ts: String = ThemeCatalog.migrate_theme_id(str(t))
			if ts != "" and not themes.has(ts):
				themes.append(ts)
		if not themes.has(ThemeCatalog.DEFAULT_THEME_ID):
			themes.insert(0, ThemeCatalog.DEFAULT_THEME_ID)
		out["unlocked_themes"] = themes

	var seen_raw: Variant = raw.get("seen_theme_unlocks", null)
	if seen_raw is Array:
		var seen_arr: Array = []
		for st_item in (seen_raw as Array):
			var smig: String = ThemeCatalog.migrate_theme_id(str(st_item))
			if smig != "" and not seen_arr.has(smig):
				seen_arr.append(smig)
		if not seen_arr.has(ThemeCatalog.DEFAULT_THEME_ID):
			seen_arr.insert(0, ThemeCatalog.DEFAULT_THEME_ID)
		out["seen_theme_unlocks"] = seen_arr
	else:
		# Avoid re-notifying themes already earned in prior versions
		out["seen_theme_unlocks"] = (out["unlocked_themes"] as Array).duplicate()

	var sel_raw := str(raw.get("selected_theme", ThemeCatalog.DEFAULT_THEME_ID))
	out["selected_theme"] = ThemeCatalog.migrate_theme_id(sel_raw)
	if not (out["unlocked_themes"] as Array).has(out["selected_theme"]):
		out["selected_theme"] = ThemeCatalog.DEFAULT_THEME_ID

	if raw.get("discovered_categories") is Array:
		out["discovered_categories"] = (raw["discovered_categories"] as Array).duplicate()

	if raw.get("rescue_stats") is Dictionary:
		var rs: Dictionary = raw["rescue_stats"]
		var by_sp := {}
		if rs.get("by_species") is Dictionary:
			for k in (rs["by_species"] as Dictionary).keys():
				by_sp[str(k)] = maxi(int((rs["by_species"] as Dictionary)[k]), 0)
		var rew_lvls := {}
		if rs.get("rewarded_levels") is Dictionary:
			for lk in (rs["rewarded_levels"] as Dictionary).keys():
				if bool((rs["rewarded_levels"] as Dictionary)[lk]):
					rew_lvls[str(lk)] = true
		out["rescue_stats"] = {
			"total_rescued": maxi(int(rs.get("total_rescued", 0)), 0),
			"by_species": by_sp,
			"rewarded_levels": rew_lvls,
		}

	out["last_daily_spin_unix"] = maxi(int(raw.get("last_daily_spin_unix", 0)), 0)

	if raw.get("in_progress_board") is Dictionary:
		out["in_progress_board"] = (raw["in_progress_board"] as Dictionary).duplicate(true)

	if raw.get("settings") is Dictionary:
		var s: Dictionary = raw["settings"]
		out["settings"]["music"] = bool(s.get("music", true))
		out["settings"]["sfx"] = bool(s.get("sfx", true))
		out["settings"]["haptics"] = bool(s.get("haptics", true))
		out["settings"]["language"] = Localization.normalize_language_name(str(s.get("language", "English")))
		out["settings"]["tap_assist"] = bool(s.get("tap_assist", false))

	var ms_seen := {ThemeCatalog.DEFAULT_THEME_ID: true}
	for st_id in (out["seen_theme_unlocks"] as Array):
		ms_seen[str(st_id)] = true
	if raw.get("map_state") is Dictionary:
		var ms: Dictionary = raw["map_state"]
		var cl_tr := {}
		if ms.get("claimed_treasures") is Dictionary:
			for tk in (ms["claimed_treasures"] as Dictionary).keys():
				if bool((ms["claimed_treasures"] as Dictionary)[tk]):
					cl_tr[str(tk)] = true
		if ms.get("seen_territory_unlocks") is Dictionary:
			for uk in (ms["seen_territory_unlocks"] as Dictionary).keys():
				if bool((ms["seen_territory_unlocks"] as Dictionary)[uk]):
					ms_seen[ThemeCatalog.migrate_theme_id(str(uk))] = true
		var kf := str(ms.get("last_kingdom_filter", "all"))
		if not (kf in ["all", "ocean", "fire", "ice", "heaven"]):
			kf = "all"
		var pend := {}
		if ms.get("pending_celebration") is Dictionary:
			var pc: Dictionary = ms["pending_celebration"]
			if int(pc.get("level_num", 0)) >= 1:
				pend = pc.duplicate(true)
		out["map_state"] = {
			"claimed_treasures": cl_tr,
			"seen_territory_unlocks": ms_seen,
			"last_scroll_level": clampi(int(ms.get("last_scroll_level", int(out["current_level_index"]) + 1)), 1, MapCatalog.TOTAL_CAMPAIGN_LEVELS),
			"last_kingdom_filter": kf,
			"pending_celebration": pend,
		}
	else:
		out["map_state"] = {
			"claimed_treasures": {},
			"seen_territory_unlocks": ms_seen,
			"last_scroll_level": clampi(int(out["current_level_index"]) + 1, 1, MapCatalog.TOTAL_CAMPAIGN_LEVELS),
			"last_kingdom_filter": "all",
			"pending_celebration": {},
		}
	var uid: String = str(raw.get("user_id", "COH-10042"))
	out["user_id"] = uid if uid != "" else "COH-10042"
	return out
