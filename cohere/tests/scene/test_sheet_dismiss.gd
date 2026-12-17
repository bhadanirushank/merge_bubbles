extends RefCounted

## Phase 3 scene test (AC-3.3): Verify opening a sheet allows dismiss by scrim tap
## and swipe-down drag, restoring input to the screen beneath.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const SETTINGS_SHEET_SCENE := "res://ark/ui/screens/settings/settings_sheet.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SHEET_DISMISS_FAIL: %s" % msg)


func _send_click(tree: SceneTree, pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	tree.root.push_input(down, true)
	await tree.process_frame

	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	tree.root.push_input(up, true)
	await tree.process_frame


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	var router := tree.root.get_node_or_null("/root/SceneRouter")
	_chk(router != null, "SceneRouter autoload exists")
	if router == null:
		return {"passed": _passed, "failed": _failed}

	if not ResourceLoader.exists(SHELL_SCENE) or not ResourceLoader.exists(SETTINGS_SHEET_SCENE):
		_chk(false, "ArkShell and SettingsSheet scenes exist")
		return {"passed": _passed, "failed": _failed}

	tree.root.size = Vector2i(390, 844)
	router.call("replace", SHELL_SCENE, {"tab": 0}, "none")
	await tree.process_frame
	await tree.process_frame

	var shell: Control = router.call("get_active_screen")
	_chk(shell != null, "ArkShell mounted via SceneRouter")
	if shell == null:
		return {"passed": _passed, "failed": _failed}

	# Add a probe button beneath sheets to verify input restoration
	var probe := ArkButton.new()
	probe.text = "ProbeTap"
	probe.position = Vector2(120, 420)
	probe.size = Vector2(140, 48)
	var hits := {"count": 0}
	probe.pressed.connect(func() -> void: hits["count"] += 1)
	shell.add_child(probe)
	await tree.process_frame

	# 1. Open sheet and dismiss via scrim tap
	var sheet1: Control = router.call("open_sheet", SETTINGS_SHEET_SCENE, {"instant": true})
	await tree.process_frame
	await tree.process_frame
	_chk(sheet1 != null and int(router.call("get_sheet_count")) == 1, "Sheet opens via SceneRouter")

	var panel1: Control = sheet1.call("get_sheet_panel")
	var scrim_tap_pos := Vector2(195.0, maxf(10.0, panel1.get_global_rect().position.y * 0.5))
	await _send_click(tree, scrim_tap_pos)
	for _i in 18:
		await tree.process_frame
	_chk(int(router.call("get_sheet_count")) == 0, "Scrim tap dismisses open sheet")

	# Verify input restored to screen beneath
	var probe_center := probe.get_global_rect().get_center()
	await _send_click(tree, probe_center)
	_chk(int(hits["count"]) == 1, "Input restored to screen beneath after scrim dismiss (hits=%d)" % int(hits["count"]))

	# 2. Re-open sheet and dismiss via swipe-down drag on grabber/header
	var sheet2: Control = router.call("open_sheet", SETTINGS_SHEET_SCENE, {"instant": true})
	await tree.process_frame
	await tree.process_frame
	_chk(sheet2 != null and int(router.call("get_sheet_count")) == 1, "Second sheet opens")

	var panel2: Control = sheet2.call("get_sheet_panel")
	var p_rect := panel2.get_global_rect()
	var drag_start := Vector2(p_rect.get_center().x, p_rect.position.y + 12.0)
	var drag_end := Vector2(drag_start.x, drag_start.y + p_rect.size.y * 0.45)

	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = drag_start
	down.global_position = drag_start
	tree.root.push_input(down, true)
	await tree.process_frame

	for step in range(1, 5):
		var cur := drag_start.lerp(drag_end, float(step) / 4.0)
		var mov := InputEventMouseMotion.new()
		mov.button_mask = MOUSE_BUTTON_MASK_LEFT
		mov.position = cur
		mov.global_position = cur
		tree.root.push_input(mov, true)
		await tree.process_frame

	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = drag_end
	up.global_position = drag_end
	tree.root.push_input(up, true)

	for _j in 20:
		await tree.process_frame
	_chk(int(router.call("get_sheet_count")) == 0, "Swipe-down dismisses open sheet")

	# Verify input restored again (wait past 300ms ArkButton tap guard)
	await tree.create_timer(0.35).timeout
	await _send_click(tree, probe_center)
	_chk(int(hits["count"]) == 2, "Input restored to screen beneath after swipe dismiss (hits=%d)" % int(hits["count"]))

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	return {"passed": _passed, "failed": _failed}
