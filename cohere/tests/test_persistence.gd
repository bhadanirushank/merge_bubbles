extends SceneTree

## Verifies SaveManager atomic writes, backup corruption recovery,
## HeartRules time-based refill, and DailySpinRules deterministic selection.

const TEST_SAVE := "user://test_cohere_save.json"

var passed := 0
var failed := 0


func _initialize() -> void:
	var tests: Array[String] = [
		"test_atomic_save_and_corruption_fallback",
		"test_heart_refill_timer_and_uninitialized_guard",
		"test_daily_spin_deterministic_and_cooldown",
		"test_legacy_theme_migration_preserves_progress",
	]
	for t in tests:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s" % t)
	_cleanup()
	print("PERSIST_TESTS passed=%d failed=%d" % [passed, failed])
	if failed == 0:
		print("PERSIST_OK")
	quit(1 if failed > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: %s" % msg)


func test_atomic_save_and_corruption_fallback() -> bool:
	var script_res := load("res://scripts/services/save_manager.gd") as GDScript
	var saver: Node = script_res.new()
	var first: Dictionary = script_res.call("default_data", 1000)
	first["coins"] = 2222
	first["current_level_index"] = 4
	_check(saver.call("save_atomic", first, TEST_SAVE) == OK, "first atomic save should return OK")

	var second: Dictionary = first.duplicate(true)
	second["coins"] = 3333
	_check(saver.call("save_atomic", second, TEST_SAVE) == OK, "second atomic save should rotate .bak")

	var loaded: Dictionary = saver.call("load_save", TEST_SAVE, 1000)
	_check(int(loaded["coins"]) == 3333, "loaded save should read latest coins=3333")
	_check(int(loaded["current_level_index"]) == 4, "loaded save should preserve level index=4")

	# Corrupt primary file to simulate crash mid-write -> must fall back to .bak (2222)
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"coins\": ")
	f.close()
	var recovered: Dictionary = saver.call("load_save", TEST_SAVE, 1000)
	_check(int(recovered["coins"]) == 2222, "corrupt primary must recover from .bak (2222)")
	saver.free()
	return true


func test_heart_refill_timer_and_uninitialized_guard() -> bool:
	var uninit := {"initialized": false, "hearts": 0, "max_hearts": 5, "refill_seconds": 1800, "last_refill_unix": 0}
	var no_op: Dictionary = HeartRules.refill_full(uninit, 5000)
	_check(int(no_op["hearts"]) == 0, "refill before init must be a no-op")

	var hs: Dictionary = HeartRules.init_with_data(5, 1000, 1000)
	hs = HeartRules.spend_heart(hs, 1000)
	_check(int(hs["hearts"]) == 4, "spending 1 heart drops 5 -> 4")
	_check(HeartRules.seconds_until_next(hs, 1600) == 1200, "after 600s, 1200s remain until refill")
	hs = HeartRules.sync_time(hs, 2800) # +1800s elapsed
	_check(int(hs["hearts"]) == 5, "after 1800s, heart refills back to 5")
	return true


func test_daily_spin_deterministic_and_cooldown() -> bool:
	var table: Array[Dictionary] = DailySpinRules.default_table()
	_check(DailySpinRules.is_configuration_valid(table), "spin table should be valid")
	var a: int = DailySpinRules.select_weighted_index(table, 424242)
	var b: int = DailySpinRules.select_weighted_index(table, 424242)
	_check(a >= 0 and a < table.size() and a == b, "same seed must select same weighted reward index")
	_check(DailySpinRules.is_spin_available(0, 1000), "first spin must be available")
	_check(not DailySpinRules.is_spin_available(1000, 2000), "spin within 24h cooldown must be blocked")
	_check(DailySpinRules.is_spin_available(1000, 1000 + 86400), "spin after 24h cooldown must be available")
	return true


func test_legacy_theme_migration_preserves_progress() -> bool:
	var script_res := load("res://scripts/services/save_manager.gd") as GDScript
	var raw := {
		"version": 1,
		"current_level_index": 24,
		"unlocked_themes": ["space", "cloudy_blue", "violet_sky"],
		"selected_theme": "cloudy_blue",
	}
	var migrated: Dictionary = script_res.call("validate_and_sanitize", raw, 2000)
	var unl: Array = migrated["unlocked_themes"]
	_check(unl.has("ocean_coral_lagoon") and unl.has("ocean_lost_atlantis") and unl.has("ocean_treasure_bay"), "legacy unlocked themes must migrate cleanly to Ocean Kingdom equivalents")
	_check(str(migrated["selected_theme"]) == "ocean_lost_atlantis", "legacy selected theme must migrate cleanly to ocean_lost_atlantis")
	_check(int(migrated["current_level_index"]) == 24, "level progress must be preserved across Ocean Kingdom migration")
	return true


func _cleanup() -> void:
	for p in [TEST_SAVE, TEST_SAVE + ".bak", TEST_SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
