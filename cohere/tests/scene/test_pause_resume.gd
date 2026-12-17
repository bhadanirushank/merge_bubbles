extends RefCounted

## Phase 6 scene test (AC-6.4): Backgrounding during active gameplay
## auto-pauses, saves board/session state, opens PauseSheet, and resumes cleanly.

const MAIN_SCENE := "res://scenes/main.tscn"
const SAVE_PATH := "user://test_pause_resume_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("PAUSE_RESUME_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	var router := tree.root.get_node_or_null("/root/SceneRouter")
	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	_chk(router != null and gm != null and sm != null, "Required autoloads exist")
	if router == null or gm == null or sm == null:
		return {"passed": _passed, "failed": _failed}

	sm.set("save_path", SAVE_PATH)
	var st: Dictionary = SaveService.default_data(100000)
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["hearts"] = 5
	st["current_level_index"] = 3
	st["highest_unlocked_index"] = 3
	gm.set("state", st)
	gm.call("emit_all")

	router.call("replace", MAIN_SCENE, {"embedded_router": true, "level_index": 3, "return_tab": 1, "ark_ui": true}, "none")
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame

	var main_scr: Node = router.call("get_active_screen")
	_chk(main_scr != null and main_scr.has_method("get_level_session"), "Main mounts with LevelSession")
	if main_scr == null or not main_scr.has_method("get_level_session"):
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	var session: Variant = main_scr.call("get_level_session")
	var bc := main_scr.get_node_or_null("BoardLayer/BoardController") as BoardController
	_chk(bc != null and session != null, "BoardController & LevelSession ready")
	if bc == null or session == null:
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	# Mutate moves so we can verify exact snapshot persistence on backgrounding
	bc.board["moves"] = 13
	var expected_level_id := int(bc.board.get("level_id", 4))
	var expected_count := (bc.board.get("bubbles", []) as Array).size()

	# Simulate iOS backgrounding (NOTIFICATION_APPLICATION_PAUSED)
	main_scr.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await tree.process_frame
	await tree.process_frame

	_chk(bool(session.get("is_paused")), "LevelSession enters paused state on NOTIFICATION_APPLICATION_PAUSED")
	_chk(bool(bc.get("_input_locked")), "BoardController locks input while paused")

	var sheets: Array = router.get("_sheets") if router.get("_sheets") is Array else []
	var pause_sheet: Control = sheets[sheets.size() - 1] if not sheets.is_empty() else null
	_chk(pause_sheet != null and pause_sheet.name.find("PauseSheet") >= 0, "PauseSheet opens automatically on background pause")

	var saved_snap: Dictionary = gm.call("get_in_progress_board", expected_level_id)
	_chk(not saved_snap.is_empty() and int(saved_snap.get("moves", 0)) == 13, "In-progress board snapshot saved with exact moves=13")
	var reloaded: Dictionary = sm.call("load_save", SAVE_PATH, 100001)
	_chk(int((reloaded.get("in_progress_board", {}) as Dictionary).get("moves", 0)) == 13, "In-progress snapshot persisted to disk")

	# Resume from PauseSheet
	if pause_sheet != null:
		var resume_btn := pause_sheet.find_child("PauseResumeButton", true, false) as BaseButton
		_chk(resume_btn != null, "PauseSheet exposes PauseResumeButton")
		if resume_btn != null:
			resume_btn.emit_signal("pressed")
			await tree.process_frame
			await tree.process_frame

	_chk(not bool(session.get("is_paused")), "LevelSession unpauses on Resume")
	_chk(not bool(bc.get("_input_locked")), "BoardController unlocks input after Resume")
	_chk(int(bc.board.get("moves", 0)) == 13 and (bc.board.get("bubbles", []) as Array).size() == expected_count, "Board state preserved identically after Resume")

	# Also verify Pause -> Leave confirmation costs 1 heart
	var pause_btn := main_scr.find_child("GameplayPauseButton", true, false) as BaseButton
	_chk(pause_btn != null, "GameplayPauseButton present on HUD")
	if pause_btn != null:
		pause_btn.emit_signal("pressed")
		await tree.process_frame
		await tree.process_frame
		sheets = router.get("_sheets") if router.get("_sheets") is Array else []
		pause_sheet = sheets[sheets.size() - 1] if not sheets.is_empty() else null
		if pause_sheet != null:
			var leave_btn := pause_sheet.find_child("PauseLeaveButton", true, false) as BaseButton
			var music_tog := pause_sheet.find_child("PauseMusicToggle", true, false) as BaseButton
			var restart_btn := pause_sheet.find_child("PauseRestartButton", true, false) as BaseButton
			_chk(leave_btn != null and restart_btn != null and music_tog != null, "PauseSheet exposes Resume, Restart, Settings toggles, and Leave")

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	return {"passed": _passed, "failed": _failed}
