extends RefCounted

## Phase 5 scene test (AC-5.3): Tapping a playable level cell opens
## LevelPreviewSheet and tapping Play launches that exact level via SceneRouter.
## Also verifies "Jump to current" scrolls to the player's current realm & territory.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const SAVE_PATH := "user://test_voyage_launch_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("VOYAGE_LAUNCH_FAIL: %s" % msg)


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
	st["hearts"] = 5
	st["current_level_index"] = 14 # Level 15 -> fire_ember_valley
	st["highest_unlocked_index"] = 14
	for i in range(1, 15):
		st["completed_levels"][str(i)] = true
		st["level_stars"][str(i)] = 3
	gm.set("state", st)
	gm.call("emit_all")

	router.call("replace", SHELL_SCENE, {"tab": 1}, "none")
	await tree.process_frame
	await tree.process_frame

	var shell: Node = router.call("get_active_screen")
	_chk(shell != null and str(shell.scene_file_path) == SHELL_SCENE, "ArkShell opens on Voyage tab")
	if shell == null:
		return {"passed": _passed, "failed": _failed}

	var voyage_tab := shell.get_node_or_null("ShellSafeArea/ShellVBox/ContentHost").get_child(1)
	_chk(voyage_tab != null and voyage_tab.has_method("select_realm"), "VoyageTab node supports Phase 5 select_realm API")
	if voyage_tab == null or not voyage_tab.has_method("select_realm"):
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	# Test Jump to current selects Fire realm (Level 15 lives in fire_ember_valley)
	voyage_tab.call("select_realm", "ocean")
	await tree.process_frame
	var jump_btn := voyage_tab.find_child("VoyageJumpCurrentButton", true, false) as BaseButton
	_chk(jump_btn != null, "VoyageJumpCurrentButton exists")
	if jump_btn != null:
		jump_btn.emit_signal("pressed")
		await tree.process_frame
		_chk(str(voyage_tab.call("get_selected_realm")) == "fire", "Jump to current focuses Fire realm for Level 15")

	# Open ocean_coral_lagoon grid sheet, tap playable Level 4 cell -> opens preview -> Play
	voyage_tab.call("open_territory_grid", "ocean_coral_lagoon")
	await tree.process_frame
	await tree.process_frame

	var sheets_1: Array = router.get("_sheets") if router.get("_sheets") is Array else []
	var grid_sheet: Control = sheets_1[sheets_1.size() - 1] if not sheets_1.is_empty() else null
	_chk(grid_sheet != null and grid_sheet.has_method("get_cell_for_level"), "LevelGridSheet opened on SceneRouter")
	if grid_sheet != null and grid_sheet.has_method("get_cell_for_level"):
		grid_sheet.call("tap_level", 4)
		await tree.process_frame
		await tree.process_frame
		var sheets_2: Array = router.get("_sheets") if router.get("_sheets") is Array else []
		var preview_sheet: Control = sheets_2[sheets_2.size() - 1] if not sheets_2.is_empty() else null
		_chk(preview_sheet != null and preview_sheet.has_method("get_preview_data"), "LevelPreviewSheet opened on tapping Level 4")
		if preview_sheet != null:
			var pdata: Dictionary = preview_sheet.call("get_preview_data")
			_chk(int(pdata.get("level_num", 0)) == 4, "LevelPreviewSheet shows Level 4")
			var play_btn := preview_sheet.find_child("PreviewPlayButton", true, false) as BaseButton
			_chk(play_btn != null, "PreviewPlayButton exists")
			if play_btn != null:
				play_btn.emit_signal("pressed")
				var active_scr: Node = null
				for _f in 180:
					if str(router.call("get_active_path")) == "res://scenes/main.tscn":
						active_scr = router.call("get_active_screen")
						break
					await tree.process_frame
				_chk(str(router.call("get_active_path")) == "res://scenes/main.tscn", "Play launches main.tscn gameplay scene")
				if active_scr != null:
					_chk(int(active_scr.get("_router_level_index")) == 3, "Launched exact level index 3 (Level 4)")

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
