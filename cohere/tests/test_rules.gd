extends SceneTree

## Core rules unit suite covering merges, invalid penalties, streak +1,
## auto-pop categories, subcategory in-place transform, waves, boosters, and edge cases.

var passed := 0
var failed := 0


func _initialize() -> void:
	var tests: Array[String] = [
		"test_same_category_merges",
		"test_invalid_merge_spends_move_and_resets_streak",
		"test_self_merge_is_ignored_without_cost",
		"test_category_completes_and_auto_pops_releasing_wave",
		"test_subcategory_transforms_in_place_and_scores",
		"test_fifth_merge_grants_streak_move",
		"test_last_move_victory_does_not_fail",
		"test_last_move_incomplete_fails",
		"test_final_move_category_pop_not_enough_fails",
		"test_booster_link_merges_full_category_free",
		"test_booster_lightbulb_and_compass",
		"test_frozen_locked_hidden_modifiers_unlock_on_pop",
		"test_displayed_pops_catch_up",
	]
	for t in tests:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s: crashed or returned false" % t)
	print("RULES_TESTS passed=%d failed=%d" % [passed, failed])
	if failed == 0:
		print("RULES_OK")
	quit(1 if failed > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: %s" % msg)


func test_same_category_merges() -> bool:
	var board: Dictionary = MergeRuleEngine.new_board(LevelRepository.get_level(0))
	var moves_before: int = int(board["moves"])
	var id_a: int = _id_with_word(board, "Apple")
	var id_b: int = _id_with_word(board, "Mango")
	var res: Dictionary = MergeRuleEngine.merge(board, id_a, id_b)
	board = res["board"]
	_check(int(board["moves"]) == moves_before - 1, "same-category merge should consume 1 move")
	_check(int(board["streak"]) == 1, "same-category merge should advance streak to 1")
	_check(_words_of(board, id_a).size() == 2, "merged bubble should hold 2 words")
	_check(_id_with_word(board, "Mango") == id_a, "Mango should now live inside Apple bubble")
	return true


func test_invalid_merge_spends_move_and_resets_streak() -> bool:
	var lvl2: Dictionary = LevelRepository.get_level(1)
	var board: Dictionary = MergeRuleEngine.new_board(lvl2)
	var s0: Array = lvl2["sets"][0]["words"]
	var s1: Array = lvl2["sets"][1]["words"]
	# First make 1 valid merge to build streak=1
	var res1: Dictionary = MergeRuleEngine.merge(board, _id_with_word(board, str(s0[0])), _id_with_word(board, str(s0[1])))
	board = res1["board"]
	_check(int(board["streak"]) == 1, "streak should be 1 before invalid move")
	var moves_before: int = int(board["moves"])
	var res2: Dictionary = MergeRuleEngine.merge(board, _id_with_word(board, str(s0[0])), _id_with_word(board, str(s1[0])))
	board = res2["board"]
	_check(_has_event(res2["events"], "rejected"), "mismatched categories should emit rejected")
	_check(int(board["moves"]) == moves_before - 1, "invalid merge should spend 1 move per Android APK")
	_check(int(board["streak"]) == 0, "invalid merge should reset streak to 0")
	return true


func test_self_merge_is_ignored_without_cost() -> bool:
	var board: Dictionary = MergeRuleEngine.new_board(LevelRepository.get_level(0))
	var moves_before: int = int(board["moves"])
	var id_a: int = _id_with_word(board, "Apple")
	var res: Dictionary = MergeRuleEngine.merge(board, id_a, id_a)
	_check(int(res["board"]["moves"]) == moves_before, "self-drop must not spend a move")
	_check(_has_event(res["events"], "self_drop"), "self-drop should emit self_drop")
	return true


func test_category_completes_and_auto_pops_releasing_wave() -> bool:
	var wave_lvl := {
		"id": 901,
		"name": "Wave Release",
		"moves": 20,
		"goal": 3,
		"sets": [
			{"id": "seasons", "title": "Seasons", "words": ["Spring", "Summer", "Autumn", "Winter"], "wave": 0},
			{"id": "tools", "title": "Tools", "words": ["Hammer", "Wrench", "Pliers", "Chisel"], "wave": 0},
			{"id": "ocean", "title": "Ocean Life", "words": ["Whale", "Dolphin", "Octopus", "Turtle"], "wave": 1},
		],
	}
	var board: Dictionary = MergeRuleEngine.new_board(wave_lvl)
	_check(_id_with_word(board, "Whale") == -1, "wave 1 word Whale should be held until pop 1")
	var keep: int = _id_with_word(board, "Spring")
	for w in ["Summer", "Autumn", "Winter"]:
		var r: Dictionary = MergeRuleEngine.merge(board, keep, _id_with_word(board, w))
		board = r["board"]
	_check(int(board["cleared"]) == 0, "cleared stays 0 until auto-pop resolves")
	var pop_res: Dictionary = MergeRuleEngine.resolve_category_pop(board, keep)
	board = pop_res["board"]
	_check(int(board["cleared"]) == 1, "resolving pop should increment cleared to 1")
	_check(_id_with_word(board, "Spring") == -1, "popped category bubble should be removed")
	_check(_id_with_word(board, "Whale") > 0, "wave 1 should spawn after pop 1")
	return true


func test_subcategory_transforms_in_place_and_scores() -> bool:
	var board: Dictionary = MergeRuleEngine.new_board(LevelRepository.get_level(3))
	_check(_id_with_word(board, "Brioche") == -1, "Brioche should not exist before baking_sub completes")
	var keep: int = _id_with_word(board, "Flour")
	for w in ["Sugar", "Butter", "Yeast"]:
		board = MergeRuleEngine.merge(board, keep, _id_with_word(board, w))["board"]
	var pop_res: Dictionary = MergeRuleEngine.resolve_category_pop(board, keep)
	board = pop_res["board"]
	_check(int(board["cleared"]) == 1, "subcategory completion should increment goal count")
	_check(_has_event(pop_res["events"], "subcategory_transformed"), "should emit subcategory_transformed")
	_check(_id_with_word(board, "Brioche") == keep, "Brioche should replace Flour bubble in place")
	# Now merge Brioche into breakfast
	var oatmeal: int = _id_with_word(board, "Oatmeal")
	board = MergeRuleEngine.merge(board, oatmeal, keep)["board"]
	_check(_words_of(board, oatmeal).has("Brioche"), "Brioche should merge into Oatmeal breakfast set")
	return true


func test_fifth_merge_grants_streak_move() -> bool:
	var board := _sample_board(["A", "B", "C", "D", "E", "F"], 10)
	var keep: int = 1
	for other in [2, 3, 4, 5, 6]:
		var res: Dictionary = MergeRuleEngine.merge(board, keep, other)
		board = res["board"]
		if other == 6:
			_check(_has_event(res["events"], "streak_reward"), "5th merge should emit streak_reward")
	_check(int(board["streak"]) == 0, "streak resets after reward")
	_check(int(board["moves"]) == 6, "10 - 5 + 1 = 6 moves expected")
	return true


func test_last_move_victory_does_not_fail() -> bool:
	var board := _sample_board(["A", "B"], 1)
	var res: Dictionary = MergeRuleEngine.merge(board, 1, 2)
	board = res["board"]
	_check(not _has_event(res["events"], "failed"), "completing final category at 0 moves must not fail")
	var pop_res: Dictionary = MergeRuleEngine.resolve_category_pop(board, 1)
	board = pop_res["board"]
	_check(str(board["status"]) == "won", "popping final category at 0 moves should win")
	_check(_has_event(pop_res["events"], "won"), "should emit won")
	return true


func test_last_move_incomplete_fails() -> bool:
	var board := _sample_board(["A", "B", "C"], 1)
	var res: Dictionary = MergeRuleEngine.merge(board, 1, 2)
	_check(str(res["board"]["status"]) == "failed", "0 moves without completed category should fail")
	_check(_has_event(res["events"], "failed"), "should emit failed")
	return true


func test_final_move_category_pop_not_enough_fails() -> bool:
	var lvl := {
		"id": 99,
		"name": "Edge",
		"moves": 1,
		"goal": 2,
		"sets": [
			{"id": "s1", "title": "One", "words": ["A", "B"], "wave": 0},
			{"id": "s2", "title": "Two", "words": ["C", "D"], "wave": 0},
		],
	}
	var board: Dictionary = MergeRuleEngine.new_board(lvl)
	var res: Dictionary = MergeRuleEngine.merge(board, _id_with_word(board, "A"), _id_with_word(board, "B"))
	board = res["board"]
	_check(str(board["status"]) == "playing", "should remain playing until category pop finishes")
	var pop_res: Dictionary = MergeRuleEngine.resolve_category_pop(board, _id_with_word(board, "A"))
	_check(str(pop_res["board"]["status"]) == "failed", "after 1/2 cleared with 0 moves left, level must fail")
	return true


func test_booster_link_merges_full_category_free() -> bool:
	var board: Dictionary = MergeRuleEngine.new_board(LevelRepository.get_level(0))
	var moves_before: int = int(board["moves"])
	var res: Dictionary = MergeRuleEngine.apply_booster_link(board)
	board = res["board"]
	_check(int(board["moves"]) == moves_before, "Link booster must not consume moves")
	_check(_has_event(res["events"], "booster_link"), "Link booster should emit booster_link")
	_check(_has_event(res["events"], "category_completed"), "Link booster should complete the category")
	return true


func test_booster_lightbulb_and_compass() -> bool:
	var board: Dictionary = MergeRuleEngine.new_board(LevelRepository.get_level(0))
	var hint: Dictionary = MergeRuleEngine.find_lightbulb_hint(board)
	_check(not hint.is_empty() and (hint["bubble_ids"] as Array).size() >= 2, "Lightbulb should find a valid pair")
	var moves_before: int = int(board["moves"])
	var comp_res: Dictionary = MergeRuleEngine.apply_booster_compass(board)
	_check(int(comp_res["board"]["moves"]) == moves_before, "Compass must not consume moves")
	_check(_has_event(comp_res["events"], "booster_compass"), "Compass should emit booster_compass")
	return true


func test_frozen_locked_hidden_modifiers_unlock_on_pop() -> bool:
	var lvl := {
		"id": 98,
		"name": "Modifiers",
		"moves": 10,
		"goal": 2,
		"sets": [
			{"id": "s1", "title": "First", "words": ["A", "B"], "wave": 0},
			{"id": "s2", "title": "Second", "words": ["C", "D"], "wave": 0},
		],
		"modifiers": {
			"C": {"kind": "frozen", "frozen_layers": 1},
			"D": {"kind": "locked", "locked": true},
		},
	}
	var board: Dictionary = MergeRuleEngine.new_board(lvl)
	var c_id: int = _id_with_word(board, "C")
	var d_id: int = _id_with_word(board, "D")
	var blocked: Dictionary = MergeRuleEngine.merge(board, c_id, d_id)
	_check(_has_event(blocked["events"], "blocked"), "frozen/locked bubbles must block merge")
	board = MergeRuleEngine.merge(board, _id_with_word(board, "A"), _id_with_word(board, "B"))["board"]
	board = MergeRuleEngine.resolve_category_pop(board, _id_with_word(board, "A"))["board"]
	var unlocked_res: Dictionary = MergeRuleEngine.merge(board, c_id, d_id)
	_check(_has_event(unlocked_res["events"], "category_completed"), "popping First should thaw C and unlock D")
	return true


func test_displayed_pops_catch_up() -> bool:
	var board: Dictionary = MergeRuleEngine.new_board(LevelRepository.get_level(0))
	var keep: int = _id_with_word(board, "Apple")
	for w in ["Mango", "Banana", "Orange"]:
		board = MergeRuleEngine.merge(board, keep, _id_with_word(board, w))["board"]
	board = MergeRuleEngine.resolve_category_pop(board, keep)["board"]
	_check(int(board["cleared"]) == 1 and int(board["displayed_pops"]) == 0, "displayed_pops lags cleared until advanced")
	board = MergeRuleEngine.advance_displayed_pop(board)
	_check(int(board["displayed_pops"]) == 1, "advance_displayed_pop catches up to 1")
	return true


func _sample_board(words: Array, moves: int) -> Dictionary:
	return MergeRuleEngine.new_board({
		"id": 900,
		"name": "Sample",
		"moves": moves,
		"goal": 1,
		"sets": [{"id": "sample", "title": "Sample", "words": words, "wave": 0}],
	})


func _id_with_word(board: Dictionary, word: String) -> int:
	for b in board["bubbles"]:
		var item: Dictionary = b
		var words: PackedStringArray = item["words"]
		if words.has(word):
			return int(item["id"])
	return -1


func _words_of(board: Dictionary, bubble_id: int) -> PackedStringArray:
	for b in board["bubbles"]:
		var item: Dictionary = b
		if int(item["id"]) == bubble_id:
			return item["words"]
	return PackedStringArray()


func _has_event(events: Array, kind: String) -> bool:
	for e in events:
		var ev: Dictionary = e
		if str(ev["type"]) == kind:
			return true
	return false
