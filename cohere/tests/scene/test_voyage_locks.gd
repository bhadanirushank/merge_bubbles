extends RefCounted

## Phase 5 scene test (AC-5.4): Tapping a locked realm, locked territory, or
## locked level cell displays the unlock requirement and never launches gameplay.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const SAVE_PATH := "user://test_voyage_locks_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("VOYAGE_LOCKS_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	var router := tree.root.get_node_or_null("/root/SceneRouter")
	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	_chk(router != null and gm != null and sm != null, "Required autoloads available")
	if router == null or gm == null or sm == null:
		return {"passed": _passed, "failed": _failed}

	sm.set("save_path", SAVE_PATH)
	var st: Dictionary = SaveService.default_data(100000)
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["current_level_index"] = 0
	st["highest_unlocked_index"] = 0 # Only Level 1 unlocked
	gm.set("state", st)
	gm.call("emit_all")

	router.call("replace", SHELL_SCENE, {"tab": 1}, "none")
	await tree.process_frame
	await tree.process_frame

	var shell: Node = router.call("get_active_screen")
	var voyage_tab := shell.get_node_or_null("ShellSafeArea/ShellVBox/ContentHost").get_child(1)
	_chk(voyage_tab != null and voyage_tab.has_method("tap_realm_card"), "VoyageTab supports Phase 5 tap_realm_card API")
	if voyage_tab == null or not voyage_tab.has_method("tap_realm_card"):
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	# 1) Tap locked Realm card ("fire" unlocks at Level 11)
	voyage_tab.call("tap_realm_card", "fire")
	await tree.process_frame
	var notice_realm := str(voyage_tab.call("get_last_lock_notice"))
	_chk(notice_realm.find("11") >= 0, "Locked Fire realm shows Level 11 requirement (got '%s')" % notice_realm)
	_chk(str(router.call("get_active_path")) == SHELL_SCENE, "Locked realm tap stays on ArkShell")
	_chk(int(router.call("get_sheet_count")) == 0, "Locked realm tap opens no sheet")

	# 2) Tap locked Territory card ("fire_ember_valley" unlocks at Level 11)
	voyage_tab.call("tap_territory_card", "fire_ember_valley")
	await tree.process_frame
	var notice_terr := str(voyage_tab.call("get_last_lock_notice"))
	_chk(notice_terr.find("11") >= 0, "Locked territory shows Level 11 requirement (got '%s')" % notice_terr)
	_chk(int(router.call("get_sheet_count")) == 0, "Locked territory opens no grid sheet")

	# 3) Open unlocked ocean_coral_lagoon and tap locked Level 5 cell
	voyage_tab.call("tap_territory_card", "ocean_coral_lagoon")
	await tree.process_frame
	await tree.process_frame
	var sheets_1: Array = router.get("_sheets") if router.get("_sheets") is Array else []
	var grid_sheet: Control = sheets_1[sheets_1.size() - 1] if not sheets_1.is_empty() else null
	_chk(grid_sheet != null and grid_sheet.has_method("tap_level"), "Unlocked ocean_coral_lagoon opens LevelGridSheet")
	if grid_sheet != null and grid_sheet.has_method("tap_level"):
		grid_sheet.call("tap_level", 5)
		await tree.process_frame
		_chk(int(router.call("get_sheet_count")) == 1, "Locked Level 5 tap does not open LevelPreviewSheet")
		_chk(str(router.call("get_active_path")) == SHELL_SCENE, "Locked Level 5 tap never launches gameplay")
		var notice_cell := str(grid_sheet.call("get_last_lock_notice"))
		_chk(notice_cell.find("5") >= 0, "Locked cell notice mentions Level 5 (got '%s')" % notice_cell)

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
