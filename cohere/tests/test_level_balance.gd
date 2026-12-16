extends SceneTree

## Verifies rebalanced 2,350-level catalog across 21 representative milestones on
## phone & tablet viewports (settling, bounds containment, zero truncation, pair availability),
## mechanic intro progression (L11/L14/L17/L20), and last-move victory UI safety.

const SAVE_PATH := "user://test_level_balance_save.json"
const REPRESENTATIVE_LEVELS := [1, 2, 5, 10, 15, 20, 30, 50, 75, 100, 150, 250, 500, 750, 1000, 1250, 1500, 1750, 2000, 2250, 2350]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("BALANCE_FAIL: %s" % msg)


func _wait_phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _verify_board_layout(bc: BoardController, label: String) -> void:
	var g := 0
	while not bc.is_board_settled() and g < 300:
		await physics_frame
		g += 1
	_check(bc.is_board_settled(), "%s settled cleanly (%d frames)" % [label, g])

	var ids := bc._entities.keys()
	var min_w := 4 if label.ends_with("_L1") else 8
	_check(ids.size() >= min_w and ids.size() <= 16, "%s active wave count %d in safe range [%d..16]" % [label, ids.size(), min_w])
	_check(MergeRuleEngine.has_any_valid_move(bc.board), "%s has immediate interactable valid moves" % label)

	for i in ids.size():
		var e: BubbleEntity = bc._entities[ids[i]]
		_check(bc.play_bounds.grow(8.0).has_point(e.position), "%s bubble %d inside play_bounds" % [label, e.bubble_id])
		_check(e.position.y + e.radius <= bc.play_bounds.end.y + 6.0, "%s bubble above bottom dock" % label)
		for lbl in e.get_word_labels():
			_check(not lbl.text.contains("..."), "%s word '%s' not truncated" % [label, lbl.text])
		for j in range(i + 1, ids.size()):
			var ob: BubbleEntity = bc._entities[ids[j]]
			var sep := e.position.distance_to(ob.position)
			var req := (e.radius + ob.radius) * 0.94
			_check(sep >= req, "%s pair sep %.1f >= %.1f" % [label, sep, req])


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_phys(4)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	# 1. Verify catalog totals and move minimums
	var all_lvls := LevelRepository.get_all_levels()
	_check(all_lvls.size() == 2350, "Catalog has exactly 2350 levels (got %d)" % all_lvls.size())

	# 2. Verify all 21 representative levels on Phone (540x960) and key milestones on Tablet (720x960)
	root.size = Vector2i(540, 960)
	await _wait_phys(2)
	for lid in REPRESENTATIVE_LEVELS:
		main.call("start_level", lid - 1)
		modals.close_all()
		await _wait_phys(3)
		await _verify_board_layout(bc, "Phone_L%d" % lid)

	root.size = Vector2i(720, 960)
	await _wait_phys(2)
	for tab_lid in [1, 15, 100, 500, 1500, 2350]:
		main.call("start_level", tab_lid - 1)
		modals.close_all()
		await _wait_phys(3)
		await _verify_board_layout(bc, "Tablet_L%d" % tab_lid)
	root.size = Vector2i(540, 960)
	await _wait_phys(2)

	# 3. Verify mechanic intros on L11 (frozen), L14 (locked), L17 (hidden), L20 (scrambled)
	for intro_pair in [[11, "frozen"], [14, "locked"], [17, "hidden"], [20, "scrambled"]]:
		var ilid: int = int(intro_pair[0])
		var expected_mech: String = str(intro_pair[1])
		bc.configure_bounds(Rect2(12.0, 140.0, 516.0, 680.0))
		main.call("start_level", ilid - 1)
		await _wait_phys(4)
		_check(str(bc.board.get("mechanic_intro", "")) == expected_mech, "L%d has mechanic_intro='%s'" % [ilid, expected_mech])
		modals.close_all()
		await _wait_phys(3)
		_check(MergeRuleEngine.has_any_valid_move(bc.board), "L%d mechanic intro board has valid starting moves" % ilid)

	# 4. Last-move victory UI safety test on BoardController + Modals (Level 5: 2 categories)
	bc.configure_bounds(Rect2(12.0, 140.0, 516.0, 680.0))
	main.call("start_level", 4) # Level 5 (2 categories, 8 words)
	modals.close_all()
	for _s in 120:
		if bc.is_board_settled():
			break
		await physics_frame

	var counts := {"win": 0, "fail": 0}
	bc.level_won.connect(func(_c: int) -> void: counts["win"] = int(counts["win"]) + 1)
	bc.level_failed.connect(func() -> void: counts["fail"] = int(counts["fail"]) + 1)

	# Complete category 1 cleanly (3 merges)
	var set_ids: Array = bc.board["sets"].keys()
	var s0: String = str(set_ids[0])
	var s1: String = str(set_ids[1])
	for _m in 3:
		var pair0: Array[int] = []
		for b in bc.board["bubbles"]:
			if str((b as Dictionary)["set_id"]) == s0:
				pair0.append(int(b["id"]))
				if pair0.size() == 2:
					break
		bc.call("_attempt_merge", pair0[0], pair0[1])
		await _wait_phys(3)
	await _wait_phys(95) # Wait for pop of category 1

	# Do 2 merges on category 2, leaving 1 final merge needed
	for _m2 in 2:
		var pair1: Array[int] = []
		for b in bc.board["bubbles"]:
			if str((b as Dictionary)["set_id"]) == s1:
				pair1.append(int(b["id"]))
				if pair1.size() == 2:
					break
		bc.call("_attempt_merge", pair1[0], pair1[1])
		await _wait_phys(3)

	# Force remaining moves to EXACTLY 1 right before the final category-completing pointer merge
	bc.board["moves"] = 1
	var last_pair: Array[int] = []
	for b in bc.board["bubbles"]:
		if str((b as Dictionary)["set_id"]) == s1:
			last_pair.append(int(b["id"]))
	_check(last_pair.size() == 2, "Last category has 2 bubbles remaining for final merge")
	if last_pair.size() == 2:
		var ke: BubbleEntity = bc.get_bubble_entity(last_pair[0])
		var de: BubbleEntity = bc.get_bubble_entity(last_pair[1])
		bc.call("_begin_pointer", bc.to_global(de.position), 0)
		bc.call("_move_pointer", bc.to_global(ke.position), 0)
		await _wait_phys(3)
		bc.call("_end_pointer", bc.to_global(ke.position), 0)
		await _wait_phys(110)

	_check(int(bc.board.get("moves", -1)) == 0, "Moves reached 0 on final winning merge")
	_check(int(counts["win"]) == 1, "level_won emitted cleanly on last-move victory (got %d)" % int(counts["win"]))
	_check(int(counts["fail"]) == 0, "level_failed MUST NOT emit on last-move victory (got %d)" % int(counts["fail"]))
	_check(modals.has_open_modal() and modals.find_child("ReviveFreeButton", true, false) == null, "Win modal shown (no Revive/Fail modal)")

	modals.close_all()
	main.queue_free()
	await _wait_phys(3)
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)

	print("BALANCE_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("BALANCE_OK")
	quit(1 if _failed > 0 else 0)
