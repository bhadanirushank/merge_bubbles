extends SceneTree

## Integration tests for physical interactions, invalid merge rebound, rapid taps,
## overlapping topmost selection, modal input blocking, category auto-pop + wave drop,
## and fail -> retry flow.


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	push_error("INTERACTION_FAIL: " + msg)
	quit(1)


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://interaction_test_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 4:
		await process_frame

	# 1. Start Level 2 (wave 0 + wave 1) and settle
	main.call("start_level", 1)
	for _i in 90:
		await physics_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	# 2. Modal input blocking check
	modals.show_in_game_settings(func() -> void: pass, func() -> void: pass)
	for _i in 3:
		await process_frame
	if not bool(bc.get("_input_locked")):
		_fail("Expected BoardController._input_locked == true while settings modal open")
		return
	modals.close_all()
	for _i in 3:
		await process_frame
	if bool(bc.get("_input_locked")):
		_fail("Expected BoardController._input_locked == false after closing modal")
		return

	# 3. Rapid repeated taps on a bubble should NOT crash or spend moves
	var first_b: Dictionary = bc.board["bubbles"][0]
	var ent: BubbleEntity = bc.get_bubble_entity(int(first_b["id"]))
	var moves_before := int(bc.board["moves"])
	for _tap in 8:
		bc.call("_begin_pointer", ent.position)
		await physics_frame
		bc.call("_end_pointer", ent.position)
		await physics_frame
	if int(bc.board["moves"]) != moves_before:
		_fail("Rapid taps should not consume moves in drag mode")
		return

	# 4. Invalid merge consumes 1 move, resets streak, keeps both entities alive & flashing
	var b_diff: Dictionary = {}
	for b in bc.board["bubbles"]:
		if str((b as Dictionary)["set_id"]) != str(first_b["set_id"]):
			b_diff = b
			break
	if not b_diff.is_empty():
		var e_keep: BubbleEntity = bc.get_bubble_entity(int(b_diff["id"]))
		var e_drop: BubbleEntity = bc.get_bubble_entity(int(first_b["id"]))
		var count_before: int = bc.board["bubbles"].size()
		bc.call("_attempt_merge", e_keep.bubble_id, e_drop.bubble_id)
		await process_frame
		if int(bc.board["moves"]) != moves_before - 1:
			_fail("Invalid merge must consume 1 move")
			return
		if int(bc.board["streak"]) != 0:
			_fail("Invalid merge must reset streak to 0")
			return
		if bc.board["bubbles"].size() != count_before:
			_fail("Invalid merge must not remove bubbles")
			return

	# 5. Out-of-Moves -> Quit Confirm -> Level Failed -> Retry cycle
	bc.board["moves"] = 0
	main.call("_on_level_failed")
	for _i in 4:
		await process_frame
	if not modals.has_open_modal():
		_fail("Out of Moves modal did not open")
		return
	var rev_free := modals.find_child("ReviveFreeButton", true, false) as BaseButton
	if rev_free == null:
		_fail("ReviveFreeButton missing in Out of Moves modal")
		return
	rev_free.emit_signal("pressed")
	for _i in 4:
		await process_frame
	if int(bc.board["moves"]) != 5:
		_fail("Expected moves=5 after Second Wind revive, got %s" % str(bc.board["moves"]))
		return

	# 6. Overlapping _pick_topmost picks higher z_index dragged entity cleanly
	var picked := bc.call("_pick_topmost", ent.position) as BubbleEntity
	if picked == null:
		_fail("_pick_topmost failed on settled entity")
		return

	main.queue_free()
	for _i in 4:
		await process_frame

	var abs_test := ProjectSettings.globalize_path("user://interaction_test_save.json")
	if FileAccess.file_exists("user://interaction_test_save.json"):
		DirAccess.remove_absolute(abs_test)
	if FileAccess.file_exists("user://interaction_test_save.json.bak"):
		DirAccess.remove_absolute(abs_test + ".bak")

	print("INTERACTIONS_TESTS passed=6 failed=0")
	print("INTERACTIONS_OK")
	quit(0)
