class_name SaveService
extends Node

## Atomic, versioned JSON persistence (SAVE_VERSION = 2) with rolling backup,
## corruption fallback, v1 -> v2 migration, and initial Ark roster derivation.

const SAVE_VERSION := 2
const DEFAULT_SAVE_PATH := "user://word_ark_save.json"
const BOOSTER_KEYS := ["link", "lightbulb", "compass", "hammer"]
const VOYAGE_RANKS := [
	{"stars": 5000, "title": "Ark Keeper"},
	{"stars": 3000, "title": "Admiral"},
	{"stars": 1500, "title": "Captain"},
	{"stars": 700, "title": "First Mate"},
	{"stars": 250, "title": "Navigator"},
	{"stars": 60, "title": "Sailor"},
	{"stars": 0, "title": "Deckhand"},
]

var save_path: String = DEFAULT_SAVE_PATH


static func normalize_player_id(raw_id: String) -> String:
	return BrandConfig.format_player_id(raw_id)


static func compute_voyage_rank(total_stars: int) -> String:
	for entry in VOYAGE_RANKS:
		if total_stars >= int(entry["stars"]):
			return str(entry["title"])
	return "Deckhand"


static func derive_roster_from_completed(completed_levels: Dictionary) -> Array[String]:
	var roster: Array[String] = []
	if completed_levels.is_empty():
		return roster
	for terr in MapCatalog.get_chronological_territories():
		var start_lvl := int(terr.get("start_level", 1))
		if bool(completed_levels.get(str(start_lvl), false)):
			var mid := str(terr.get("mascot_id", ""))
			if mid != "" and not roster.has(mid):
				roster.append(mid)
	return roster


static func default_data(now_unix: int = 0) -> Dictionary:
	var cfg := EconomyService.get_config()
	var init_b := cfg.new_install_boosters
	return {
		"version": SAVE_VERSION,
		"current_level_index": 0,
		"highest_unlocked_index": 0,
		"completed_levels": {},
		"level_stars": {},
		"coins": cfg.new_install_coins,
		"hearts": cfg.hearts_max,
		"last_heart_refill_unix": now_unix,
		"boosters": {
			"link": init_b,
			"lightbulb": init_b,
			"compass": init_b,
			"hammer": init_b,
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
			"name_it_enabled": true,
		},
		"last_daily_spin_unix": 0,
		"last_daily_spin_date": "",
		"user_id": BrandConfig.format_player_id(),
		# Save v2 Ark & progression fields
		"roster": [],
		"companion": "",
		"rescue_log": {
			"total_rescued": 0,
			"by_species": {},
			"by_realm": {"ocean": 0, "fire": 0, "ice": 0, "heaven": 0},
			"friends_joined": [],
		},
		"voyage_rank": "Deckhand",
		"combo_stats": {
			"best_combo": 0,
			"total_combo_coins": 0,
			"longest_win_streak": 0,
		},
		"fair_winds": {
			"streak": 0,
			"best_streak": 0,
		},
		"daily": {
			"last_date": "",
			"streak": 0,
			"shields": 0,
		},
		"festival": {
			"week_id": "",
			"progress": [],
			"completed_weeks": [],
		},
		"journal": {
			"cards": [],
		},
		"achievements": {},
		"notification_prefs": {
			"enabled": false,
			"daily_time": "19:00",
			"hearts_full": true,
			"prompt_shown": false,
		},
		"accessibility_prefs": {
			"easy_read": false,
			"text_scale": 100,
			"colorblind_patterns": false,
			"reduce_motion": "system",
			"name_it_bonus": true,
		},
		"onboarding_done": false,
		"returning_sheet_seen": false,
		"second_wind_date": "",
		"welcome_gift_given": true,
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


func _discover_legacy_v1_path() -> String:
	var da := DirAccess.open("user://")
	if da == null:
		return ""
	da.list_dir_begin()
	var candidates := PackedStringArray()
	while true:
		var item := da.get_next()
		if item == "":
			break
		if da.current_is_dir():
			continue
		if item.ends_with("_save.json") and item != DEFAULT_SAVE_PATH.get_file():
			candidates.append("user://" + item)
	da.list_dir_end()
	candidates.sort()
	for cand in candidates:
		var raw := FileAccess.get_file_as_string(cand)
		var json := JSON.new()
		if json.parse(raw) == OK and json.data is Dictionary:
			var d: Dictionary = json.data
			if int(d.get("version", 0)) == 1 and d.has("completed_levels") and d.has("current_level_index"):
				return cand
	return ""


func load_save(path: String = "", now_unix: int = 0) -> Dictionary:
	var explicit := path != ""
	var target: String = path if explicit else save_path
	var candidates: Array[String] = [target, target + ".bak"]
	if not explicit and not FileAccess.file_exists(target) and not FileAccess.file_exists(target + ".bak"):
		var legacy_path := _discover_legacy_v1_path()
		if legacy_path != "":
			candidates = [legacy_path, legacy_path + ".bak"]

	for candidate in candidates:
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
	var src_version: int = int(raw.get("version", 1))
	var is_v1_mig: bool = src_version <= 1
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
				sanitized_stars[skey] = 1
	out["level_stars"] = sanitized_stars

	var total_stars := 0
	for sk_star in sanitized_stars.keys():
		total_stars += clampi(int(sanitized_stars[sk_star]), 1, 3)

	out["coins"] = maxi(int(raw.get("coins", EconomyService.get_config().new_install_coins)), 0)
	out["hearts"] = clampi(int(raw.get("hearts", HeartRules.DEFAULT_MAX_HEARTS)), 0, HeartRules.DEFAULT_MAX_HEARTS)
	out["last_heart_refill_unix"] = int(raw.get("last_heart_refill_unix", now_unix))

	var raw_boosters: Variant = raw.get("boosters", {})
	if raw_boosters is Dictionary:
		for k: String in BOOSTER_KEYS:
			out["boosters"][k] = maxi(int((raw_boosters as Dictionary).get(k, 0)), 0)

	var raw_unlocked: Variant = raw.get("unlocked_boosters", {})
	if raw_unlocked is Dictionary:
		for k: String in BOOSTER_KEYS:
			out["unlocked_boosters"][k] = bool((raw_unlocked as Dictionary).get(k, false))
		if not (raw_unlocked as Dictionary).has("hammer") and (out["completed_levels"] as Dictionary).size() >= 8:
			out["unlocked_boosters"]["hammer"] = true
			if int((out["boosters"] as Dictionary).get("hammer", 0)) == 0:
				out["boosters"]["hammer"] = 1

	# One-time v1 -> v2 welcome gift (+1 of each booster)
	var already_gifted := bool(raw.get("welcome_gift_given", not is_v1_mig))
	if is_v1_mig and not already_gifted:
		var gift_amt := EconomyService.get_config().migrated_welcome_boosters
		for k: String in BOOSTER_KEYS:
			out["boosters"][k] = int((out["boosters"] as Dictionary).get(k, 0)) + gift_amt
	out["welcome_gift_given"] = true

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
	out["last_daily_spin_date"] = str(raw.get("last_daily_spin_date", ""))

	if raw.get("in_progress_board") is Dictionary:
		out["in_progress_board"] = (raw["in_progress_board"] as Dictionary).duplicate(true)

	if raw.get("settings") is Dictionary:
		var s: Dictionary = raw["settings"]
		out["settings"]["music"] = bool(s.get("music", true))
		out["settings"]["sfx"] = bool(s.get("sfx", true))
		out["settings"]["haptics"] = bool(s.get("haptics", true))
		out["settings"]["language"] = Localization.normalize_language_name(str(s.get("language", "English")))
		out["settings"]["tap_assist"] = bool(s.get("tap_assist", false))
		out["settings"]["name_it_enabled"] = bool(s.get("name_it_enabled", true))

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

	out["user_id"] = normalize_player_id(str(raw.get("user_id", "")))

	# Sanitize / derive v2 fields
	var derived_roster := derive_roster_from_completed(out["completed_levels"] as Dictionary)
	var final_roster: Array[String] = []
	if raw.get("roster") is Array:
		for r_id in raw["roster"]:
			var r_str := str(r_id)
			if r_str != "" and not final_roster.has(r_str):
				final_roster.append(r_str)
	for d_id in derived_roster:
		if not final_roster.has(d_id):
			final_roster.append(d_id)
	out["roster"] = final_roster

	var raw_comp := str(raw.get("companion", ""))
	if raw_comp != "" and final_roster.has(raw_comp):
		out["companion"] = raw_comp
	elif not final_roster.is_empty():
		out["companion"] = final_roster[0]
	else:
		out["companion"] = ""

	var r_log: Dictionary = (out["rescue_log"] as Dictionary).duplicate(true)
	if raw.get("rescue_log") is Dictionary:
		var src_rl: Dictionary = raw["rescue_log"]
		r_log["total_rescued"] = maxi(int(src_rl.get("total_rescued", 0)), 0)
		if src_rl.get("by_species") is Dictionary:
			r_log["by_species"] = (src_rl["by_species"] as Dictionary).duplicate(true)
		if src_rl.get("by_realm") is Dictionary:
			for realm_k in ["ocean", "fire", "ice", "heaven"]:
				r_log["by_realm"][realm_k] = maxi(int((src_rl["by_realm"] as Dictionary).get(realm_k, 0)), 0)
		if src_rl.get("friends_joined") is Array:
			r_log["friends_joined"] = (src_rl["friends_joined"] as Array).duplicate()
	else:
		var rstats: Dictionary = out["rescue_stats"]
		r_log["total_rescued"] = int(rstats.get("total_rescued", 0))
		r_log["by_species"] = (rstats.get("by_species", {}) as Dictionary).duplicate(true)
	for m_id in final_roster:
		if not (r_log["friends_joined"] as Array).has(m_id):
			(r_log["friends_joined"] as Array).append(m_id)
	out["rescue_log"] = r_log

	out["voyage_rank"] = compute_voyage_rank(total_stars)

	if raw.get("combo_stats") is Dictionary:
		var cs: Dictionary = raw["combo_stats"]
		out["combo_stats"]["best_combo"] = maxi(int(cs.get("best_combo", 0)), 0)
		out["combo_stats"]["total_combo_coins"] = maxi(int(cs.get("total_combo_coins", 0)), 0)
		out["combo_stats"]["longest_win_streak"] = maxi(int(cs.get("longest_win_streak", 0)), 0)

	if raw.get("fair_winds") is Dictionary:
		var fw: Dictionary = raw["fair_winds"]
		out["fair_winds"]["streak"] = maxi(int(fw.get("streak", 0)), 0)
		out["fair_winds"]["best_streak"] = maxi(int(fw.get("best_streak", 0)), 0)

	if raw.get("daily") is Dictionary:
		var dy: Dictionary = raw["daily"]
		out["daily"]["last_date"] = str(dy.get("last_date", ""))
		out["daily"]["streak"] = maxi(int(dy.get("streak", 0)), 0)
		out["daily"]["shields"] = clampi(int(dy.get("shields", 0)), 0, 2)

	if raw.get("festival") is Dictionary:
		var fs: Dictionary = raw["festival"]
		out["festival"]["week_id"] = str(fs.get("week_id", ""))
		if fs.get("progress") is Array:
			out["festival"]["progress"] = (fs["progress"] as Array).duplicate()
		if fs.get("completed_weeks") is Array:
			out["festival"]["completed_weeks"] = (fs["completed_weeks"] as Array).duplicate()

	if raw.get("journal") is Dictionary:
		var jr: Dictionary = raw["journal"]
		if jr.get("cards") is Array:
			out["journal"]["cards"] = (jr["cards"] as Array).duplicate(true)
	elif not (out["discovered_categories"] as Array).is_empty():
		var migrated_cards: Array = []
		for cat_name in (out["discovered_categories"] as Array):
			migrated_cards.append({"title": str(cat_name)})
		out["journal"]["cards"] = migrated_cards

	if raw.get("achievements") is Dictionary:
		out["achievements"] = (raw["achievements"] as Dictionary).duplicate(true)

	if raw.get("notification_prefs") is Dictionary:
		var np: Dictionary = raw["notification_prefs"]
		out["notification_prefs"]["enabled"] = bool(np.get("enabled", false))
		out["notification_prefs"]["daily_time"] = str(np.get("daily_time", "19:00"))
		out["notification_prefs"]["hearts_full"] = bool(np.get("hearts_full", true))
		out["notification_prefs"]["prompt_shown"] = bool(np.get("prompt_shown", false))

	if raw.get("accessibility_prefs") is Dictionary:
		var ap: Dictionary = raw["accessibility_prefs"]
		out["accessibility_prefs"]["easy_read"] = bool(ap.get("easy_read", false))
		var t_scale := int(ap.get("text_scale", 100))
		out["accessibility_prefs"]["text_scale"] = t_scale if t_scale in [100, 115, 130] else 100
		out["accessibility_prefs"]["colorblind_patterns"] = bool(ap.get("colorblind_patterns", false))
		var rm := str(ap.get("reduce_motion", "system"))
		out["accessibility_prefs"]["reduce_motion"] = rm if rm in ["system", "on", "off"] else "system"
		out["accessibility_prefs"]["name_it_bonus"] = bool(ap.get("name_it_bonus", true))

	var has_progress := int(out["current_level_index"]) > 0 or not (out["completed_levels"] as Dictionary).is_empty()
	if raw.has("onboarding_done"):
		out["onboarding_done"] = bool(raw.get("onboarding_done", false))
	else:
		out["onboarding_done"] = has_progress

	out["returning_sheet_seen"] = bool(raw.get("returning_sheet_seen", false))
	out["second_wind_date"] = str(raw.get("second_wind_date", ""))
	return out
