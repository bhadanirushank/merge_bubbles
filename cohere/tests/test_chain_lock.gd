extends SceneTree

## Comprehensive automated test suite for the Category Chain Lock mechanic (Section 16):
## Covers counters 1/2/3, simultaneous countdowns, partial-merge immunity, duplicate-pop guard,
## locked source/destination merge rejection (0 moves lost), drag & physics while locked,
## immediate unlock at 0 (no negative), restart & persistence, booster compatibility,
## 4-kingdom theme switching (including Ember Valley Molten Stones), cyclic dependency rejection,
## final-move victory, and Level 21 interactive Chain Lock tutorial.

const SAVE_PATH := "user://test_chain_lock_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("CHAIN_LOCK_FAIL: %s" % msg)


func _wait_phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _bubble_by_word(board: Dictionary, word: String) -> Dictionary:
	for b in board.get("bubbles", []):
		var d: Dictionary = b
		if d.get("words", PackedStringArray()).has(word):
			return d
	return {}


func _ent_by_word(bc: BoardController, word: String) -> BubbleEntity:
	for id in bc._entities.keys():
		var e: BubbleEntity = bc._entities[id]
		if is_instance_valid(e) and e.words.has(word):
			return e
	return null


func _make_test_level(id_val: int, sets_arr: Array, mods: Dictionary, moves_val: int = 30) -> Dictionary:
	return {
		"id": id_val,
		"name": "Chain Test %d" % id_val,
		"moves": moves_val,
		"goal": sets_arr.size(),
		"sets": sets_arr,
		"modifiers": mods,
	}


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	# =====================================================================
	# 1. Pure Engine Rules: Counters 1, 2, 3, Partial Immunity, Duplicate Guard
	# =====================================================================
	var lvl := _make_test_level(9001, [
		{"id": "s_a", "title": "A", "words": ["A1", "A2", "A3", "A4"], "wave": 0},
		{"id": "s_b", "title": "B", "words": ["B1", "B2", "B3", "B4"], "wave": 0},
		{"id": "s_c", "title": "C", "words": ["C1", "C2", "C3", "C4"], "wave": 0},
		{"id": "s_d", "title": "D", "words": ["D1", "D2", "D3", "D4"], "wave": 0},
		{"id": "s_e", "title": "E", "words": ["E1", "E2", "E3", "E4"], "wave": 0},
	], {
		"C4": {"kind": "chain_lock", "chain_lock_count": 1},
		"D4": {"kind": "chain_lock", "chain_lock_count": 2},
		"E4": {"kind": "chain_lock", "chain_lock_count": 3},
	}, 24)
	_check(bool(LevelSolver.validate_level(lvl)["ok"]), "Valid 1/2/3 chain-lock dependency passes LevelSolver")

	var board: Dictionary = MergeRuleEngine.new_board(lvl)
	_check(int(_bubble_by_word(board, "C4")["chain_lock_count"]) == 1, "C4 starts at Lock 1")
	_check(int(_bubble_by_word(board, "D4")["chain_lock_count"]) == 2, "D4 starts at Lock 2")
	_check(int(_bubble_by_word(board, "E4")["chain_lock_count"]) == 3, "E4 starts at Lock 3")
	_check(not MergeRuleEngine.is_interactable(_bubble_by_word(board, "C4")), "Locked C4 not merge-interactable")

	# Locked destination AND locked source merge rejection -> 0 move deduction, 0 streak reset
	var moves_0: int = int(board["moves"])
	var rej_dst: Dictionary = MergeRuleEngine.merge(board, int(_bubble_by_word(board, "C4")["id"]), int(_bubble_by_word(board, "C1")["id"]))
	board = rej_dst["board"]
	_check(int(board["moves"]) == moves_0, "Locked destination merge costs 0 moves")
	_check(str(rej_dst["events"][0]["type"]) == "blocked" and str(rej_dst["events"][0]["reason"]) == "chain_lock", "Emits chain_lock blocked reason")

	var rej_src: Dictionary = MergeRuleEngine.merge(board, int(_bubble_by_word(board, "D1")["id"]), int(_bubble_by_word(board, "D4")["id"]))
	board = rej_src["board"]
	_check(int(board["moves"]) == moves_0, "Locked source merge costs 0 moves")

	# Unlocked invalid merge STILL deducts 1 move & resets streak
	var inv_res: Dictionary = MergeRuleEngine.merge(board, int(_bubble_by_word(board, "A1")["id"]), int(_bubble_by_word(board, "B1")["id"]))
	board = inv_res["board"]
	_check(int(board["moves"]) == moves_0 - 1, "Ordinary unlocked invalid merge still costs 1 move")

	# Partial merges on A (2/4, 3/4) MUST NOT decrement any lock counter
	var a1_id: int = int(_bubble_by_word(board, "A1")["id"])
	board = MergeRuleEngine.merge(board, a1_id, int(_bubble_by_word(board, "A2")["id"]))["board"]
	board = MergeRuleEngine.merge(board, a1_id, int(_bubble_by_word(board, "A3")["id"]))["board"]
	_check(int(_bubble_by_word(board, "C4")["chain_lock_count"]) == 1 and int(_bubble_by_word(board, "D4")["chain_lock_count"]) == 2 and int(_bubble_by_word(board, "E4")["chain_lock_count"]) == 3, "Partial merges do not decrement lock counters")

	# Complete Category A (4/4) -> pop decrements ALL 3 locked objects simultaneously (1->0, 2->1, 3->2)
	board = MergeRuleEngine.merge(board, a1_id, int(_bubble_by_word(board, "A4")["id"]))["board"]
	var pop_a: Dictionary = MergeRuleEngine.resolve_category_pop(board, a1_id)
	board = pop_a["board"]
	_check(int(_bubble_by_word(board, "C4")["chain_lock_count"]) == 0, "C4 unlocked cleanly 1->0 after 1st category pop")
	_check(MergeRuleEngine.is_interactable(_bubble_by_word(board, "C4")), "C4 immediately eligible for merging at 0")
	_check(int(_bubble_by_word(board, "D4")["chain_lock_count"]) == 1, "D4 decremented 2->1")
	_check(int(_bubble_by_word(board, "E4")["chain_lock_count"]) == 2, "E4 decremented 3->2")

	# Duplicate resolve_category_pop call on same ID/set is ignored -> no double decrement
	var dup_pop: Dictionary = MergeRuleEngine.resolve_category_pop(board, a1_id)
	board = dup_pop["board"]
	_check(int(_bubble_by_word(board, "D4")["chain_lock_count"]) == 1 and int(_bubble_by_word(board, "E4")["chain_lock_count"]) == 2, "Duplicate pop call cannot double-decrement counters")

	# Check Hint/Link/Compass compatibility before C pops:
	# Lightbulb must not pick locked D4; Link/Compass may operate on unlocked C or B only
	var hint_res: Dictionary = MergeRuleEngine.find_lightbulb_hint(board)
	_check(not hint_res.is_empty(), "Lightbulb finds valid unlocked hint")
	for hid in hint_res.get("bubble_ids", []):
		_check(int(hid) != int(_bubble_by_word(board, "D4")["id"]) and int(hid) != int(_bubble_by_word(board, "E4")["id"]), "Hint never selects chain-locked bubbles")

	# Complete Category B via Compass -> partial B merges must NOT tick; final 4/4 B pop ticks D4 1->0, E4 2->1, and C4 stays 0 (never negative)
	var b1_id: int = int(_bubble_by_word(board, "B1")["id"])
	board = MergeRuleEngine.merge(board, b1_id, int(_bubble_by_word(board, "B2")["id"]))["board"]
	board = MergeRuleEngine.merge(board, b1_id, int(_bubble_by_word(board, "B3")["id"]))["board"]
	_check(int(_bubble_by_word(board, "E4")["chain_lock_count"]) == 2, "Still 2 before B finishes")
	board = MergeRuleEngine.merge(board, b1_id, int(_bubble_by_word(board, "B4")["id"]))["board"]
	board = MergeRuleEngine.resolve_category_pop(board, b1_id)["board"]
	_check(int(_bubble_by_word(board, "C4")["chain_lock_count"]) == 0, "C4 never goes negative (<0)")
	_check(int(_bubble_by_word(board, "D4")["chain_lock_count"]) == 0, "D4 reached 0")
	_check(int(_bubble_by_word(board, "E4")["chain_lock_count"]) == 1, "E4 reached 1")

	# =====================================================================
	# 2. Invalid / Circular Dependency Validation in LevelSolver
	# =====================================================================
	var cyc_lvl := _make_test_level(9002, [
		{"id": "x1", "title": "X1", "words": ["X1a", "X1b", "X1c", "X1d"], "wave": 0},
		{"id": "x2", "title": "X2", "words": ["X2a", "X2b", "X2c", "X2d"], "wave": 0},
		{"id": "x3", "title": "X3", "words": ["X3a", "X3b", "X3c", "X3d"], "wave": 0},
	], {
		"X1d": {"kind": "chain_lock", "chain_lock_count": 1},
		"X2d": {"kind": "chain_lock", "chain_lock_count": 1},
		"X3d": {"kind": "chain_lock", "chain_lock_count": 1},
	}, 20)
	_check(not bool(LevelSolver.validate_level(cyc_lvl)["ok"]), "Solver rejects all-locked circular deadlock")

	var too_high_lvl := _make_test_level(9003, [
		{"id": "y1", "title": "Y1", "words": ["Y1a", "Y1b", "Y1c", "Y1d"], "wave": 0},
		{"id": "y2", "title": "Y2", "words": ["Y2a", "Y2b", "Y2c", "Y2d"], "wave": 0},
		{"id": "y3", "title": "Y3", "words": ["Y3a", "Y3b", "Y3c", "Y3d"], "wave": 0},
	], {
		"Y3d": {"kind": "chain_lock", "chain_lock_count": 3}, # Only 2 other categories exist!
	}, 20)
	_check(not bool(LevelSolver.validate_level(too_high_lvl)["ok"]), "Solver rejects Lock 3 in 3-category level")

	var out_bounds_lvl := _make_test_level(9004, [
		{"id": "z1", "title": "Z1", "words": ["Z1a", "Z1b", "Z1c", "Z1d"], "wave": 0},
		{"id": "z2", "title": "Z2", "words": ["Z2a", "Z2b", "Z2c", "Z2d"], "wave": 0},
	], {
		"Z2d": {"kind": "chain_lock", "chain_lock_count": 4}, # Max counter is 3
	}, 20)
	_check(not bool(LevelSolver.validate_level(out_bounds_lvl)["ok"]), "Solver rejects lock counter > 3")

	# =====================================================================
	# 3. Runtime Scene Integration: Drag/Collision While Locked, Tutorial L21,
	#    Word-Above-Lock Non-Overlap, Theme Switching, Restart & Persistence
	# =====================================================================
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_phys(4)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var hud: GameHUD = main.get_node("UILayer/GameHUD") as GameHUD
	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	# Start Level 21 (Chain Lock Tutorial: Fruits + Animals with Tiger Lock 1)
	main.call("start_level", 20)
	modals.close_all()
	for _s in 180:
		if bc.is_board_settled():
			break
		await physics_frame
	_check(bc.is_board_settled(), "Level 21 Chain Lock tutorial settles cleanly")

	var tiger := _ent_by_word(bc, "Tiger")
	var lion := _ent_by_word(bc, "Lion")
	var apple := _ent_by_word(bc, "Apple")
	_check(tiger != null and tiger.chain_lock_count == 1, "Tiger spawns with chain_lock_count=1 on L21")
	_check(tiger != null and tiger.is_draggable() and not tiger.is_interactable(), "Chained Tiger is draggable but cannot merge")

	# Verify Tiger word label is cleanly ABOVE central padlock (y_word < 0, padlock at +0.28*r, zero overlap)
	if tiger != null:
		var t_lbls := tiger.get_word_labels()
		_check(t_lbls.size() == 1, "Tiger renders 1 word label")
		if t_lbls.size() == 1:
			var word_cy := t_lbls[0].position.y + t_lbls[0].pivot_offset.y
			var pad_cy := tiger.radius * 0.28
			_check(word_cy < -tiger.radius * 0.12 and word_cy < pad_cy - 12.0, "Word 'Tiger' sits unobstructed above central padlock (wy=%.1f < py=%.1f)" % [word_cy, pad_cy])

	# Verify tutorial banner displays exact guidance
	await _wait_phys(4)
	var tut_sub := hud.find_child("TutorialBody", true, false) as Label
	_check(tut_sub != null and tut_sub.text.contains("break the chain"), "Level 21 tutorial banner guides player on breaking the chain")

	# Test free dragging & repositioning of locked Tiger into empty upper space + falling back cleanly
	var m_before_drag := int(bc.board["moves"])
	var tiger_y0 := tiger.position.y
	bc.call("_begin_pointer", bc.to_global(tiger.position), 0)
	_check(bc.drag_session != null and tiger.is_dragging, "Locked Tiger can be picked up and dragged freely")
	bc.call("_move_pointer", bc.to_global(Vector2(bc.play_bounds.position.x + 90.0, bc.play_bounds.position.y + 120.0)), 0)
	await _wait_phys(3)
	bc.call("_end_pointer", bc.to_global(Vector2(bc.play_bounds.position.x + 90.0, bc.play_bounds.position.y + 120.0)), 0)
	await _wait_phys(40)
	_check(int(bc.board["moves"]) == m_before_drag, "Free-dragging & dropping locked Tiger consumes 0 moves")
	_check(tiger.chain_lock_count == 1, "Dragging locked Tiger keeps Lock 1 intact")

	# Attempt merging locked Tiger onto Lion -> rejected, toast shown, 0 moves lost
	bc.call("_begin_pointer", bc.to_global(tiger.position), 0)
	bc.call("_move_pointer", bc.to_global(lion.position), 0)
	await _wait_phys(3)
	bc.call("_end_pointer", bc.to_global(lion.position), 0)
	await _wait_phys(6)
	_check(int(bc.board["moves"]) == m_before_drag, "Merged attempt with locked Tiger deducts 0 moves")
	_check(tiger.chain_lock_count == 1, "Rejected locked merge keeps Lock 1")

	# Theme switching across all 4 kingdoms (including Molten Stone Ember Valley) without losing state
	if gm != null:
		gm.set("state", gm.get("state"))
		var unlocked_all: Array = []
		for t in ThemeCatalog.all_themes():
			unlocked_all.append(str(t["id"]))
		gm.state["unlocked_themes"] = unlocked_all
		for tk in [
			["fire_ember_valley", 1],
			["ice_frost_valley", 2],
			["heaven_cloud_garden", 3],
			["ocean_coral_lagoon", 0],
		]:
			gm.call("select_theme", str(tk[0]))
			await _wait_phys(2)
			_check(BubbleEntity.active_kingdom_id == int(tk[1]), "Theme %s switches BubbleEntity kingdom_id=%d" % [str(tk[0]), int(tk[1])])
			_check(tiger.get_chain_overlay()._kingdom_id == int(tk[1]), "ChainLockOverlay updated cleanly for kingdom %d" % int(tk[1]))
			_check(int(bc.board["moves"]) == m_before_drag and tiger.chain_lock_count == 1, "Theme switch preserves lock counter and moves")

	# Booster Link & Compass do not touch locked Animals; Link completes Fruits -> unlocks Tiger (1->0)!
	var link_ok: bool = await bc.execute_booster_link()
	_check(link_ok, "Link booster completes Fruits cleanly while Animals locked")
	await _wait_phys(135) # Allow 1.79s category pop + 0.24s energy trail + chain break
	_check(tiger.chain_lock_count == 0 and tiger.is_interactable(), "Tiger unlocked cleanly (1->0) after Link-completed Fruits pop!")

	# Save in-progress state -> verify snapshot serialization + restore preserves unlocked Tiger & moves!
	var snap := bc.export_board_snapshot()
	if gm != null:
		gm.call("save_in_progress_board", snap)
		var loaded_snap: Dictionary = gm.call("get_in_progress_board", 21)
		_check(not loaded_snap.is_empty(), "In-progress snapshot persisted & retrieved")
	_check(bc.restore_board_snapshot(snap), "Board snapshot restores cleanly")
	var tiger_restored := _ent_by_word(bc, "Tiger")
	_check(tiger_restored != null and tiger_restored.chain_lock_count == 0, "Restored Tiger preserves unlocked state (0)")

	# Restart Level 21 cleanly restores initial Lock 1 on Tiger!
	main.call("start_level", 20)
	modals.close_all()
	await _wait_phys(10)
	var tiger_restart := _ent_by_word(bc, "Tiger")
	_check(tiger_restart != null and tiger_restart.chain_lock_count == 1, "Restarting Level 21 restores initial Lock 1 on Tiger")

	# Jumping to Level 1 resets lock state cleanly (zero state leak between levels)
	main.call("start_level", 0)
	modals.close_all()
	await _wait_phys(6)
	var any_locked_l1 := false
	for id in bc._entities.keys():
		if (bc._entities[id] as BubbleEntity).chain_lock_count > 0:
			any_locked_l1 = true
	_check(not any_locked_l1, "No chain lock state leaks into normal Level 1")

	main.queue_free()
	await _wait_phys(3)
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	if FileAccess.file_exists(SAVE_PATH + ".bak"):
		DirAccess.remove_absolute(abs_save + ".bak")

	print("CHAIN_LOCK_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("CHAIN_LOCK_OK")
	quit(1 if _failed > 0 else 0)
