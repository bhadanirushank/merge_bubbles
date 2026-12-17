extends RefCounted

## Phase 4 scene test (AC-4.4): Migrated v1 save skips onboarding and shows
## the "Your voyage continues" returning-player sheet exactly once.

const LOADER_SCENE := "res://ark/ui/screens/loader/ark_loader.tscn"
const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const SAVE_PATH := "user://test_returning_sheet_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("RETURNING_SHEET_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	var router := tree.root.get_node_or_null("/root/SceneRouter")
	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	_chk(router != null and gm != null, "SceneRouter and GameManager exist")
	if router == null or gm == null:
		return {"passed": _passed, "failed": _failed}

	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var migrated := SaveService.validate_and_sanitize({
		"version": 1,
		"current_level_index": 5,
		"completed_levels": {"1": true, "2": true, "3": true, "4": true, "5": true},
		"coins": 800,
	}, 100000)
	_chk(bool(migrated.get("onboarding_done", false)), "Migrated save sets onboarding_done = true")
	_chk(not bool(migrated.get("returning_sheet_seen", true)), "Migrated save starts with returning_sheet_seen = false")
	gm.set("state", migrated)
	gm.call("emit_all")

	# Boot from Loader -> skips onboarding -> lands on ArkShell -> opens ReturningSheet once
	router.call("replace", LOADER_SCENE, {}, "none")
	var shell_reached := false
	for _f in 120:
		var scr: Node = router.call("get_active_screen")
		if scr != null and str(scr.scene_file_path) == SHELL_SCENE:
			shell_reached = true
			break
		await tree.process_frame
	_chk(shell_reached, "Migrated save skips onboarding and reaches ArkShell")

	for _f in 8:
		await tree.process_frame

	_chk(int(router.call("get_sheet_count")) == 1, "ReturningSheet opens automatically on first ArkShell visit")
	var sheet := tree.root.find_child("ReturningPlayerSheet", true, false)
	_chk(sheet != null, "ReturningPlayerSheet node exists")
	if sheet != null:
		var title_found := false
		for lbl in sheet.find_children("*", "Label", true, false):
			if (lbl as Label).text.find("Your voyage continues") >= 0:
				title_found = true
				break
		_chk(title_found, "ReturningPlayerSheet displays 'Your voyage continues' title")
		var ok_btn: BaseButton = sheet.find_child("ReturningContinueButton", true, false) as BaseButton
		_chk(ok_btn != null, "ReturningPlayerSheet exposes ReturningContinueButton")
		if ok_btn != null:
			ok_btn.emit_signal("pressed")
		for _f in 20:
			await tree.process_frame

	_chk(int(router.call("get_sheet_count")) == 0, "ReturningPlayerSheet dismisses cleanly")
	var st_after: Dictionary = gm.get("state")
	_chk(bool(st_after.get("returning_sheet_seen", false)), "returning_sheet_seen persisted as true")

	# Re-entering ArkShell must NOT open ReturningPlayerSheet again
	router.call("replace", SHELL_SCENE, {"tab": 0}, "none")
	for _f in 10:
		await tree.process_frame
	_chk(int(router.call("get_sheet_count")) == 0, "ReturningPlayerSheet does not reopen on subsequent visits")

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
