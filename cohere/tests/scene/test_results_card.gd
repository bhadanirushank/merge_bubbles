extends RefCounted

## Phase 6 scene + unit test (AC-6.3): Winning a level shows RescueCardScreen
## with stars, a coin breakdown matching EconomyService.level_reward(), and persists coins.

const MAIN_SCENE := "res://scenes/main.tscn"
const SAVE_PATH := "user://test_results_card_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("RESULTS_CARD_FAIL: %s" % msg)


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
	st["coins"] = 500
	st["hearts"] = 5
	st["current_level_index"] = 2 # Level 3 (easy tier)
	st["highest_unlocked_index"] = 2
	st["completed_levels"] = {"1": true, "2": true}
	st["level_stars"] = {"1": 3, "2": 3}
	st["unlocked_boosters"] = {"link": true, "lightbulb": false, "compass": false, "hammer": false}
	gm.set("state", st)
	gm.call("emit_all")

	router.call("replace", MAIN_SCENE, {"embedded_router": true, "level_index": 2, "return_tab": 1, "ark_ui": true}, "none")
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame

	var main_scr: Node = router.call("get_active_screen")
	_chk(main_scr != null and main_scr.has_method("get_level_session"), "Main mounts with LevelSession")
	if main_scr == null or not main_scr.has_method("get_level_session"):
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	var bc := main_scr.get_node_or_null("BoardLayer/BoardController") as BoardController
	_chk(bc != null, "BoardController exists")
	if bc == null:
		router.call("reset_router")
		return {"passed": _passed, "failed": _failed}

	# Configure board to a 3-star win state with known leftover moves (e.g., 6 moves)
	bc.board["moves"] = 6
	bc.board["moves_used"] = maxi(int(bc.board.get("initial_moves", 20)) - 6, 1)
	bc.board["moves_from_revive"] = 0
	var win_eval := StarRating.evaluate_board_win(bc.board)
	var expected_stars := int(win_eval["stars"])
	var expected_left := int(win_eval["moves_remaining"])
	var tier := EconomyService.difficulty_tier_for_level(3)
	var expected_econ := EconomyService.level_reward(expected_stars, tier, expected_left, 0, 0, {})
	var expected_total := int(expected_econ["total"])

	var coins_before := int(gm.call("get_coins"))
	bc.level_won.emit(50)

	var results_scr: Node = null
	for _f in 120:
		var act: Node = router.call("get_active_screen")
		if act != null and act.name.find("RescueCardScreen") >= 0:
			results_scr = act
			break
		await tree.process_frame

	_chk(results_scr != null, "Winning level presents RescueCardScreen via SceneRouter")
	if results_scr != null:
		var star_row := results_scr.find_child("RescueCardStars", true, false) as ArkStarRow
		var total_lbl := results_scr.find_child("RescueCardTotalLabel", true, false) as Label
		var next_btn := results_scr.find_child("RescueCardNextButton", true, false) as BaseButton
		var voyage_btn := results_scr.find_child("RescueCardVoyageButton", true, false) as BaseButton
		_chk(star_row != null and star_row.stars == expected_stars, "RescueCardStars displays earned star count (%d)" % expected_stars)
		_chk(total_lbl != null and total_lbl.text.find(str(expected_total)) >= 0, "RescueCardTotalLabel shows exact EconomyService sum (%d)" % expected_total)
		_chk(next_btn != null and voyage_btn != null, "RescueCardScreen shows Next Level and Voyage buttons")
		if results_scr.has_method("get_summary"):
			var summary: Dictionary = results_scr.call("get_summary")
			var bd: Dictionary = summary.get("coin_breakdown", {})
			var summed := int(bd.get("base", 0)) + int(bd.get("companion_bonus", 0)) + int(bd.get("treasure_tide", 0)) + int(bd.get("combo", 0)) + int(bd.get("name_it", 0))
			_chk(summed == expected_total and int(bd.get("total", 0)) == expected_total, "Coin breakdown lines sum exactly to EconomyService.level_reward total")

	_chk(int(gm.call("get_coins")) == coins_before + expected_total, "GameManager coins persisted with exact EconomyService total")
	var reloaded: Dictionary = sm.call("load_save", SAVE_PATH, 100001)
	_chk(int(reloaded.get("coins", 0)) == coins_before + expected_total, "Coins persisted to disk via SaveService")

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	return {"passed": _passed, "failed": _failed}
