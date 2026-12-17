extends RefCounted

## Phase 1 unit tests (AC-1.2): Verify SaveService v1 -> v2 migration
## across 3 fixtures (new, mid-game, late-game), preserving progress, stars,
## coins, boosters, themes, lives, settings, numeric player ID (WA-),
## welcome gift, and derived initial roster.

const SAVE_SVC_PATH := "res://ark/core/save/save_service.gd"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SAVE_MIGRATION_FAIL: %s" % msg)


func _write_json(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func _cleanup_paths(paths: Array[String]) -> void:
	for p in paths:
		for ext in ["", ".bak", ".tmp"]:
			var full: String = p + str(ext)
			if FileAccess.file_exists(full):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(full))


func run_suite(_tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(SAVE_SVC_PATH):
		_chk(false, "SaveService exists at %s" % SAVE_SVC_PATH)
		return {"passed": _passed, "failed": _failed}

	var svc_cls := load(SAVE_SVC_PATH) as GDScript
	_chk(svc_cls != null, "SaveService loads cleanly")
	if svc_cls == null:
		return {"passed": _passed, "failed": _failed}

	_chk(int(svc_cls.get("SAVE_VERSION")) == 2, "SAVE_VERSION == 2")
	_chk(str(svc_cls.get("DEFAULT_SAVE_PATH")) == "user://word_ark_save.json", "DEFAULT_SAVE_PATH is user://word_ark_save.json")

	var svc: Node = svc_cls.new()
	var tmp_paths: Array[String] = [
		"user://test_mig_new.json",
		"user://test_mig_mid.json",
		"user://test_mig_late.json",
	]

	# Fixture 1: New v1 save (no levels completed yet)
	var fix_new := {
		"version": 1,
		"current_level_index": 0,
		"highest_unlocked_index": 0,
		"completed_levels": {},
		"level_stars": {},
		"coins": 1500,
		"hearts": 5,
		"last_heart_refill_unix": 1000,
		"boosters": {"link": 0, "lightbulb": 0, "compass": 0, "hammer": 0},
		"unlocked_boosters": {"link": false, "lightbulb": false, "compass": false, "hammer": false},
		"unlocked_themes": ["ocean_coral_lagoon"],
		"selected_theme": "ocean_coral_lagoon",
		"settings": {"music": true, "sfx": true, "haptics": true, "language": "English", "tap_assist": false},
		"user_id": "COH-10042",
	}
	_write_json(tmp_paths[0], fix_new)
	var m_new: Dictionary = svc.call("load_save", tmp_paths[0], 2000)
	_chk(int(m_new.get("version", 0)) == 2, "New fixture migrates to version 2")
	_chk(int(m_new.get("coins", 0)) == 1500, "New fixture preserves coins=1500")
	_chk(int(m_new.get("hearts", 0)) == 5, "New fixture preserves hearts=5")
	_chk(str(m_new.get("user_id", "")) == "WA-10042", "New fixture rewrites player ID prefix to WA-10042")
	_chk((m_new.get("roster", []) as Array).is_empty(), "New fixture has empty initial roster")
	_chk(str(m_new.get("companion", "bad")) == "", "New fixture has empty companion")
	_chk(not bool(m_new.get("onboarding_done", true)), "New fixture keeps onboarding_done=false")
	_chk(bool(m_new.get("welcome_gift_given", false)), "New fixture sets welcome_gift_given=true")
	_chk(int((m_new["boosters"] as Dictionary).get("link", 0)) == 1, "New v1 migration grants +1 welcome booster")

	# Fixture 2: Mid-game v1 save (L1..25 complete -> Ocean Coral Lagoon L1 + Fire Ember Valley L11)
	var mid_comp := {}
	var mid_stars := {}
	for i in range(1, 26):
		mid_comp[str(i)] = true
		mid_stars[str(i)] = 3 if i <= 15 else 2
	var fix_mid := {
		"version": 1,
		"current_level_index": 25,
		"highest_unlocked_index": 25,
		"completed_levels": mid_comp,
		"level_stars": mid_stars,
		"coins": 2450,
		"hearts": 3,
		"last_heart_refill_unix": 5000,
		"boosters": {"link": 2, "lightbulb": 1, "compass": 3, "hammer": 1},
		"unlocked_boosters": {"link": true, "lightbulb": true, "compass": true, "hammer": true},
		"unlocked_themes": ["ocean_coral_lagoon", "ocean_lost_atlantis"],
		"selected_theme": "ocean_lost_atlantis",
		"rescue_stats": {"total_rescued": 4, "by_species": {"mascot_ocean_octopus": 2}, "rewarded_levels": {"6": true}},
		"settings": {"music": false, "sfx": true, "haptics": false, "language": "Deutsch", "tap_assist": true},
		"user_id": "COH-55123",
	}
	_write_json(tmp_paths[1], fix_mid)
	var m_mid: Dictionary = svc.call("load_save", tmp_paths[1], 6000)
	_chk(int(m_mid.get("version", 0)) == 2, "Mid fixture migrates to version 2")
	_chk(int(m_mid.get("current_level_index", 0)) == 25, "Mid fixture preserves current_level_index=25")
	_chk((m_mid.get("completed_levels", {}) as Dictionary).size() == 25, "Mid fixture preserves 25 completed levels")
	_chk(int((m_mid.get("level_stars", {}) as Dictionary).get("1", 0)) == 3, "Mid fixture preserves level stars")
	_chk(int(m_mid.get("coins", 0)) == 2450, "Mid fixture preserves coins=2450")
	_chk(int(m_mid.get("hearts", 0)) == 3, "Mid fixture preserves hearts=3")
	_chk(int((m_mid["boosters"] as Dictionary).get("link", 0)) == 3, "Mid fixture adds +1 welcome gift to link (2->3)")
	_chk(int((m_mid["boosters"] as Dictionary).get("compass", 0)) == 4, "Mid fixture adds +1 welcome gift to compass (3->4)")
	_chk(str(m_mid.get("selected_theme", "")) == "ocean_lost_atlantis", "Mid fixture preserves selected_theme")
	_chk(str((m_mid["settings"] as Dictionary).get("language", "")) == "Deutsch", "Mid fixture preserves language=Deutsch")
	_chk(not bool((m_mid["settings"] as Dictionary).get("music", true)), "Mid fixture preserves music=false")
	_chk(str(m_mid.get("user_id", "")) == "WA-55123", "Mid fixture preserves numeric ID as WA-55123")
	var mid_roster: Array = m_mid.get("roster", [])
	_chk(mid_roster.has("mascot_ocean_octopus"), "Mid fixture derives Pip from L1")
	_chk(mid_roster.has("mascot_fire_dragon"), "Mid fixture derives Fire Dragon from L11")
	_chk(str(m_mid.get("companion", "")) == "mascot_ocean_octopus", "Mid fixture assigns default companion Pip")
	_chk(str(m_mid.get("voyage_rank", "")) == "Sailor", "Mid fixture computes Sailor voyage_rank (65 stars)")
	_chk(bool(m_mid.get("onboarding_done", false)), "Mid fixture marks onboarding_done=true")
	_chk(not bool(m_mid.get("returning_sheet_seen", true)), "Mid fixture keeps returning_sheet_seen=false")
	_chk(int((m_mid.get("rescue_log", {}) as Dictionary).get("total_rescued", 0)) == 4, "Mid fixture preserves rescue count in rescue_log")

	for req_key in ["roster", "companion", "rescue_log", "voyage_rank", "combo_stats", "fair_winds", "daily", "festival", "journal", "achievements", "notification_prefs", "accessibility_prefs", "onboarding_done", "returning_sheet_seen", "second_wind_date", "welcome_gift_given"]:
		_chk(m_mid.has(req_key), "Save v2 contains required field '%s'" % req_key)

	# Fixture 3: Late-game v1 save (L1..500 complete, ~1500 stars)
	var late_comp := {}
	var late_stars := {}
	for i in range(1, 501):
		late_comp[str(i)] = true
		late_stars[str(i)] = 3
	var fix_late := {
		"version": 1,
		"current_level_index": 500,
		"highest_unlocked_index": 500,
		"completed_levels": late_comp,
		"level_stars": late_stars,
		"coins": 9800,
		"hearts": 5,
		"boosters": {"link": 5, "lightbulb": 4, "compass": 6, "hammer": 3},
		"unlocked_boosters": {"link": true, "lightbulb": true, "compass": true, "hammer": true},
		"unlocked_themes": ["ocean_coral_lagoon", "fire_ember_valley", "ice_frost_valley", "heaven_cloud_garden"],
		"selected_theme": "heaven_cloud_garden",
		"settings": {"music": true, "sfx": false, "haptics": true, "language": "English", "tap_assist": false},
		"user_id": "COH-99887",
		"welcome_gift_given": true,
	}
	_write_json(tmp_paths[2], fix_late)
	var m_late: Dictionary = svc.call("load_save", tmp_paths[2], 9000)
	_chk(str(m_late.get("user_id", "")) == "WA-99887", "Late fixture preserves numeric ID as WA-99887")
	_chk(int(m_late.get("coins", 0)) == 9800, "Late fixture preserves coins=9800")
	_chk(int((m_late["boosters"] as Dictionary).get("link", 0)) == 5, "Late fixture does not double-grant welcome gift")
	_chk((m_late.get("roster", []) as Array).size() >= 10, "Late fixture derives >= 10 territory mascots for L1..500")
	_chk(str(m_late.get("voyage_rank", "")) == "Captain", "Late fixture computes Captain voyage_rank (1500 stars)")

	# Idempotency check
	var m_late_twice: Dictionary = svc_cls.call("validate_and_sanitize", m_late, 9000)
	_chk(m_late_twice.get("roster", []) == m_late.get("roster", []), "v2 re-sanitization is idempotent on roster")

	svc.free()
	_cleanup_paths(tmp_paths)
	return {"passed": _passed, "failed": _failed}
