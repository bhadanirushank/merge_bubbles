extends RefCounted

## Phase 4 scene test (AC-4.2): Tapping Skip during Beat 1 (after 1.5s reveal)
## launches Level 1 tutorial with Rescue Pod overlay and still grants Pip,
## active Companion, Journal Word Cards, and onboarding_done = true on completion.

const ONBOARDING_SCENE := "res://ark/ui/screens/shell/onboarding_entry.tscn"
const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const SAVE_PATH := "user://test_onboarding_skip_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ONBOARDING_SKIP_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	var router := tree.root.get_node_or_null("/root/SceneRouter")
	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	_chk(router != null and gm != null, "SceneRouter and GameManager autoloads exist")
	if router == null or gm == null:
		return {"passed": _passed, "failed": _failed}

	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var fresh: Dictionary = SaveService.default_data(100000)
	fresh["onboarding_done"] = false
	gm.set("state", fresh)
	gm.call("emit_all")

	router.call("replace", ONBOARDING_SCENE, {}, "none")
	await tree.process_frame
	await tree.process_frame

	var entry: Node = router.call("get_active_screen")
	_chk(entry != null and str(entry.scene_file_path) == ONBOARDING_SCENE, "OnboardingEntry mounts Beat 1")
	if entry == null:
		return {"passed": _passed, "failed": _failed}

	var skip_btn := entry.find_child("SkipButton", true, false) as BaseButton
	_chk(skip_btn != null, "Beat 1 exposes SkipButton")
	if skip_btn != null:
		_chk(not skip_btn.visible or skip_btn.modulate.a < 0.05, "SkipButton starts hidden before 1.5s")

	# Advance 1.65s (100 headless frames @ 1/60s)
	for _i in 100:
		await tree.process_frame

	if skip_btn != null:
		_chk(skip_btn.visible and skip_btn.modulate.a > 0.8 and not skip_btn.disabled, "SkipButton appears after 1.5s")
		skip_btn.emit_signal("pressed")

	# Wait for SceneRouter to reach main.tscn (Level 1 tutorial)
	var main_screen: Node = null
	for _f in 180:
		var act: Node = router.call("get_active_screen")
		if act != null and str(act.scene_file_path) == "res://scenes/main.tscn":
			main_screen = act
			break
		await tree.process_frame

	_chk(main_screen != null, "Tapping Skip routes directly to Level 1 gameplay screen")
	if main_screen == null:
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	# Allow start_level deferred call + board settle
	for _f in 30:
		await tree.process_frame

	var bc := main_screen.get_node_or_null("BoardLayer/BoardController") as BoardController
	_chk(bc != null and int(bc.level_index) == 0, "Level 1 (index 0) is active after Skip")

	var rescue_pod := main_screen.find_child("OnboardingRescuePod", true, false) as Control
	_chk(rescue_pod != null and rescue_pod.visible, "Rescue Pod overlay showing Pip is visible on Level 1")

	# Complete Level 1 categories cleanly via BoardController merges
	if bc != null:
		var guard := 0
		while not bc.is_board_settled() and guard < 180:
			await tree.physics_frame
			guard += 1
		for _pop in 2:
			for _m in 3:
				var pair: Dictionary = bc.select_best_tutorial_pair()
				if pair.is_empty():
					break
				bc.call("_attempt_merge", int(pair["source_id"]), int(pair["target_id"]))
				await tree.physics_frame
			for _w in 95:
				await tree.physics_frame

	# Wait for Beat 3 FirstRescueCard to mount
	var rescue_card: Node = null
	for _f in 180:
		var act2: Node = router.call("get_active_screen")
		if act2 != null and act2.name.find("FirstRescueCard") >= 0:
			rescue_card = act2
			break
		if act2 != null and act2.find_child("FirstRescueCard", true, false) != null:
			rescue_card = act2.find_child("FirstRescueCard", true, false)
			break
		await tree.process_frame

	_chk(rescue_card != null, "Completing Level 1 after Skip presents Beat 3 FirstRescueCard")
	if rescue_card != null:
		# Allow crack + hop sequence (<= 1.2s) or fast-forward
		for _f in 90:
			await tree.process_frame
		var cont_btn := rescue_card.find_child("BoardArkButton", true, false) as BaseButton
		_chk(cont_btn != null and cont_btn.visible, "FirstRescueCard shows BoardArkButton")
		if cont_btn != null:
			cont_btn.emit_signal("pressed")
		for _f in 60:
			var s: Node = router.call("get_active_screen")
			if s != null and str(s.scene_file_path) == SHELL_SCENE:
				break
			await tree.process_frame

	var st_after: Dictionary = gm.get("state")
	var roster: Array = st_after.get("roster", [])
	_chk(roster.has("mascot_ocean_octopus"), "Pip granted to roster after Skip + Level 1 completion")
	_chk(str(st_after.get("companion", "")) == "mascot_ocean_octopus", "Pip set as active Companion")
	_chk(bool(st_after.get("onboarding_done", false)), "onboarding_done = true after Beat 3")
	_chk(((st_after.get("journal", {}) as Dictionary).get("cards", []) as Array).size() >= 1, "Journal has >= 1 Word Card")
	_chk(str(router.call("get_active_path")) == SHELL_SCENE, "Beat 3 continues to ArkShell")

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
