extends SceneTree

## End-to-end headless smoke test covering Splash -> Home -> Level 1 tutorial drag merge ->
## Modals -> Level 3 Link Booster swoop -> clean exit.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://smoke_test_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	if gm != null:
		var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Failed to load res://scenes/main.tscn")
		quit(1)
		return

	var main := packed.instantiate()
	root.add_child(main)
	for _i in 4:
		await process_frame

	if str(main.get("current_screen")) != "splash":
		push_error("Expected splash screen on boot")
		quit(1)
		return

	main.call("show_home")
	for _i in 3:
		await process_frame
	if str(main.get("current_screen")) != "home":
		push_error("Expected home screen after splash")
		quit(1)
		return

	# Start Level 1 and let wave settle onto floor
	main.call("start_level", 0)
	for _i in 85:
		await physics_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	if bc == null or int(bc.board.get("bubbles", []).size()) < 4:
		push_error("Level 1 failed to spawn initial wave")
		quit(1)
		return

	if str(bc.board.get("tutorial_id", "")) != "first_merge":
		push_error("Expected first_merge tutorial_id on Level 1")
		quit(1)
		return

	# Perform first tutorial drag-and-drop merge using matching pair
	var moves_before := int(bc.board.get("moves", 0))
	var pair: Dictionary = bc.select_best_tutorial_pair()
	if pair.is_empty():
		push_error("Could not find matching pair positions on Level 1")
		quit(1)
		return

	var src_pos: Vector2 = pair["source_pos"]
	var dst_id: int = int(pair["target_id"])
	var dst_ent: BubbleEntity = bc.get_bubble_entity(dst_id)
	var fallback_dst: Vector2 = pair["target_pos"]
	bc.call("_begin_pointer", src_pos)
	for step in 16:
		var target_pos: Vector2 = dst_ent.global_position if is_instance_valid(dst_ent) else fallback_dst
		var t: float = float(step + 1) / 16.0
		bc.call("_move_pointer", src_pos.lerp(target_pos, t))
		await physics_frame
	for _hold in 6:
		await physics_frame
	var final_dst: Vector2 = dst_ent.global_position if is_instance_valid(dst_ent) else fallback_dst
	bc.call("_end_pointer", final_dst)
	for _i in 10:
		await process_frame

	if int(bc.board.get("moves", 0)) != moves_before - 1:
		push_error("Expected moves=%d after first valid merge, got %s" % [moves_before - 1, str(bc.board.get("moves"))])
		quit(1)
		return

	if int(bc.board.get("merges_count", 0)) != 1:
		push_error("Expected merges_count=1 after valid merge")
		quit(1)
		return

	# Verify modals open/close & lock board
	var modals: Modals = main.get_node("UILayer/Modals") as Modals
	modals.show_in_game_settings(func() -> void: modals.show_themes_modal(), func() -> void: pass)
	for _i in 3:
		await process_frame
	if not modals.has_open_modal():
		push_error("Expected open settings modal")
		quit(1)
		return
	modals.close_all()
	for _i in 2:
		await process_frame

	# Start Level 4 -> assert subcategories intro modal opens, dismiss it, then test Link booster swoop
	main.call("start_level", 3)
	for _i in 10:
		await process_frame
	if not modals.has_open_modal():
		push_error("Expected subcategories intro modal on first entry to Level 4")
		quit(1)
		return
	modals.close_all()
	for _i in 10:
		await physics_frame
	var link_ok: bool = await bc.execute_booster_link()
	if not link_ok:
		push_error("Expected Link booster to succeed on Level 4")
		quit(1)
		return
	for _i in 6:
		await process_frame

	# Verify level win flow opens PERFECT! modal cleanly
	main.call("_on_level_won", 50)
	for _i in 4:
		await process_frame
	if not modals.has_open_modal():
		push_error("Expected win modal after level_won")
		quit(1)
		return
	modals.close_all()
	for _i in 3:
		await process_frame

	main.queue_free()
	for _i in 3:
		await process_frame

	var abs_test := ProjectSettings.globalize_path("user://smoke_test_save.json")
	if FileAccess.file_exists("user://smoke_test_save.json"):
		DirAccess.remove_absolute(abs_test)
	if FileAccess.file_exists("user://smoke_test_save.json.bak"):
		DirAccess.remove_absolute(abs_test + ".bak")

	print("SMOKE_OK")
	quit(0)
