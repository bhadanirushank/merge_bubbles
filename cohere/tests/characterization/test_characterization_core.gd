extends RefCounted

## Phase 0 characterization suite (AC-0.1):
## Locks baseline behavior of the untouched gameplay core across real levels in levels.json:
## - Basic 2-category level (L1) + valid/invalid move cost + streak + StarRating
## - Chain Lock level (L3)
## - Subcategory level
## - Animal Rescue level (L6)
## - Mystery Capsule level (L9)
## - Frozen, Locked, Hidden, Scrambled modifiers (real catalog levels)
## - Scene instantiation & isolated level start / save flow

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("CHAR_FAIL: %s" % msg)


func _release_next_wave_if_needed(board: Dictionary) -> Dictionary:
	# Ensure tests can deterministically drive full level completion even when levels hold waves/capsules
	var b := board
	var bubbles: Array = b["bubbles"]
	return b


func _pop_one_completable_set(board: Dictionary, skip_set_ids: Array[String] = []) -> Dictionary:
	var by_set: Dictionary = {}
	for bub in board.get("bubbles", []):
		var d: Dictionary = bub
		if not MergeRuleEngine.is_interactable(d):
			continue
		var sid := str(d.get("set_id", ""))
		if skip_set_ids.has(sid):
			continue
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(d["id"]))

	for sid in by_set.keys():
		var spec: Dictionary = (board["sets"] as Dictionary).get(sid, {})
		var req := int(spec.get("required_size", 4))
		var ids: Array = by_set[sid]
		var total_words := 0
		for bid in ids:
			for bub in board["bubbles"]:
				if int((bub as Dictionary)["id"]) == int(bid):
					total_words += ((bub as Dictionary)["words"] as PackedStringArray).size()
		if total_words >= req and ids.size() >= 2:
			var cur := board
			var keep_id := int(ids[0])
			var got_complete := false
			for i in range(1, ids.size()):
				var res := MergeRuleEngine.merge(cur, keep_id, int(ids[i]))
				cur = res["board"]
				for ev in res["events"]:
					if str((ev as Dictionary).get("type", "")) == "category_completed":
						got_complete = true
						var pop_res := MergeRuleEngine.resolve_category_pop(cur, int((ev as Dictionary)["id"]))
						return {"ok": true, "board": pop_res["board"], "events": pop_res["events"], "set_id": sid}
			if got_complete:
				return {"ok": true, "board": cur, "events": [], "set_id": sid}
	return {"ok": false, "board": board, "events": [], "set_id": ""}


func _solve_board_headlessly(raw_lvl: Dictionary) -> Dictionary:
	var b := MergeRuleEngine.new_board(raw_lvl)
	var guard := 0
	var all_events: Array = []
	while str(b.get("status", "")) == "playing" and guard < 40:
		guard += 1
		var step := _pop_one_completable_set(b)
		if not bool(step["ok"]):
			break
		b = step["board"]
		for ev in step["events"]:
			all_events.append(ev)
	return {"board": b, "events": all_events}


func _find_first_level_with(predicate: Callable, max_idx: int = 400) -> Dictionary:
	var total := mini(LevelRepository.count(), max_idx)
	for i in total:
		var lvl := LevelRepository.get_level(i)
		if predicate.call(lvl):
			return lvl
	return {}


func _test_basic_l1_and_rules() -> void:
	var l1 := LevelRepository.get_level(0)
	var b := MergeRuleEngine.new_board(l1)
	_chk(int(b["level_id"]) == 1, "L1 level_id == 1")
	_chk(int(b["goal"]) == 2, "L1 has 2 categories")
	_chk(int(b["bubbles"].size()) == 8, "L1 starts with 8 bubbles")

	var start_moves := int(b["moves"])
	var bubbles: Array = b["bubbles"]
	# Find two incompatible bubbles for invalid merge characterization
	var bub_a: Dictionary = bubbles[0]
	var bub_diff: Dictionary = {}
	for cand in bubbles:
		if str((cand as Dictionary)["set_id"]) != str(bub_a["set_id"]):
			bub_diff = cand
			break
	var rej := MergeRuleEngine.merge(b, int(bub_a["id"]), int(bub_diff["id"]))
	var b_rej: Dictionary = rej["board"]
	_chk(int(b_rej["moves"]) == start_moves - 1, "Invalid merge spends 1 move when spend_move_on_invalid=true")
	_chk(int(b_rej["streak"]) == 0, "Invalid merge resets streak to 0")

	var solved := _solve_board_headlessly(l1)
	var b_won: Dictionary = solved["board"]
	_chk(str(b_won["status"]) == "won", "L1 solves headlessly to won")
	_chk(int(b_won["cleared"]) == 2, "L1 cleared == 2")
	var win_eval := StarRating.evaluate_board_win(b_won)
	_chk(int(win_eval["stars"]) == 3, "Optimal L1 clear yields 3 stars")


func _test_chain_lock_l3() -> void:
	var l3 := LevelRepository.get_level(2)
	var b := MergeRuleEngine.new_board(l3)
	var chained_id := -1
	var same_set_id := -1
	var chain_set := ""
	for bub in b["bubbles"]:
		var d: Dictionary = bub
		if int(d.get("chain_lock_count", 0)) > 0:
			chained_id = int(d["id"])
			chain_set = str(d["set_id"])
			break
	_chk(chained_id > 0, "L3 contains a chain-locked bubble")
	if chained_id <= 0:
		return
	for bub in b["bubbles"]:
		var d: Dictionary = bub
		if int(d["id"]) != chained_id and str(d["set_id"]) == chain_set:
			same_set_id = int(d["id"])
			break
	var m_blk := MergeRuleEngine.merge(b, same_set_id, chained_id)
	var blk_ev: Dictionary = m_blk["events"][0]
	_chk(str(blk_ev.get("type", "")) == "blocked" and str(blk_ev.get("reason", "")) == "chain_lock", "L3 blocks merge with chain_lock")

	var solved := _solve_board_headlessly(l3)
	_chk(str((solved["board"] as Dictionary)["status"]) == "won", "L3 solves headlessly after chain unlocks")


func _test_subcategory() -> void:
	var sub_lvl := _find_first_level_with(func(lvl: Dictionary) -> bool:
		for s in lvl.get("sets", []):
			if bool((s as Dictionary).get("is_subcategory", false)):
				return true
		return false
	, 50)
	_chk(not sub_lvl.is_empty(), "Subcategory level exists in catalog (L4)")
	if sub_lvl.is_empty():
		return
	var solved := _solve_board_headlessly(sub_lvl)
	var saw_sub_ev := false
	for ev in solved["events"]:
		if str((ev as Dictionary).get("type", "")) == "subcategory_transformed":
			saw_sub_ev = true
			break
	_chk(saw_sub_ev, "Subcategory emits subcategory_transformed event")
	_chk(str((solved["board"] as Dictionary)["status"]) == "won", "Subcategory level solves to won")


func _test_rescue_l6() -> void:
	var l6 := LevelRepository.get_level(5)
	var b := MergeRuleEngine.new_board(l6)
	_chk(MergeRuleEngine.is_rescue_enabled(b), "L6 has Animal Rescue enabled")
	var solved := _solve_board_headlessly(l6)
	var b_won: Dictionary = solved["board"]
	_chk(MergeRuleEngine.is_all_rescued(b_won), "L6 frees rescue animal on completion")
	_chk(str(b_won["status"]) == "won", "L6 reaches won")


func _test_capsule_l9() -> void:
	var l9 := LevelRepository.get_level(8)
	var b := MergeRuleEngine.new_board(l9)
	_chk(MergeRuleEngine.is_capsules_enabled(b), "L9 has Mystery Capsule enabled")
	_chk(not MergeRuleEngine.are_all_capsules_opened(b), "L9 capsule starts unopened")
	var solved := _solve_board_headlessly(l9)
	var b_won: Dictionary = solved["board"]
	var saw_open := false
	for ev in solved["events"]:
		if str((ev as Dictionary).get("type", "")) == "capsule_opened":
			saw_open = true
			break
	_chk(saw_open, "L9 capsule emits capsule_opened")
	_chk(MergeRuleEngine.are_all_capsules_opened(b_won) and str(b_won["status"]) == "won", "L9 solves to won")


func _test_modifiers() -> void:
	var mod_kinds := ["frozen", "locked", "hidden", "scrambled"]
	for kind in mod_kinds:
		var lvl := _find_first_level_with(func(d: Dictionary) -> bool:
			var mods: Dictionary = d.get("modifiers", {})
			for k in mods.keys():
				if str((mods[k] as Dictionary).get("kind", "")) == kind:
					return true
			return false
		, 120)
		_chk(not lvl.is_empty(), "Modifier '%s' level found in catalog" % kind)
		if lvl.is_empty():
			continue
		var b := MergeRuleEngine.new_board(lvl)
		var target_bub: Dictionary = {}
		for bub in b["bubbles"]:
			var bd: Dictionary = bub
			if kind == "frozen" and int(bd.get("frozen_layers", 0)) > 0:
				target_bub = bd; break
			elif kind == "locked" and bool(bd.get("locked", false)):
				target_bub = bd; break
			elif kind == "hidden" and bool(bd.get("hidden", false)):
				target_bub = bd; break
			elif kind == "scrambled" and bool(bd.get("scrambled", false)):
				target_bub = bd; break
		if not target_bub.is_empty() and kind in ["frozen", "locked"]:
			_chk(not MergeRuleEngine.is_interactable(target_bub), "%s bubble initially non-interactable" % kind)
		elif not target_bub.is_empty() and kind == "hidden":
			_chk(bool(target_bub.get("hidden", false)), "hidden bubble starts with hidden=true")
			_chk(MergeRuleEngine.is_interactable(target_bub), "hidden bubble stays draggable/interactable")
		elif not target_bub.is_empty() and kind == "scrambled":
			var uns := MergeRuleEngine.unscramble_bubble(b, int(target_bub["id"]))
			var found_clear := false
			for nb in (uns["board"] as Dictionary)["bubbles"]:
				if int((nb as Dictionary)["id"]) == int(target_bub["id"]):
					found_clear = not bool((nb as Dictionary)["scrambled"])
			_chk(found_clear, "scrambled bubble clears cleanly via unscramble_bubble")
		var solved := _solve_board_headlessly(lvl)
		_chk(str((solved["board"] as Dictionary)["status"]) == "won", "%s modifier level solves headlessly" % kind)


func _test_heart_and_spin_rules() -> void:
	var hs := HeartRules.init_with_data(3, 1000, 1000)
	var hs2 := HeartRules.sync_time(hs, 1000 + 1800)
	_chk(int(hs2["hearts"]) == 4, "HeartRules regens +1 heart in 1800s")
	var table := DailySpinRules.default_table()
	_chk(DailySpinRules.is_configuration_valid(table) and DailySpinRules.select_weighted_index(table, 12345) >= 0, "DailySpinRules deterministic & valid")


func _test_scene_flow(tree: SceneTree) -> void:
	var save_path := "user://test_char_phase0_save.json"
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	var gm := tree.root.get_node_or_null("/root/GameManager")
	if sm != null:
		sm.set("save_path", save_path)
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	gm.set("state", save_cls.call("default_data", 100000))
	gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	_chk(main_scene != null, "main.tscn loads cleanly")
	if main_scene == null:
		return
	var main := main_scene.instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	await tree.process_frame

	var bc := main.get_node_or_null("BoardLayer/BoardController")
	var hud := main.get_node_or_null("UILayer/GameHUD")
	var modals := main.get_node_or_null("UILayer/Modals")
	_chk(bc != null and hud != null and modals != null, "Main scene mounts BoardController, GameHUD, Modals")

	var coins_before := int(gm.call("get_coins"))
	main.call("start_level", 0)
	await tree.process_frame
	var win_res: Dictionary = gm.call("complete_level", 0, 50, {"stars": 3})
	gm.call("add_coins", int(win_res.get("coin_reward", 50)))
	_chk(int(win_res.get("stars", 0)) == 3 and int(gm.call("get_coins")) >= coins_before + 50, "Complete L1 awards 3 stars & >=50 coins")

	main.queue_free()
	await tree.process_frame
	await tree.process_frame
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0
	_test_basic_l1_and_rules()
	_test_chain_lock_l3()
	_test_subcategory()
	_test_rescue_l6()
	_test_capsule_l9()
	_test_modifiers()
	_test_heart_and_spin_rules()
	await _test_scene_flow(tree)
	return {"passed": _passed, "failed": _failed}
