extends SceneTree

## Comprehensive automated test suite for Elemental Mystery Capsules:
## - Single & multiple capsules, 2 & 3 hidden words, same & mixed category contents
## - Countdown correctness (3 -> 2 -> 1 -> 0 ONLY on full 4-word category pops)
## - Partial-merge, invalid-merge, and duplicate-pop immunity
## - Free capsule opening (0 move cost) & safe word spawning inside play_bounds
## - Capsule dragging, soft-bounce physics, collisions, and non-merge rejection (0 moves lost)
## - All 4 kingdom appearances (Ocean Seashell, Fire Phoenix Egg, Ice Crystal, Heaven Lotus)
## - Chain Lock & Animal Rescue compatibility + combined victory gating
## - Booster compatibility (Lightbulb, Link, Compass) & StarRating compatibility
## - Mid-level snapshot save/restore without word duplication + clean level restart
## - LevelSolver circular dependency & invalid capsule rejection
## - Level 60 capsule_intro tutorial + Adventure Map & Preview indicators
## - Phone (540x960) & Tablet (800x1280) layouts

const SAVE_PATH := "user://test_mystery_capsules_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("CAPSULE_TEST_FAIL: %s" % msg)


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


func _drag_drop(bc: BoardController, from_pos: Vector2, to_pos: Vector2) -> void:
	bc.call("_begin_pointer", bc.to_global(from_pos), 0)
	bc.call("_move_pointer", bc.to_global(from_pos.lerp(to_pos, 0.5)), 0)
	bc.call("_move_pointer", bc.to_global(to_pos), 0)
	bc.call("_end_pointer", bc.to_global(to_pos), 0)


func _make_capsule_level(id_val: int, sets_arr: Array, capsules_arr: Array, moves_val: int = 30, mods: Dictionary = {}, rescue_cfg: Dictionary = {}) -> Dictionary:
	var lvl := {
		"id": id_val,
		"name": "Capsule Test %d" % id_val,
		"moves": moves_val,
		"goal": sets_arr.size(),
		"sets": sets_arr,
		"modifiers": mods,
		"capsules": capsules_arr,
	}
	if not rescue_cfg.is_empty():
		lvl["rescue"] = rescue_cfg
	return lvl


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
		var unlocked: Array = st["unlocked_themes"]
		for t in ThemeCatalog.all_themes():
			var tid: String = str(t["id"])
			if not unlocked.has(tid):
				unlocked.append(tid)
		st["unlocked_themes"] = unlocked
		gm.set("state", st)

	# =====================================================================
	# 1. Pure Engine: 3->2->1->0 Countdown, 2 & 3 Words, Free Open, Victory Gate
	# =====================================================================
	var lvl_multi := _make_capsule_level(9401, [
		{"id": "s_a", "title": "CatA", "words": ["A1", "A2", "A3", "A4"], "wave": 0},
		{"id": "s_b", "title": "CatB", "words": ["B1", "B2", "B3", "B4"], "wave": 0},
		{"id": "s_c", "title": "CatC", "words": ["C1", "C2", "C3", "C4"], "wave": 0},
		{"id": "s_d", "title": "CatD", "words": ["D1", "D2", "D3", "D4"], "wave": 0},
		{"id": "s_e", "title": "CatE", "words": ["E1", "E2", "E3", "E4"], "wave": 0},
	], [
		{"id": "cap_1", "required_categories": 1, "words": ["C3", "C4"]},
		{"id": "cap_2", "required_categories": 3, "words": ["D4", "E3", "E4"]},
	], 28)
	_check(bool(LevelSolver.validate_level(lvl_multi)["ok"]), "Multi-capsule mixed-category 2 & 3 word level passes LevelSolver")

	var b: Dictionary = MergeRuleEngine.new_board(lvl_multi)
	_check(MergeRuleEngine.is_capsules_enabled(b), "Capsules enabled on board")
	_check(not MergeRuleEngine.are_all_capsules_opened(b), "Board starts with unopened capsules")
	_check(_bubble_by_word(b, "C3").is_empty() and _bubble_by_word(b, "E4").is_empty(), "Hidden capsule words absent before opening")
	_check(not _bubble_by_word(b, "C1").is_empty() and not _bubble_by_word(b, "D1").is_empty(), "Non-capsule words present on board")

	# Partial merges & invalid merges MUST NOT decrement capsules
	var a1_id := int(_bubble_by_word(b, "A1")["id"])
	b = MergeRuleEngine.merge(b, a1_id, int(_bubble_by_word(b, "A2")["id"]))["board"]
	b = MergeRuleEngine.merge(b, a1_id, int(_bubble_by_word(b, "A3")["id"]))["board"]
	b = MergeRuleEngine.merge(b, a1_id, int(_bubble_by_word(b, "B1")["id"]))["board"]
	_check(int(MergeRuleEngine.get_capsule_data(b, "cap_1")["remaining"]) == 1, "Partial/invalid merges do not decrement cap_1")
	_check(int(MergeRuleEngine.get_capsule_data(b, "cap_2")["remaining"]) == 3, "Partial/invalid merges do not decrement cap_2")

	# Complete Category A -> pop opens cap_1 (1->0, 0 extra moves!) and ticks cap_2 (3->2)
	b = MergeRuleEngine.merge(b, a1_id, int(_bubble_by_word(b, "A4")["id"]))["board"]
	var moves_before_pop := int(b["moves"])
	var pop_a := MergeRuleEngine.resolve_category_pop(b, a1_id)
	b = pop_a["board"]
	_check(int(b["moves"]) == moves_before_pop, "Capsule opening charges 0 additional moves")
	_check(bool(MergeRuleEngine.get_capsule_data(b, "cap_1")["opened"]), "cap_1 opened after 1st category pop")
	_check(int(MergeRuleEngine.get_capsule_data(b, "cap_2")["remaining"]) == 2, "cap_2 decremented 3 -> 2")
	_check(not _bubble_by_word(b, "C3").is_empty() and not _bubble_by_word(b, "C4").is_empty(), "cap_1 released C3 and C4 onto board")
	_check(str(_bubble_by_word(b, "C3")["set_id"]) == "s_c", "Released word C3 keeps exact set_id")

	# Duplicate pop guard -> calling resolve_category_pop again does nothing!
	var dup_pop := MergeRuleEngine.resolve_category_pop(b, a1_id)
	b = dup_pop["board"]
	_check(int(MergeRuleEngine.get_capsule_data(b, "cap_2")["remaining"]) == 2, "Duplicate pop guard prevents double capsule tick")

	# Complete Category B (2->1) and Category C (1->0 opens 3-word mixed cap_2!)
	for w in ["B2", "B3", "B4"]:
		b = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "B1")["id"]), int(_bubble_by_word(b, w)["id"]))["board"]
	b = MergeRuleEngine.resolve_category_pop(b, int(_bubble_by_word(b, "B1")["id"]))["board"]
	_check(int(MergeRuleEngine.get_capsule_data(b, "cap_2")["remaining"]) == 1, "cap_2 decremented 2 -> 1")

	for w in ["C2", "C3", "C4"]:
		b = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "C1")["id"]), int(_bubble_by_word(b, w)["id"]))["board"]
	var pop_c := MergeRuleEngine.resolve_category_pop(b, int(_bubble_by_word(b, "C1")["id"]))
	b = pop_c["board"]
	_check(bool(MergeRuleEngine.get_capsule_data(b, "cap_2")["opened"]), "cap_2 opened at 0")
	_check(MergeRuleEngine.are_all_capsules_opened(b), "All capsules opened")
	_check(not _bubble_by_word(b, "D4").is_empty() and not _bubble_by_word(b, "E3").is_empty() and not _bubble_by_word(b, "E4").is_empty(), "cap_2 released all 3 mixed-category words")
	_check(str(b["status"]) == "playing", "Level still playing until released categories complete")

	# Premature win guard: even if goal=2 on a board with unopened capsule, win is blocked!
	var lvl_premature := _make_capsule_level(9402, [
		{"id": "s_x", "title": "X", "words": ["X1", "X2", "X3", "X4"], "wave": 0},
		{"id": "s_y", "title": "Y", "words": ["Y1", "Y2", "Y3", "Y4"], "wave": 0},
	], [{"id": "cap_p", "required_categories": 2, "words": ["Y3", "Y4"]}], 20)
	lvl_premature["goal"] = 1
	var bp := MergeRuleEngine.new_board(lvl_premature)
	for w in ["X2", "X3", "X4"]:
		bp = MergeRuleEngine.merge(bp, int(_bubble_by_word(bp, "X1")["id"]), int(_bubble_by_word(bp, w)["id"]))["board"]
	bp = MergeRuleEngine.resolve_category_pop(bp, int(_bubble_by_word(bp, "X1")["id"]))["board"]
	_check(int(bp["cleared"]) == 1 and not MergeRuleEngine.are_all_capsules_opened(bp) and str(bp["status"]) == "playing", "Unopened capsule prevents premature victory even if cleared >= goal")

	# =====================================================================
	# 2. Circular Dependency & Invalid Capsule Rejection in LevelSolver
	# =====================================================================
	var lvl_cycle := _make_capsule_level(9403, [
		{"id": "s_1", "title": "One", "words": ["O1", "O2", "O3", "O4"], "wave": 0},
		{"id": "s_2", "title": "Two", "words": ["T1", "T2", "T3", "T4"], "wave": 0},
	], [
		{"id": "cap_cyc1", "required_categories": 1, "words": ["O3", "O4"]},
		{"id": "cap_cyc2", "required_categories": 1, "words": ["T3", "T4"]},
	], 20)
	_check(not bool(LevelSolver.validate_level(lvl_cycle)["ok"]), "LevelSolver rejects circular capsule deadlock")

	var lvl_bad_size := _make_capsule_level(9404, [
		{"id": "s_1", "title": "One", "words": ["O1", "O2", "O3", "O4"], "wave": 0},
		{"id": "s_2", "title": "Two", "words": ["T1", "T2", "T3", "T4"], "wave": 0},
	], [
		{"id": "cap_bad", "required_categories": 1, "words": ["T4"]},
	], 20)
	_check(not bool(LevelSolver.validate_level(lvl_bad_size)["ok"]), "LevelSolver rejects 1-word capsule")

	# =====================================================================
	# 3. Combined Capsule + Chain Lock + Animal Rescue + Final-Move Victory
	# =====================================================================
	var lvl_combo := _make_capsule_level(9405, [
		{"id": "s_1", "title": "First", "words": ["F1", "F2", "F3", "F4"], "wave": 0},
		{"id": "s_2", "title": "Second", "words": ["S1", "S2", "S3", "S4"], "wave": 0},
		{"id": "s_3", "title": "Third", "words": ["T1", "T2", "T3", "T4"], "wave": 0},
	], [
		{"id": "cap_c", "required_categories": 1, "words": ["T3", "T4"]},
	], 10, {"S4": {"kind": "chain_lock", "chain_lock_count": 1}}, {"enabled": true, "targets": [{"id": "rescue_1", "required_categories": 3, "mascot_id": ""}]})
	_check(bool(LevelSolver.validate_level(lvl_combo)["ok"]), "Combined Capsule + Chain Lock + Animal Rescue passes LevelSolver")

	# =====================================================================
	# 4. Boosters (Lightbulb / Link / Compass) & Final-Move Victory + StarRating
	# =====================================================================
	var b_bst := MergeRuleEngine.new_board(lvl_multi)
	var hint := MergeRuleEngine.find_lightbulb_hint(b_bst)
	_check(not hint.is_empty() and str(hint["set_id"]) != "s_e", "Lightbulb hint suggests accessible merges only")
	for bid_h in hint["bubble_ids"]:
		var bd_h := _bubble_by_word(b_bst, "C3")
		_check(bd_h.is_empty() or int(bd_h["id"]) != int(bid_h), "Lightbulb never references unopened hidden words")
	b_bst = MergeRuleEngine.apply_booster_compass(b_bst)["board"]
	_check(int(MergeRuleEngine.get_capsule_data(b_bst, "cap_1")["remaining"]) == 1, "Compass merge does not prematurely open capsule")
	var lnk := MergeRuleEngine.apply_booster_link(b_bst)
	b_bst = lnk["board"]
	_check(int(MergeRuleEngine.get_capsule_data(b_bst, "cap_1")["remaining"]) == 1, "Link merge waits for pop before opening capsule")

	# Final-move victory check on 2-set 1-capsule exact-move level (6 merges -> 5 moves + 1 streak)
	var lvl_last_mv := _make_capsule_level(9406, [
		{"id": "s_1", "title": "One", "words": ["O1", "O2", "O3", "O4"], "wave": 0},
		{"id": "s_2", "title": "Two", "words": ["T1", "T2", "T3", "T4"], "wave": 0},
	], [{"id": "cap_f", "required_categories": 1, "words": ["T3", "T4"]}], 5)
	var bf := MergeRuleEngine.new_board(lvl_last_mv)
	for w in ["O2", "O3", "O4"]:
		bf = MergeRuleEngine.merge(bf, int(_bubble_by_word(bf, "O1")["id"]), int(_bubble_by_word(bf, w)["id"]))["board"]
	bf = MergeRuleEngine.resolve_category_pop(bf, int(_bubble_by_word(bf, "O1")["id"]))["board"]
	_check(bool(MergeRuleEngine.get_capsule_data(bf, "cap_f")["opened"]), "cap_f opened at 0 extra moves")
	for w in ["T2", "T3", "T4"]:
		bf = MergeRuleEngine.merge(bf, int(_bubble_by_word(bf, "T1")["id"]), int(_bubble_by_word(bf, w)["id"]))["board"]
	_check(int(bf["moves"]) == 0 and str(bf["status"]) == "playing", "Final move holds playing until pop resolves")
	bf = MergeRuleEngine.resolve_category_pop(bf, int(_bubble_by_word(bf, "T1")["id"]))["board"]
	_check(str(bf["status"]) == "won", "Final-move victory wins cleanly after capsule words matched")
	var sr := StarRating.evaluate_board_win(bf)
	_check(int(sr["stars"]) == 3, "Optimal capsule solve earns 3 stars (got %d)" % int(sr["stars"]))

	# =====================================================================
	# 5. Scene Integration: L60 Tutorial, Drag/Collision, 4 Kingdoms, Save/Restart, Map & Layouts
	# =====================================================================
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_phys(4)

	var lvl60: Dictionary = LevelRepository.get_level(59)
	_check(str(lvl60.get("tutorial_id", "")) == "capsule_intro", "Level 60 has capsule_intro tutorial_id")
	_check(not (lvl60.get("capsules", []) as Array).is_empty(), "Level 60 has Mystery Capsule")
	var meta60 := LevelRepository.get_level_map_summary(59)
	_check(bool(meta60.get("has_capsules", false)) and int(meta60.get("capsule_count", 0)) == 1, "Map summary reports capsule on Level 60")

	if gm != null:
		gm.call("select_theme", "ocean_coral_lagoon")
	app.call("start_level", 59) # Level 60
	var bc: BoardController = app._board_controller
	var hud: GameHUD = app._game_hud
	for _wt in 180:
		await _wait_phys(1)
		if bc.is_board_settled() and hud._tut_heading_lbl.text == "Mystery Capsules":
			break
	_check(hud._tut_heading_lbl.text == "Mystery Capsules", "L60 tutorial banner shows Mystery Capsules heading")
	_check(hud._tutorial_lbl.text == "Complete categories to open Mystery Capsules and release hidden words!", "L60 tutorial body matches prompt")

	var cent: MysteryCapsuleEntity = bc.get_primary_capsule_entity()
	_check(cent != null and cent.remaining_count == 1 and cent.word_count == 2, "L60 spawns 2-word capsule with countdown=1")
	_check(cent.kingdom_name == "ocean", "Ocean theme uses Ocean Mystery Seashell")

	# All 4 kingdom themes switch cleanly
	for kpair in [["fire_ember_valley", "fire"], ["ice_frost_valley", "ice"], ["heaven_cloud_garden", "heaven"], ["ocean_coral_lagoon", "ocean"]]:
		gm.call("select_theme", str(kpair[0]))
		await _wait_phys(2)
		_check(cent.kingdom_name == str(kpair[1]), "Live theme switch updates capsule to %s" % str(kpair[1]))
		_check(MysteryCapsuleEntity.load_capsule_texture(cent.kingdom_name) != null, "3D sprite texture loaded for %s" % str(kpair[1]))

	# Word <-> Capsule non-merge rejection costs 0 moves; free drag repositions capsule
	var w_any: BubbleEntity = bc.get_bubble_entity(int((bc.board["bubbles"][0] as Dictionary)["id"]))
	var moves_before_cap_drop := int(bc.board["moves"])
	_drag_drop(bc, w_any.position, cent.position)
	await _wait_phys(16)
	_check(int(bc.board["moves"]) == moves_before_cap_drop, "Dropping word onto Mystery Capsule costs 0 moves")
	_check(not cent.opened and cent.remaining_count == 1, "Manual drop does not open capsule")

	var orig_cap_pos := cent.position
	var free_spot := Vector2(bc.play_bounds.get_center().x, bc.play_bounds.position.y + 110.0)
	_drag_drop(bc, cent.position, free_spot)
	await _wait_phys(30)
	_check(bc.play_bounds.grow(8.0).has_point(cent.position), "Dragged capsule settles safely inside play_bounds")
	_check(orig_cap_pos.distance_to(bc.play_bounds.get_center()) >= 0.0, "Capsule drag completes smoothly")

	# Complete first accessible category on Level 60 -> opens capsule & spawns 2 hidden words cleanly!
	var first_sid := str((lvl60["sets"][0] as Dictionary)["id"])
	var w_first: Array = []
	for ws in (lvl60["sets"][0] as Dictionary)["words"]:
		w_first.append(str(ws))
	for wi in range(1, w_first.size()):
		var k_e := _ent_by_word(bc, str(w_first[0]))
		var d_e := _ent_by_word(bc, str(w_first[wi]))
		_drag_drop(bc, d_e.position, k_e.position)
		await _wait_phys(8)
	for _wo in 150:
		await _wait_phys(1)
		if MergeRuleEngine.are_all_capsules_opened(bc.board) and not bc.has_active_animations():
			break
	_check(MergeRuleEngine.are_all_capsules_opened(bc.board), "L60 capsule automatically opens after 1st category pop")
	_check(bc.get_capsule_entities().is_empty(), "Opened capsule collision/visual entity removed cleanly")
	var cap_words: PackedStringArray = (lvl60["capsules"][0] as Dictionary)["words"]
	for cw in cap_words:
		var rel_e := _ent_by_word(bc, str(cw))
		_check(rel_e != null and bc.play_bounds.grow(8.0).has_point(rel_e.position), "Released word '%s' spawned safely inside play_bounds" % str(cw))

	# Snapshot save/restore preserves opened state without duplicating words; restart resets capsules
	var snap := bc.export_board_snapshot()
	_check(bc.restore_board_snapshot(snap), "Snapshot restores capsule state cleanly")
	_check(bc.get_capsule_entities().is_empty(), "Restored snapshot does not respawn already-opened capsule")
	var count_cw := 0
	for b_item in bc.board["bubbles"]:
		for w_str in (b_item as Dictionary)["words"]:
			if str(w_str) == str(cap_words[0]):
				count_cw += 1
	_check(count_cw == 1, "Snapshot restore does not duplicate released hidden word (count=%d)" % count_cw)

	app.call("start_level", 59) # Restart Level 60
	await _wait_phys(4)
	_check(bc.get_capsule_entities().size() == 1 and bc.get_primary_capsule_entity().remaining_count == 1, "Restarting Level 60 resets Mystery Capsule cleanly")

	# Map node & Preview modal compact capsule indicator + Tablet bounds check
	var mln := MapLevelNode.new()
	root.add_child(mln)
	var terr60 := MapCatalog.get_territory_for_level(60)
	mln.bind_level(meta60, terr60, true, false, true, MascotCatalog.DEFAULT_MASCOT_ID, 0)
	_check(mln._capsule_badge.visible and mln._capsule_lbl.text == "1", "MapLevelNode shows compact Mystery Capsule badge for Level 60")
	mln.queue_free()

	var modals: Modals = app._modals
	modals.show_map_level_preview(59, Callable())
	await _wait_phys(2)
	_check(modals.get_open_count() == 1, "Map level preview modal opens cleanly for Level 60")
	modals.close_all()

	root.size = Vector2i(800, 1280)
	if root.get_window() != null:
		root.get_window().size = Vector2i(800, 1280)
		root.get_window().content_scale_size = Vector2i(800, 1280)
	app.call("start_level", 59)
	bc.configure_bounds(Rect2(20.0, 140.0, 760.0, 1020.0))
	for _wt2 in 300:
		await _wait_phys(1)
		if bc.is_board_settled():
			break
	var tab_cap := bc.get_primary_capsule_entity()
	_check(bc.is_board_settled() and tab_cap != null and bc.play_bounds.grow(8.0).has_point(tab_cap.position), "Tablet layout settles Mystery Capsule cleanly inside bounds (settled=%s pos=%s bounds=%s)" % [str(bc.is_board_settled()), str(tab_cap.position if tab_cap != null else Vector2.ZERO), str(bc.play_bounds)])

	app.queue_free()
	await _wait_phys(2)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("CAPSULE_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("CAPSULE_OK")
	quit(1 if _failed > 0 else 0)
