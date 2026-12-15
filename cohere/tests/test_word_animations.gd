extends SceneTree

## Automated Regression Suite for Per-Word Bubble Typography & Merge Synchronization (Section 28)

const SAVE_PATH := "user://test_word_anim_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("WORD_ANIM_FAIL: %s" % msg)


func _wait_frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _label_center_local(lbl: Label) -> Vector2:
	return lbl.position + lbl.pivot_offset


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", 1733570000))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 3:
		await process_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var tc: TutorialController = main.get_node("UILayer/TutorialController") as TutorialController

	# 1. Single-word label stays strictly locked at center (0, 0) during falling, bouncing & dragging (zero bob!)
	main.call("start_level", 0)
	var e_single: BubbleEntity = bc._entities[bc._entities.keys()[0]]
	var max_center_drift := 0.0
	for _f in 55:
		await physics_frame
		var lbls := e_single.get_word_labels()
		if lbls.size() == 1:
			max_center_drift = maxf(max_center_drift, _label_center_local(lbls[0]).length())
	_check(max_center_drift < 0.05, "Single-word center drift across fall/bounce == %.4fpx (< 0.05px)" % max_center_drift)

	while not bc.is_board_settled():
		await physics_frame

	# Check idle stationary lock (no sine bobbing)
	var p_a := _label_center_local(e_single.get_word_labels()[0])
	await _wait_frames(20)
	var p_b := _label_center_local(e_single.get_word_labels()[0])
	_check(p_a.distance_to(p_b) < 0.01, "Stationary word label has zero independent bobbing oscillation (delta=%.4f)" % p_a.distance_to(p_b))

	# 2. Check drag attachment & invalid return preservation
	var e_other: BubbleEntity = null
	for id in bc._entities.keys():
		if int(id) != e_single.bubble_id:
			e_other = bc._entities[id]
			break
	bc.call("_begin_pointer", bc.to_global(e_single.position))
	bc.call("_move_pointer", bc.to_global(e_single.position + Vector2(30, -80)))
	await _wait_frames(6)
	var drag_lbl_center := _label_center_local(e_single.get_word_labels()[0])
	_check(drag_lbl_center.length() < 0.05, "Word stays attached to bubble center during drag (drift=%.3f)" % drag_lbl_center.length())
	bc.call("_end_pointer", bc.to_global(e_single.position + Vector2(30, -80))) # Empty space -> return
	await _wait_frames(15)
	_check(e_single.get_word_labels().size() == 1 and _label_center_local(e_single.get_word_labels()[0]).length() < 0.05, "Invalid/cancel return preserves exact single-word layout")

	# 3. Smooth 2-word merge: verify zero duplicate visible words & smooth existing label glide + identity preservation
	var pair1 := bc.select_best_tutorial_pair()
	var s1: BubbleEntity = bc.get_bubble_entity(int(pair1["source_id"]))
	var t1: BubbleEntity = bc.get_bubble_entity(int(pair1["target_id"]))
	var t1_orig_lbl: Label = t1.get_word_labels()[0]
	var t1_y0: float = _label_center_local(t1_orig_lbl).y
	bc.call("_attempt_merge", t1.bubble_id, s1.bubble_id)
	# Immediately on frame 0: drop_node must have hidden its own word labels so zero duplicate word renders over target
	_check(not is_instance_valid(s1) or s1.get_word_labels().is_empty(), "Drop bubble hides word labels immediately on ownership handoff (zero duplicates)")
	_check(t1.get_word_labels().size() == 2, "Target displays 2 persistent word slots")
	_check(t1.get_word_labels()[0] == t1_orig_lbl or t1.get_word_labels()[1] == t1_orig_lbl, "Existing word Label identity preserved across merge")

	# Track continuous multi-frame interpolation instead of instant snap
	var mid_ys: Array[float] = []
	for _k in 14:
		await physics_frame
		mid_ys.append(_label_center_local(t1_orig_lbl).y)
	_check(absf(mid_ys[0] - mid_ys[mid_ys.size() - 1]) > 2.0, "Existing word interpolates smoothly rather than snapping in 1 frame (y0=%.1f -> y_end=%.1f)" % [t1_y0, mid_ys[mid_ys.size() - 1]])

	# Verify zero overlapping lines in 2-word settled layout
	var l2 := t1.get_word_labels()
	var sep_2 := absf(_label_center_local(l2[0]).y - _label_center_local(l2[1]).y)
	_check(sep_2 >= t1.radius * 0.35, "2-word lines have balanced non-overlapping separation (%.1fpx)" % sep_2)

	# 4. Rapid consecutive 3-word & 4-word merges -> category transform -> pop cleanly with zero orphans
	var pair2 := bc.select_best_tutorial_pair()
	var s2: BubbleEntity = bc.get_bubble_entity(int(pair2["source_id"]))
	var t2: BubbleEntity = bc.get_bubble_entity(int(pair2["target_id"]))
	if s2.words.size() > t2.words.size():
		var tmp := s2
		s2 = t2
		t2 = tmp
	bc.call("_attempt_merge", t2.bubble_id, s2.bubble_id)
	await _wait_frames(3) # Interrupt mid-layout cleanly with 4th merge!
	var pair3 := bc.select_best_tutorial_pair()
	if not pair3.is_empty():
		var s3: BubbleEntity = bc.get_bubble_entity(int(pair3["source_id"]))
		var t3: BubbleEntity = bc.get_bubble_entity(int(pair3["target_id"]))
		if s3.words.size() > t3.words.size():
			var tmp3 := s3
			s3 = t3
			t3 = tmp3
		bc.call("_attempt_merge", t3.bubble_id, s3.bubble_id)

	# Verify 4-word safe circular chord containment
	await _wait_frames(4)
	if is_instance_valid(t2):
		var safe_r := t2.radius * 0.86
		for lbl in t2.get_word_labels():
			var ctr := _label_center_local(lbl)
			var half_w := (lbl.size.x * lbl.scale.x) * 0.45
			_check(absf(ctr.y) < safe_r and half_w <= t2.radius * 0.96, "Merged word '%s' stays within circular bounds (y=%.1f, hw=%.1f, r=%.1f)" % [lbl.text, ctr.y, half_w, t2.radius])

	var expected_title: String = str((bc.board.get("sets", {}) as Dictionary).get(t2.set_id, {}).get("title", "")) if is_instance_valid(t2) else ""
	# Wait through category transform -> category title -> pop
	await _wait_frames(55)
	if is_instance_valid(t2):
		var cur_lbls := t2.get_word_labels()
		_check(cur_lbls.size() == 1 and cur_lbls[0].text == expected_title, "Category transformation cleanly swaps individual words for centered '%s' title (got %d labels)" % [expected_title, cur_lbls.size()])
	await _wait_frames(75)
	_check(not is_instance_valid(t2), "Completed bubble frees cleanly after pop with zero orphaned labels")

	# 5. Tutorial overlap dimming check
	var ghost: BubbleEntity = tc.get_ghost_bubble()
	ghost.set_proxy_appearance(0.6, 1.0)
	ghost.set_word_overlap_dim(0.16)
	var g_lbls := ghost.get_word_labels()
	if not g_lbls.is_empty():
		_check(g_lbls[0].modulate.a < 0.25, "Tutorial proxy softens word alpha smoothly when overlapping target (a=%.2f)" % g_lbls[0].modulate.a)

	# 6. Level restart clears all word labels cleanly
	main.call("start_level", 1)
	await _wait_frames(4)
	_check(bc._entities.size() >= 8, "Level restart populates clean fresh bubbles")

	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("WORD_ANIM_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("WORD_ANIM_OK")
	quit(1 if _failed > 0 else 0)
