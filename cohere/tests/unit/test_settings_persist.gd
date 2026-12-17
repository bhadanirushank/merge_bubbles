extends RefCounted

## Phase 3 unit test (AC-3.5): Verify Settings toggles persist via SaveService
## and apply immediately across Audio, Haptics, Language, and AccessibilityService.

const SETTINGS_SHEET_SCENE := "res://ark/ui/screens/settings/settings_sheet.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SETTINGS_PERSIST_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(SETTINGS_SHEET_SCENE):
		_chk(false, "SettingsSheet scene exists at %s" % SETTINGS_SHEET_SCENE)
		return {"passed": _passed, "failed": _failed}

	var sm := tree.root.get_node_or_null("/root/SaveManager")
	var gm := tree.root.get_node_or_null("/root/GameManager")
	var acc := tree.root.get_node_or_null("/root/AccessibilityService")
	var mk := tree.root.get_node_or_null("/root/MotionKit")
	_chk(sm != null and gm != null and acc != null and mk != null, "Required autoloads exist")
	if sm == null or gm == null or acc == null or mk == null:
		return {"passed": _passed, "failed": _failed}

	var test_path := "user://test_settings_persist_save.json"
	sm.set("save_path", test_path)
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	gm.set("state", save_cls.call("default_data", 100000))
	gm.call("emit_all")
	acc.call("load_from_game_manager")

	var packed := load(SETTINGS_SHEET_SCENE) as PackedScene
	_chk(packed != null, "SettingsSheet loads cleanly")
	if packed == null:
		return {"passed": _passed, "failed": _failed}

	var sheet := packed.instantiate() as Control
	tree.root.add_child(sheet)
	await tree.process_frame

	# Toggle settings through SettingsSheet API
	sheet.call("set_sfx_enabled", false)
	sheet.call("set_music_enabled", false)
	sheet.call("set_haptics_enabled", false)
	sheet.call("set_language_name", "Deutsch")
	sheet.call("set_easy_read_enabled", true)
	sheet.call("set_text_scale_pct", 130)
	sheet.call("set_colorblind_enabled", true)
	sheet.call("set_reduce_motion_mode", "on")

	# Immediate application checks
	_chk(not bool(gm.call("get_setting", "sfx", true)), "SFX applied immediately")
	_chk(not bool(gm.call("get_setting", "music", true)), "Music applied immediately")
	_chk(not bool(gm.call("get_setting", "haptics", true)), "Haptics applied immediately")
	_chk(str(gm.call("get_setting", "language", "English")) == "Deutsch", "Language saved as Deutsch")
	_chk(TranslationServer.get_locale().begins_with("de"), "TranslationServer switched to de")
	_chk(bool(acc.call("is_easy_read_available")) == bool(acc.get("easy_read")), "Easy-Read applied immediately")
	_chk(int(acc.get("text_scale")) == 130, "Text scale 130 applied immediately")
	_chk(bool(acc.get("colorblind_patterns")), "Colorblind patterns applied immediately")
	_chk(bool(mk.call("is_reduce_motion")), "Reduce Motion applied immediately to MotionKit")

	sheet.queue_free()
	await tree.process_frame

	# Reload from disk via SaveService / GameManager to verify persistence
	var save_svc := SaveService.new()
	var loaded := save_svc.load_save(test_path, 100005)
	_chk(not bool((loaded.get("settings", {}) as Dictionary).get("sfx", true)), "SFX persisted on disk")
	_chk(not bool((loaded.get("settings", {}) as Dictionary).get("music", true)), "Music persisted on disk")
	_chk(not bool((loaded.get("settings", {}) as Dictionary).get("haptics", true)), "Haptics persisted on disk")
	_chk(str((loaded.get("settings", {}) as Dictionary).get("language", "")) == "Deutsch", "Language persisted on disk")

	var acc_disk: Dictionary = loaded.get("accessibility_prefs", {})
	_chk(bool(acc_disk.get("easy_read", false)) == bool(acc.call("is_easy_read_available")), "Easy-Read persisted on disk")
	_chk(int(acc_disk.get("text_scale", 100)) == 130, "Text scale 130 persisted on disk")
	_chk(bool(acc_disk.get("colorblind_patterns", false)), "Colorblind patterns persisted on disk")
	_chk(str(acc_disk.get("reduce_motion", "")) == "on", "Reduce Motion persisted on disk")

	# Reset defaults cleanly so subsequent suites are unaffected
	gm.call("set_setting", "sfx", true)
	gm.call("set_setting", "music", true)
	gm.call("set_setting", "haptics", true)
	gm.call("set_setting", "language", "English")
	acc.call("set_easy_read", false)
	acc.call("set_text_scale", 100)
	acc.call("set_colorblind_patterns", false)
	acc.call("set_reduce_motion_mode", "system")

	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if FileAccess.file_exists(test_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + ".bak"))

	return {"passed": _passed, "failed": _failed}
