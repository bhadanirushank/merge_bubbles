extends RefCounted

## Phase 6 scene test (AC-6.2): When moves reach 0 with groups remaining,
## OutOfMovesSheet opens with exact group count, EconomyService continue price
## (300 -> 450, max 2 buys), and once-per-day free Second Wind (+5 moves).

const MAIN_SCENE := "res://scenes/main.tscn"
const SAVE_PATH := "user://test_out_of_moves_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("OUT_OF_MOVES_FAIL: %s" % msg)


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
	st["coins"] = 1000
	st["hearts"] = 5
	st["second_wind_date"] = ""
	st["current_level_index"] = 3
	st["highest_unlocked_index"] = 3
	gm.set("state", st)
	gm.call("emit_all")

	router.call("replace", MAIN_SCENE, {"embedded_router": true, "level_index": 3, "return_tab": 1, "ark_ui": true}, "none")
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame

	var main_scr: Node = router.call("get_active_screen")
	_chk(main_scr != null and main_scr.has_method("get_level_session"), "Main mounts with get_level_session API")
	if main_scr == null or not main_scr.has_method("get_level_session"):
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	var session: Variant = main_scr.call("get_level_session")
	_chk(session != null, "LevelSession active on router-launched gameplay")
	var bc := main_scr.get_node_or_null("BoardLayer/BoardController") as BoardController
	_chk(bc != null, "BoardController mounted")
	if bc == null or session == null:
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	# Trigger 0 moves with remaining groups via incompatible merge on 1 move left
	bc.board["moves"] = 1
	var bubbles: Array = bc.board.get("bubbles", [])
	var b_a := -1
	var b_b := -1
	var set_a := ""
	for raw_b in bubbles:
		var bd: Dictionary = raw_b
		if MergeRuleEngine.is_interactable(bd):
			if b_a < 0:
				b_a = int(bd["id"])
				set_a = str(bd["set_id"])
			elif str(bd["set_id"]) != set_a:
				b_b = int(bd["id"])
				break
	_chk(b_a > 0 and b_b > 0, "Found two incompatible bubbles to drain final move")
	bc.call("_attempt_merge", b_a, b_b)
	await tree.process_frame
	await tree.process_frame

	var sheets: Array = router.get("_sheets") if router.get("_sheets") is Array else []
	var oom_sheet: Control = sheets[sheets.size() - 1] if not sheets.is_empty() else null
	_chk(oom_sheet != null and oom_sheet.name.find("OutOfMoves") >= 0, "OutOfMovesSheet opened on SceneRouter when moves reach 0")
	if oom_sheet != null:
		var headline := oom_sheet.find_child("OutOfMovesHeadline", true, false) as Label
		var cont_btn := oom_sheet.find_child("ContinueCoinsButton", true, false) as BaseButton
		var sw_btn := oom_sheet.find_child("SecondWindButton", true, false) as BaseButton
		var rem_groups := maxi(int(bc.board.get("goal", 1)) - int(bc.board.get("cleared", 0)), 1)
		_chk(headline != null and headline.text.find(str(rem_groups)) >= 0, "OutOfMovesHeadline shows exact remaining group count")
		_chk(cont_btn != null and cont_btn.text.find("300") >= 0, "First continue offer shows 300 coins")
		_chk(sw_btn != null and not sw_btn.disabled, "Second Wind is available before daily use")

		# Use coin continue #1 (300 coins -> 700 left, +5 moves)
		if cont_btn != null:
			cont_btn.emit_signal("pressed")
			await tree.process_frame
			await tree.process_frame
		_chk(int(gm.call("get_coins")) == 700, "First +5 moves continue deducts 300 coins")
		_chk(int(bc.board.get("moves", 0)) == 5, "First +5 moves continue grants 5 moves")

		# Drain moves to 0 again -> second offer should be 450 coins
		bc.board["moves"] = 1
		bc.call("_attempt_merge", b_a, b_b)
		await tree.process_frame
		await tree.process_frame
		sheets = router.get("_sheets") if router.get("_sheets") is Array else []
		oom_sheet = sheets[sheets.size() - 1] if not sheets.is_empty() else null
		_chk(oom_sheet != null and oom_sheet.name.find("OutOfMoves") >= 0, "OutOfMovesSheet reopens on second 0-move trigger")
		if oom_sheet != null:
			cont_btn = oom_sheet.find_child("ContinueCoinsButton", true, false) as BaseButton
			sw_btn = oom_sheet.find_child("SecondWindButton", true, false) as BaseButton
			_chk(cont_btn != null and cont_btn.text.find("450") >= 0, "Second continue offer escalates to 450 coins")
			# Use Second Wind -> +5 moves free, persisted for today
			if sw_btn != null:
				sw_btn.emit_signal("pressed")
				await tree.process_frame
				await tree.process_frame
			_chk(int(gm.call("get_coins")) == 700, "Second Wind costs 0 coins")
			_chk(int(bc.board.get("moves", 0)) == 5, "Second Wind grants +5 moves")
			_chk(not bool(session.call("is_second_wind_available")), "Second Wind marked unavailable for the rest of the day")

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	return {"passed": _passed, "failed": _failed}
