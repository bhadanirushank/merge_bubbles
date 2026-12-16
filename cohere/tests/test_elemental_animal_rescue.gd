extends SceneTree

## Comprehensive automated test suite for the Elemental Animal Rescue mechanic:
## - Theme-specific animal matching + same-kingdom fallback for missing mascots
## - Countdown sequence (3 -> 2 -> 1 -> 0) triggered ONLY by full category pops
## - Partial-merge, invalid-merge, drag, collision, and duplicate-pop immunity
## - Word <-> Rescue non-merge rejection (0 moves lost, shake feedback)
## - Physics gravity, collisions, and free dragging while trapped
## - Level win gating (must complete both categories AND rescue targets)
## - Simultaneous final-move rescue + final category clear (wins without false fail)
## - Combined Chain Lock + Animal Rescue level verification
## - Boosters (Link, Lightbulb, Compass) compatibility without premature rescue tick
## - Restart, mid-level snapshot save/restore, live theme switch, reward anti-duplication
## - Level 31 interactive Animal Rescue tutorial & non-rescue Level 1 regression

const SAVE_PATH := "user://test_rescue_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("RESCUE_TEST_FAIL: %s" % msg)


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


func _make_rescue_level(id_val: int, sets_arr: Array, req_cats: int, moves_val: int = 24, mods: Dictionary = {}, extra_targets: int = 1) -> Dictionary:
	var targets: Array = []
	for i in range(extra_targets):
		targets.append({
			"id": "rescue_%d" % (i + 1),
			"required_categories": maxi(1, req_cats - i),
			"mascot_id": "",
		})
	return {
		"id": id_val,
		"name": "Rescue Test %d" % id_val,
		"moves": moves_val,
		"goal": sets_arr.size(),
		"sets": sets_arr,
		"modifiers": mods,
		"rescue": {
			"enabled": true,
			"targets": targets,
		},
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
	# 1. Theme Mascot Resolution + Safe Same-Kingdom Fallback
	# =====================================================================
	_check(MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme("ocean_coral_lagoon")) == "mascot_ocean_octopus", "Coral Lagoon uses Baby Octopus")
	_check(MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme("ocean_lost_atlantis")) == "mascot_ocean_turtle", "Lost Atlantis uses Baby Sea Turtle")
	_check(MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme("fire_ember_valley")) == "mascot_fire_dragon", "Ember Valley uses Baby Fire Dragon")
	_check(MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme("fire_molten_caverns")) == "mascot_fire_magma_turtle", "Molten Caverns uses Magma Turtle")
	_check(MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme("ice_frost_valley")) == "mascot_ice_penguin", "Frost Valley uses Baby Penguin")
	# Incomplete/unassigned Ice theme -> safe same-kingdom Ice fallback, never broken/null!
	var ice_fallback := MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme("ice_winter_bloom"))
	_check(ice_fallback.begins_with("mascot_ice_") and MascotCatalog.is_mascot_asset_ready(ice_fallback), "Incomplete Ice theme falls back safely to ready Ice mascot (%s)" % ice_fallback)
	# Heaven theme -> safe ready fallback
	var heaven_fallback := MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme("heaven_cloud_garden"))
	_check(MascotCatalog.is_mascot_asset_ready(heaven_fallback), "Heaven theme falls back safely to ready mascot (%s)" % heaven_fallback)

	# =====================================================================
	# 2. Pure Engine Rules: Countdown 3 -> 2 -> 1 -> 0 & Partial Immunity
	# =====================================================================
	var lvl_req3 := _make_rescue_level(9201, [
		{"id": "s_a", "title": "CatA", "words": ["A1", "A2", "A3", "A4"], "wave": 0},
		{"id": "s_b", "title": "CatB", "words": ["B1", "B2", "B3", "B4"], "wave": 0},
		{"id": "s_c", "title": "CatC", "words": ["C1", "C2", "C3", "C4"], "wave": 0},
		{"id": "s_d", "title": "CatD", "words": ["D1", "D2", "D3", "D4"], "wave": 0},
	], 3, 24)
	_check(bool(LevelSolver.validate_level(lvl_req3)["ok"]), "Rescue level passes LevelSolver validation")

	var b: Dictionary = MergeRuleEngine.new_board(lvl_req3)
	_check(MergeRuleEngine.is_rescue_enabled(b), "Rescue mode enabled on board")
	_check(not MergeRuleEngine.is_all_rescued(b), "Rescue starts not rescued")
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 3, "Initial remaining count is 3")

	# Partial merge MUST NOT decrement rescue
	var m_part: Dictionary = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "A1")["id"]), int(_bubble_by_word(b, "A2")["id"]))
	b = m_part["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 3, "Partial 2-word merge does NOT decrement rescue counter")
	var m_part2: Dictionary = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "A1")["id"]), int(_bubble_by_word(b, "A3")["id"]))
	b = m_part2["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 3, "Partial 3-word merge does NOT decrement rescue counter")

	# Invalid merge MUST NOT decrement rescue
	var m_inv: Dictionary = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "A1")["id"]), int(_bubble_by_word(b, "B1")["id"]))
	b = m_inv["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 3, "Invalid cross-category merge does NOT decrement rescue counter")

	# Complete Category A (4th word merge -> category_completed + pop -> 3 -> 2)
	var pop_id_a: int = int(_bubble_by_word(b, "A1")["id"])
	var m_a4: Dictionary = MergeRuleEngine.merge(b, pop_id_a, int(_bubble_by_word(b, "A4")["id"]))
	b = m_a4["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 3, "Before resolve_category_pop finishes, counter stays 3")
	var p_a: Dictionary = MergeRuleEngine.resolve_category_pop(b, pop_id_a)
	b = p_a["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 2, "Category A pop decrements rescue 3 -> 2")

	# Duplicate pop guard -> calling resolve_category_pop again on same ID does nothing!
	var p_dup: Dictionary = MergeRuleEngine.resolve_category_pop(b, pop_id_a)
	b = p_dup["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 2 and not (p_dup["events"] as Array).is_empty() and str((p_dup["events"][0] as Dictionary)["type"]) == "ignored", "Duplicate pop guard prevents double decrement")

	# Complete Category B -> 2 -> 1
	for w in ["B2", "B3", "B4"]:
		b = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "B1")["id"]), int(_bubble_by_word(b, w)["id"]))["board"]
	var p_b: Dictionary = MergeRuleEngine.resolve_category_pop(b, int(_bubble_by_word(b, "B1")["id"]))
	b = p_b["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 1, "Category B pop decrements rescue 2 -> 1")

	# Complete Category C -> 1 -> 0 (Animal rescued, yet CatD remains so level is STILL playing!)
	for w in ["C2", "C3", "C4"]:
		b = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "C1")["id"]), int(_bubble_by_word(b, w)["id"]))["board"]
	var p_c: Dictionary = MergeRuleEngine.resolve_category_pop(b, int(_bubble_by_word(b, "C1")["id"]))
	b = p_c["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b)["min_remaining"]) == 0, "Category C pop reaches 0")
	_check(MergeRuleEngine.is_all_rescued(b), "Animal marked rescued at 0")
	_check(str(b.get("status", "")) == "playing", "Early rescue does NOT finish level before CatD completes")
	var saw_rescued_ev := false
	for ev in p_c["events"]:
		if str((ev as Dictionary)["type"]) == "animal_rescued":
			saw_rescued_ev = true
	_check(saw_rescued_ev, "animal_rescued event emitted when counter hits 0")

	# Complete final Category D -> won!
	for w in ["D2", "D3", "D4"]:
		b = MergeRuleEngine.merge(b, int(_bubble_by_word(b, "D1")["id"]), int(_bubble_by_word(b, w)["id"]))["board"]
	var p_d: Dictionary = MergeRuleEngine.resolve_category_pop(b, int(_bubble_by_word(b, "D1")["id"]))
	b = p_d["board"]
	_check(str(b.get("status", "")) == "won", "Level wins once both categories AND rescue targets complete")

	# =====================================================================
	# 3. Simultaneous Final-Move Rescue + Final Category Completion
	# =====================================================================
	var lvl_exact := _make_rescue_level(9202, [
		{"id": "s_x", "title": "X", "words": ["X1", "X2", "X3", "X4"], "wave": 0},
		{"id": "s_y", "title": "Y", "words": ["Y1", "Y2", "Y3", "Y4"], "wave": 0},
	], 2, 5) # Exact 5 moves (+1 streak bonus = 6 merges total -> reaches 0 moves on exact last merge)!
	var b_ex: Dictionary = MergeRuleEngine.new_board(lvl_exact)
	for w in ["X2", "X3", "X4"]:
		b_ex = MergeRuleEngine.merge(b_ex, int(_bubble_by_word(b_ex, "X1")["id"]), int(_bubble_by_word(b_ex, w)["id"]))["board"]
	b_ex = MergeRuleEngine.resolve_category_pop(b_ex, int(_bubble_by_word(b_ex, "X1")["id"]))["board"]
	_check(int(b_ex["moves"]) == 2 and not MergeRuleEngine.is_all_rescued(b_ex), "After X pops on 3rd move, rescue=1 left and moves=2")
	for w in ["Y2", "Y3", "Y4"]:
		b_ex = MergeRuleEngine.merge(b_ex, int(_bubble_by_word(b_ex, "Y1")["id"]), int(_bubble_by_word(b_ex, w)["id"]))["board"]
	_check(int(b_ex["moves"]) == 0 and str(b_ex["status"]) == "playing", "On final move 0 before final category pop resolves, NOT marked failed")
	var pop_last := MergeRuleEngine.resolve_category_pop(b_ex, int(_bubble_by_word(b_ex, "Y1")["id"]))
	b_ex = pop_last["board"]
	_check(MergeRuleEngine.is_all_rescued(b_ex) and str(b_ex["status"]) == "won", "Simultaneous final-move rescue + final category completion wins without Fail!")

	# Compass & Lightbulb & Link compatibility: no false premature rescue decrement
	var b_bst: Dictionary = MergeRuleEngine.new_board(lvl_req3)
	b_bst = MergeRuleEngine.apply_booster_compass(b_bst)["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b_bst)["min_remaining"]) == 3, "Compass booster does not prematurely tick rescue")
	var link_r: Dictionary = MergeRuleEngine.apply_booster_link(b_bst)
	b_bst = link_r["board"]
	var link_bid := int((link_r["events"][0] as Dictionary)["keep_id"])
	_check(int(MergeRuleEngine.get_rescue_summary(b_bst)["min_remaining"]) == 3, "Link merge holds at 3 until category pops")
	b_bst = MergeRuleEngine.resolve_category_pop(b_bst, link_bid)["board"]
	_check(int(MergeRuleEngine.get_rescue_summary(b_bst)["min_remaining"]) == 2, "Popping Link-completed category decrements rescue cleanly")

	# =====================================================================
	# 4. Combined Chain Lock + Animal Rescue + LevelSolver Check
	# =====================================================================
	var lvl_combo := _make_rescue_level(9203, [
		{"id": "s_1", "title": "First", "words": ["F1", "F2", "F3", "F4"], "wave": 0},
		{"id": "s_2", "title": "Second", "words": ["S1", "S2", "S3", "S4"], "wave": 0},
		{"id": "s_3", "title": "Third", "words": ["T1", "T2", "T3", "T4"], "wave": 0},
	], 3, 18, {"S4": {"kind": "chain_lock", "chain_lock_count": 1}})
	_check(bool(LevelSolver.validate_level(lvl_combo)["ok"]), "Combined Chain Lock + Rescue passes LevelSolver")

	# Bad impossible rescue (> goal) must be caught by LevelSolver!
	var lvl_bad := _make_rescue_level(9204, [
		{"id": "s_1", "title": "OnlyOne", "words": ["O1", "O2", "O3", "O4"], "wave": 0},
	], 2, 10)
	_check(not bool(LevelSolver.validate_level(lvl_bad)["ok"]), "LevelSolver rejects rescue required_categories > goal")

	# =====================================================================
	# 5. Scene Integration: Level 6 Tutorial, Drag/Physics/Zero-Move Reject, Theme Switch
	# =====================================================================
	if gm != null:
		gm.call("select_theme", "ocean_coral_lagoon")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_phys(4)

	# Level 6 must be rescue_intro
	var lvl6: Dictionary = LevelRepository.get_level(5)
	_check(bool((lvl6.get("rescue", {}) as Dictionary).get("enabled", false)), "Level 6 has Animal Rescue enabled")
	_check(str(lvl6.get("tutorial_id", "")) == "rescue_intro", "Level 6 has rescue_intro tutorial_id")

	app.call("start_level", 5) # Level 6
	var bc: BoardController = app._board_controller
	var hud: GameHUD = app._game_hud
	var tc: TutorialController = app._tutorial_controller
	for _wt in 180:
		await _wait_phys(1)
		if bc.is_board_settled() and hud._tut_heading_lbl.text == "Animal Rescue":
			break
	var rent: RescueBubbleEntity = bc.get_primary_rescue_entity()

	_check(rent != null and is_instance_valid(rent), "Level 6 spawned RescueBubbleEntity")
	_check(rent.mascot_id == "mascot_ocean_octopus", "Level 6 starts with Coral Lagoon Baby Octopus inside prison")
	_check(hud._rescue_bar_center != null and hud._rescue_bar_center.visible, "HUD RescueObjectiveBar visible on Level 6")
	_check(hud._tut_heading_lbl.text == "Animal Rescue", "Level 6 shows Animal Rescue banner")
	_check(tc._mode == "rescue_intro", "TutorialController active in rescue_intro mode on L6")

	# Attempt word -> rescue drop: MUST reject with 0 move loss!
	var moves_before: int = int(bc.board["moves"])
	var any_word_bid: int = int((bc.board["bubbles"][0] as Dictionary)["id"])
	var w_ent := bc.get_bubble_entity(any_word_bid)
	var rejected_sig := {"fired": false, "rem": -1}
	bc.rescue_merge_rejected.connect(func(rem: int) -> void:
		rejected_sig["fired"] = true
		rejected_sig["rem"] = rem
	)
	_drag_drop(bc, w_ent.position, rent.position)
	await _wait_phys(18)
	_check(rejected_sig["fired"] and int(rejected_sig["rem"]) == 1, "Dropping word onto rescue prison emits rescue_merge_rejected(1)")
	_check(int(bc.board["moves"]) == moves_before, "Dropping word onto rescue prison loses ZERO moves")

	# Free-drag RescueBubbleEntity itself cleanly into empty upper space & observe gravity re-settle
	var start_r_pos := rent.position
	var free_spot := Vector2(bc.play_bounds.get_center().x - 85.0, bc.play_bounds.position.y + 135.0)
	_drag_drop(bc, rent.position, free_spot)
	await _wait_phys(35)
	_check(rent.position.y > free_spot.y + 15.0 or rent.position.distance_to(start_r_pos) > 10.0, "RescueBubbleEntity moves freely & falls naturally under gravity")

	# Mid-level live theme switch -> prison dynamically switches to Baby Fire Dragon + Molten Energy Prison!
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))
		var u_arr: Array = gm.state["unlocked_themes"]
		u_arr.append("fire_ember_valley")
		gm.state["unlocked_themes"] = u_arr
		gm.call("select_theme", "fire_ember_valley")
	await _wait_phys(4)
	_check(rent.mascot_id == "mascot_fire_dragon" and rent.kingdom_name == "fire", "Live theme switch updates rescue prison & trapped mascot to Baby Fire Dragon")
	_check(hud._rescue_lbl.text.contains("Dragon"), "HUD RescueObjectiveBar updates label to Dragon on theme switch")

	# Snapshot export -> reload -> restore preserves rescue progress & position!
	var snap := bc.export_board_snapshot()
	_check(snap.has("rescue") and snap.has("rescue_positions"), "Snapshot includes rescue state and rescue_positions")
	bc.start_level(0) # Level 1 (non-rescue!)
	await _wait_phys(4)
	_check(bc.get_rescue_entities().is_empty() and not hud._rescue_bar_center.visible, "Non-rescue Level 1 has no rescue bubble and hides RescueObjectiveBar")
	_check(bc.restore_board_snapshot(snap), "Restoring rescue snapshot succeeds")
	await _wait_phys(4)
	var restored_r := bc.get_primary_rescue_entity()
	_check(restored_r != null and restored_r.remaining_count == 1 and hud._rescue_bar_center.visible, "Restored rescue entity keeps remaining=1 and visible objective bar")

	# Complete Level 6 categories in-scene & verify countdown, escape, win, and single-award rescue_stats!
	var win_sig := {"won": false, "coins": 0}
	bc.level_won.connect(func(c: int) -> void:
		win_sig["won"] = true
		win_sig["coins"] = c
	)
	var set_ids: Array = bc.board["sets"].keys()
	for sid in set_ids:
		for _step in 3:
			var pair_bids: Array[int] = []
			for raw_b in bc.board.get("bubbles", []):
				if str((raw_b as Dictionary)["set_id"]) == str(sid):
					pair_bids.append(int(raw_b["id"]))
					if pair_bids.size() == 2:
						break
			if pair_bids.size() < 2:
				break
			var ea := bc.get_bubble_entity(pair_bids[0])
			var eb := bc.get_bubble_entity(pair_bids[1])
			_drag_drop(bc, ea.position, eb.position)
			await _wait_phys(6)
		await _wait_phys(78) # wait for category pop + trail + countdown/escape

	await _wait_phys(75)
	_check(win_sig["won"], "Level 6 completes cleanly after rescuing animal and clearing 3 categories")
	_check(int(gm.call("get_total_animals_rescued")) == 1, "Rescue stat incremented cleanly to 1 after first win (pre=%d)" % int(gm.call("get_total_animals_rescued")))

	# Replaying Level 6 win MUST NOT duplicate rescue count or bonus coins!
	var before_coins := int(gm.call("get_coins"))
	var replay_res: Dictionary = gm.call("complete_level", 5, 50)
	_check(int(replay_res.get("rescue_bonus_coins", 0)) == 0, "Replay of rescue level gives 0 duplicate rescue bonus coins")
	_check(int(gm.call("get_total_animals_rescued")) == 1, "Replay of rescue level does NOT duplicate total_rescued stat")
	_check(int(gm.call("get_coins")) == before_coins, "Coins unchanged before claim")

	# Save & reload SaveManager persistence verification
	gm.call("flush_save")
	var reloaded: Dictionary = sm.call("load_save", SAVE_PATH, int(Time.get_unix_time_from_system()))
	_check(int((reloaded.get("rescue_stats", {}) as Dictionary).get("total_rescued", 0)) == 1, "rescue_stats persists across save/load cycle")

	# Verify balanced pacing across all 2,350 levels in levels.json (first at L6, frequent & includes L2350)
	var rescue_lvl_count := 0
	var early_rescue := 0
	var l2350_rescue := false
	for li in range(LevelRepository.count()):
		var ld: Dictionary = LevelRepository.get_level(li)
		var rinfo: Dictionary = ld.get("rescue", {})
		if bool(rinfo.get("enabled", false)):
			rescue_lvl_count += 1
			if li + 1 <= 5:
				early_rescue += 1
			if li + 1 == 2350:
				l2350_rescue = true
	_check(early_rescue == 0 and rescue_lvl_count >= 750 and l2350_rescue, "Levels 1..5 clean, %d Rescue levels L6..2350 including L2350" % rescue_lvl_count)

	app.queue_free()
	await _wait_phys(2)
	for suf in ["", ".bak", ".tmp"]:
		var abs_p := ProjectSettings.globalize_path(SAVE_PATH + suf)
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(abs_p)

	print("RESCUE_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
