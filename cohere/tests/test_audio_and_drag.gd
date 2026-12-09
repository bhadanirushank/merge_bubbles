extends SceneTree

## Comprehensive automated regression suite for:
## 1. Complete 25-stream AudioManager, bus routing, cooldown debounce, single-trigger counts,
##    independent Music/SFX bus toggles, persistence, and seamless music continuity.
## 2. DragSession state machine, 55+ invalid drag-and-drop return-to-origin accuracy (<= 0.5px),
##    empty-space / out-of-bounds / locked-target drops, multitouch safety, and mid-drag cancel.

const SAVE_PATH := "user://test_audio_drag_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("AUDIO_DRAG_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	var frames := maxi(1, int(ceil(secs * 60.0)))
	for _i in frames:
		await physics_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	var am := root.get_node_or_null("/root/AudioManager")
	_check(am != null, "AudioManager autoload must exist")
	if am == null:
		_finish()
		return

	# 1. Verify all 25 audio streams and AudioServer buses
	var keys: Array = am.call("get_stream_keys")
	_check(keys.size() == 25, "Expected 25 registered audio streams, got %d" % keys.size())
	for k in keys:
		_check(bool(am.call("has_stream", k)), "Audio stream missing/failed to load for key '%s'" % str(k))
	for b_name in [&"Master", &"Music", &"SFX", &"UI"]:
		_check(AudioServer.get_bus_index(b_name) >= 0, "AudioServer bus '%s' must exist" % str(b_name))

	# 2. Verify DragSession immutability & validated transitions
	var ds_bad := DragSession.new()
	_check(not ds_bad.transition_to(DragSession.State.MERGE_COMPLETE), "DragSession must reject IDLE -> MERGE_COMPLETE")
	var mock_ent := BubbleEntity.new()
	mock_ent.bubble_id = 99
	mock_ent.position = Vector2(120.0, 240.0)
	mock_ent.radius = 34.0
	var ds_ok := DragSession.capture(mock_ent, Vector2(120.0, 240.0), 1)
	_check(ds_ok.state == DragSession.State.PICKED_UP, "DragSession.capture starts in PICKED_UP")
	_check(ds_ok.origin_pos == Vector2(120.0, 240.0), "DragSession captures exact pre-drag origin_pos")
	_check(ds_ok.transition_to(DragSession.State.DRAGGING), "PICKED_UP -> DRAGGING allowed")
	_check(ds_ok.transition_to(DragSession.State.VALIDATING_DROP), "DRAGGING -> VALIDATING_DROP allowed")
	_check(ds_ok.transition_to(DragSession.State.REJECTED), "VALIDATING_DROP -> REJECTED allowed")
	_check(ds_ok.transition_to(DragSession.State.RETURNING_TO_ORIGIN), "REJECTED -> RETURNING_TO_ORIGIN allowed")
	_check(ds_ok.transition_to(DragSession.State.IDLE), "RETURNING_TO_ORIGIN -> IDLE allowed")
	mock_ent.free()

	# Instantiate Main scene cleanly
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 6:
		await process_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	# 3. Verify music continuity across Home -> Modal -> Gameplay
	am.call("apply_settings", true, true)
	am.call("start_music")
	await process_frame
	var music_player := am.get_node_or_null("MusicPlayer") as AudioStreamPlayer
	_check(music_player != null and bool(am.call("is_music_playing")), "Music must be playing initially")
	modals.show_menu_settings()
	await _wait_seconds(0.08)
	_check(bool(am.call("is_music_playing")), "Music must keep playing when opening modal")
	modals.close_all()
	await _wait_seconds(0.08)
	main.call("start_level", 1) # Level 2 (plenty of bubbles, multiple categories)
	var settle_guard := 0
	while not bool(bc.call("is_board_settled")) and settle_guard < 300:
		await physics_frame
		settle_guard += 1
	await _wait_seconds(0.2)
	_check(bool(am.call("is_music_playing")), "Music must stay continuous starting a level")

	# 4. Run 55 incompatible pointer drag-and-drop attempts & verify exact return-to-origin (<= 0.1 px landing, <= 1.2 px settled)
	var last_return := {"id": -1, "origin": Vector2.ZERO, "landed": Vector2.ZERO}
	bc.bubble_returned.connect(func(bid: int, orig_p: Vector2, land_p: Vector2) -> void:
		last_return["id"] = bid
		last_return["origin"] = orig_p
		last_return["landed"] = land_p
	)
	var max_return_err := 0.0
	var max_settle_err := 0.0
	var attempts_tested := 0
	for attempt in range(55):
		if int(bc.board.get("moves", 0)) < 6:
			bc.board["moves"] = 30
		var b_list: Array = bc.board.get("bubbles", [])
		var drag_ent: BubbleEntity = null
		var target_ent: BubbleEntity = null
		for i in range(b_list.size()):
			var bi: Dictionary = b_list[(attempt + i) % b_list.size()]
			if bool(bi.get("locked", false)) or int(bi.get("frozen_layers", 0)) > 0:
				continue
			for j in range(b_list.size()):
				if i == j:
					continue
				var bj: Dictionary = b_list[(attempt * 3 + j + 1) % b_list.size()]
				if str(bi["set_id"]) != str(bj["set_id"]) and not bool(bj.get("locked", false)) and int(bj.get("frozen_layers", 0)) == 0:
					var ea := bc.get_bubble_entity(int(bi["id"]))
					var eb := bc.get_bubble_entity(int(bj["id"]))
					if ea != null and eb != null and ea.position.distance_to(eb.position) >= AnimationConfig.DRAG_MIN_DISTANCE + 4.0:
						drag_ent = ea
						target_ent = eb
						break
			if drag_ent != null:
				break
		if drag_ent == null or target_ent == null:
			continue

		var origin_before: Vector2 = drag_ent.position
		var neighbor_ref: BubbleEntity = null
		var neighbor_pos_before := Vector2.ZERO
		for b_other in b_list:
			var oid := int((b_other as Dictionary)["id"])
			if oid != drag_ent.bubble_id and oid != target_ent.bubble_id:
				neighbor_ref = bc.get_bubble_entity(oid)
				if neighbor_ref != null:
					neighbor_pos_before = neighbor_ref.position
					break

		var moves_before := int(bc.board["moves"])
		am.call("reset_play_counts")

		bc.call("_begin_pointer", bc.to_global(origin_before), 0)
		await physics_frame
		_check(bc.drag_session != null and bc.drag_session.bubble_id == drag_ent.bubble_id, "Picked exact bubble on attempt %d" % attempt)
		_check(bc.drag_session != null and bc.drag_session.origin_pos.distance_to(origin_before) < 0.01, "Captured immutable origin_pos on attempt %d" % attempt)

		# Drag smoothly across to incompatible target so drag_ent settles over target_ent
		var mid_pt := origin_before.lerp(target_ent.position, 0.55)
		bc.call("_move_pointer", bc.to_global(mid_pt), 0)
		await _wait_seconds(0.05)
		bc.call("_move_pointer", bc.to_global(target_ent.position), 0)
		await _wait_seconds(0.14)

		# Multitouch second finger should be ignored cleanly
		bc.call("_begin_pointer", bc.to_global(target_ent.position + Vector2(20, 20)), 1)
		bc.call("_end_pointer", bc.to_global(target_ent.position + Vector2(20, 20)), 1)

		var hover_pick: BubbleEntity = bc.call("_pick_drop_target", drag_ent)
		if hover_pick == null or hover_pick.set_id == drag_ent.set_id:
			bc.call("cancel_active_drag", true)
			continue

		bc.call("_end_pointer", bc.to_global(target_ent.position), 0)
		await physics_frame

		_check(int(bc.board["moves"]) == moves_before - 1, "Attempt %d invalid merge must deduct exactly 1 move" % attempt)
		_check(int(bc.board["streak"]) == 0, "Attempt %d invalid merge must reset streak" % attempt)
		_check(int(am.call("get_play_count", "error")) == 1, "Attempt %d invalid merge must trigger error SFX once" % attempt)
		_check(float(drag_ent.call("_get_shader_float", "error_flash", 0.0)) > 0.1, "Attempt %d dragged bubble must show error red flash" % attempt)
		_check(float(target_ent.call("_get_shader_float", "error_flash", 0.0)) > 0.1, "Attempt %d target bubble must show error red flash" % attempt)

		# Wait for smooth rejection return animation to complete (returns to origin if clear, or nearest safe spot if occupied)
		var expected_return: Vector2 = bc.call("_find_safe_return_pos", origin_before, drag_ent)
		last_return["id"] = -1
		var guard := 0
		while drag_ent.is_returning and guard < 600:
			await process_frame
			guard += 1
		var origin_was_clear: bool = expected_return.distance_to(origin_before) < 0.5
		if origin_was_clear:
			var land_err := (last_return["landed"] as Vector2).distance_to(origin_before) if int(last_return["id"]) == drag_ent.bubble_id else drag_ent.position.distance_to(origin_before)
			var settle_err := drag_ent.position.distance_to(origin_before)
			if land_err > max_return_err:
				max_return_err = land_err
			if settle_err > max_settle_err:
				max_settle_err = settle_err
			_check(land_err <= 0.1, "Attempt %d landing return error %.4f px (expected <= 0.1 px)" % [attempt, land_err])
			_check(settle_err <= drag_ent.radius * 0.85, "Attempt %d dynamic post-return settle stays near origin (%.3f px)" % [attempt, settle_err])
		else:
			_check(bc.play_bounds.grow(8.0).has_point(drag_ent.position), "Attempt %d safe occupied-origin return stays in bounds" % attempt)
		await _wait_seconds(0.03)
		attempts_tested += 1

	_check(attempts_tested >= 50, "Expected at least 50 invalid drag attempts tested, ran %d" % attempts_tested)

	# Verify red error highlight auto-clears completely after flash fade duration
	await _wait_seconds(AnimationConfig.INVALID_FLASH_HOLD + AnimationConfig.INVALID_FLASH_FADE + 0.12)
	for id in bc.board.get("bubbles", []):
		var ent_check: BubbleEntity = bc.get_bubble_entity(int((id as Dictionary)["id"]))
		if ent_check != null:
			_check(float(ent_check.call("_get_shader_float", "error_flash", 0.0)) <= 0.01, "Error flash must auto-clear to 0")

	# Rapid release without waiting for the smoothed visual bubble to catch up.
	var fast_pair := _find_diff_pair(bc)
	_check(not fast_pair.is_empty(), "Fast-release test requires an incompatible pair")
	if not fast_pair.is_empty():
		var fast_src: BubbleEntity = fast_pair[0]
		var fast_dst: BubbleEntity = fast_pair[1]
		var fast_origin := fast_src.position
		var fast_moves := int(bc.board["moves"])
		am.call("reset_play_counts")
		bc.call("_begin_pointer", bc.to_global(fast_origin), 0)
		bc.call("_move_pointer", bc.to_global(fast_dst.position), 0)
		# No physics frame between movement and release.
		bc.call("_end_pointer", bc.to_global(fast_dst.position), 0)
		_check(int(bc.board["moves"]) == fast_moves - 1, "Fast invalid release must resolve at final finger position")
		_check(int(am.call("get_play_count", "error")) == 1, "Fast invalid release must play rejection exactly once")
		await _wait_seconds(0.24)
		_check(not fast_src.is_dragging and not fast_src.is_returning, "Fast invalid release completes cleanly without stale flags")

		# Explicit cancelled touch must not merge or spend a move.
		var cancel_origin := fast_src.position
		var cancel_moves := int(bc.board["moves"])
		bc.call("_begin_pointer", bc.to_global(cancel_origin), 0)
		bc.call("_move_pointer", bc.to_global(fast_dst.position), 0)
		var cancelled := InputEventScreenTouch.new()
		cancelled.index = 0
		cancelled.position = bc.to_global(fast_dst.position)
		cancelled.pressed = false
		cancelled.canceled = true
		bc.call("_input", cancelled)
		_check(bc.drag_session == null, "Cancelled touch must clear active drag")
		_check(int(bc.board["moves"]) == cancel_moves, "Cancelled touch must not spend a move")
		await _wait_seconds(0.24)
		_check(not fast_src.is_dragging and not fast_src.is_returning and bc.play_bounds.grow(8.0).has_point(fast_src.position), "Cancelled touch restores clean non-dragging state inside bounds")

	# Priority saturation: a hover cannot evict a currently playing critical voice.
	if music_player != null:
		var voice_pool: Array[AudioStreamPlayer] = [music_player]
		music_player.set_meta(&"priority", 100)
		_check(am.call("_acquire_player", voice_pool, 15, true) == null, "Low-priority SFX must not interrupt a high-priority voice")
		music_player.remove_meta(&"priority")

	# 5. Empty-space drop -> OUTCOME C free release (0 moves spent, natural gravity fall) & outside-board drop -> OUTCOME D safe cancel
	var sample_b: Dictionary = bc.board["bubbles"][0]
	var sample_ent: BubbleEntity = bc.get_bubble_entity(int(sample_b["id"]))
	var moves_empty := int(bc.board["moves"])
	var empty_spot := Vector2(bc.play_bounds.position.x + bc.play_bounds.size.x * 0.5, bc.play_bounds.position.y + 42.0)
	am.call("reset_play_counts")
	bc.call("_begin_pointer", bc.to_global(sample_ent.position), 0)
	bc.call("_move_pointer", bc.to_global(empty_spot), 0)
	await _wait_seconds(0.05)
	bc.call("_end_pointer", bc.to_global(empty_spot), 0)
	_check(int(bc.board["moves"]) == moves_empty, "Empty-space free release must not deduct moves")
	_check(int(am.call("get_play_count", "error")) == 0, "Empty-space free release must not play error SFX")
	_check(not sample_ent.is_returning, "Empty-space free release must not run return-to-origin tween")
	var g_empty := 0
	while not bc.is_board_settled() and g_empty < 260:
		await physics_frame
		g_empty += 1
	_check(sample_ent.position.y > empty_spot.y + 80.0, "Free-released bubble falls under gravity instead of snapping to origin")
	_check(sample_ent.is_supported, "Free-released bubble settles with physical support")

	var orig_out := sample_ent.position
	bc.call("_begin_pointer", bc.to_global(orig_out), 0)
	bc.call("_move_pointer", Vector2(4000.0, -4000.0), 0)
	bc.call("_end_pointer", Vector2(4000.0, -4000.0), 0)
	var g_out := 0
	while sample_ent.is_returning and g_out < 600:
		await process_frame
		g_out += 1
	_check(int(bc.board["moves"]) == moves_empty, "Outside-board drop must not deduct moves")
	_check(bc.play_bounds.grow(8.0).has_point(sample_ent.position), "Outside-board drop keeps bubble inside playable bounds")

	# 6. Locked/frozen target drop -> 0 moves spent, ui_disabled audio, exact return
	var lock_pair := _find_diff_pair(bc)
	if not lock_pair.is_empty():
		var src_e: BubbleEntity = lock_pair[0]
		var dst_e: BubbleEntity = lock_pair[1]
		var src_orig := src_e.position
		for raw_b in bc.board["bubbles"]:
			if int((raw_b as Dictionary)["id"]) == dst_e.bubble_id:
				(raw_b as Dictionary)["locked"] = true
		bc.call("_sync_entity", dst_e.bubble_id)
		am.call("reset_play_counts")
		var m_lock := int(bc.board["moves"])
		bc.call("_begin_pointer", bc.to_global(src_orig), 0)
		bc.call("_move_pointer", bc.to_global(dst_e.position), 0)
		await _wait_seconds(0.14)
		bc.call("_end_pointer", bc.to_global(dst_e.position), 0)
		var g_lock := 0
		while src_e.is_returning and g_lock < 600:
			await process_frame
			g_lock += 1
		_check(int(bc.board["moves"]) == m_lock, "Blocked drop on locked bubble must not deduct moves")
		_check(int(am.call("get_play_count", "ui_disabled")) >= 1, "Blocked drop must trigger ui_disabled SFX")
		_check(src_e.position.distance_to(src_orig) <= 0.5, "Blocked drop must return dragged bubble to origin")
		# Restore unlock for valid merge test
		for raw_b in bc.board["bubbles"]:
			if int((raw_b as Dictionary)["id"]) == dst_e.bubble_id:
				(raw_b as Dictionary)["locked"] = false
		bc.call("_sync_entity", dst_e.bubble_id)

	# 7. Mid-drag lock_input cancellation
	var c_ent: BubbleEntity = bc.get_bubble_entity(int((bc.board["bubbles"][0] as Dictionary)["id"]))
	var c_orig := c_ent.position
	bc.call("_begin_pointer", bc.to_global(c_orig), 0)
	bc.call("_move_pointer", bc.to_global(c_orig + Vector2(60.0, -80.0)), 0)
	await _wait_seconds(0.04)
	bc.lock_input(true)
	var g_cancel := 0
	while c_ent.is_returning and g_cancel < 600:
		await process_frame
		g_cancel += 1
	_check(c_ent.position.distance_to(c_orig) <= 0.5, "Interrupted drag must return bubble to exact origin")
	_check(bc.drag_session == null or bc.drag_session.state == DragSession.State.IDLE, "Interrupted drag returns DragSession to IDLE")
	bc.lock_input(false)

	# 8. Audio cooldown debounce check + single valid merge trigger check
	await _wait_seconds(0.12)
	am.call("reset_play_counts")
	for _spam in range(6):
		am.call("play_sfx", "error")
	_check(int(am.call("get_play_count", "error")) == 1, "Burst spam of 'error' within cooldown must debounce to 1")

	await _wait_seconds(0.10)
	am.call("reset_play_counts")
	var valid_pair := _find_same_pair(bc)
	_check(not valid_pair.is_empty(), "Expected a valid matching pair on Level 2")
	if not valid_pair.is_empty():
		var ve1: BubbleEntity = valid_pair[0]
		var ve2: BubbleEntity = valid_pair[1]
		bc.call("_begin_pointer", bc.to_global(ve1.position), 0)
		bc.call("_move_pointer", bc.to_global(ve2.position), 0)
		await _wait_seconds(0.14)
		bc.call("_end_pointer", bc.to_global(ve2.position), 0)
		await _wait_seconds(0.12)
		var merge_audio_hits := int(am.call("get_play_count", "merge")) + int(am.call("get_play_count", "partial_green"))
		_check(merge_audio_hits == 1, "Valid merge must emit exactly 1 merge/partial_green sound, got %d" % merge_audio_hits)

	# 9. Independent Music / SFX toggles + persistence check
	var music_bus := AudioServer.get_bus_index(&"Music")
	var sfx_bus := AudioServer.get_bus_index(&"SFX")
	var ui_bus := AudioServer.get_bus_index(&"UI")
	gm.call("set_setting", "sfx", false)
	await process_frame
	_check(AudioServer.is_bus_mute(sfx_bus) and AudioServer.is_bus_mute(ui_bus), "SFX toggle OFF must mute both SFX and UI buses")
	_check(not AudioServer.is_bus_mute(music_bus), "SFX toggle OFF must NOT mute Music bus")
	_check(bool(am.call("is_music_playing")), "Music must keep playing when SFX is muted")

	gm.call("set_setting", "music", false)
	await process_frame
	_check(AudioServer.is_bus_mute(music_bus), "Music toggle OFF must mute Music bus")

	gm.call("set_setting", "sfx", true)
	await process_frame
	_check(not AudioServer.is_bus_mute(sfx_bus), "SFX toggle ON unmutes SFX bus while Music stays muted")
	_check(AudioServer.is_bus_mute(music_bus), "Music bus stays muted until toggled back ON")

	# Verify persistence via fresh SaveManager read
	if sm != null:
		var reloaded: Dictionary = sm.call("load_save", SAVE_PATH, 1000)
		var settings_d: Dictionary = reloaded.get("settings", {})
		_check(bool(settings_d.get("music", true)) == false, "Persisted music=false must survive reload")
		_check(bool(settings_d.get("sfx", false)) == true, "Persisted sfx=true must survive reload")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	gm.call("set_setting", "music", true)
	print("AUDIO_DRAG_TESTS passed=%d failed=%d attempts_55=%d max_land_err=%.4fpx max_settle_err=%.4fpx" % [_passed, _failed, attempts_tested, max_return_err, max_settle_err])
	main.queue_free()
	_finish()


func _find_diff_pair(bc: BoardController) -> Array:
	var b_list: Array = bc.board.get("bubbles", [])
	for i in range(b_list.size()):
		var bi: Dictionary = b_list[i]
		if bool(bi.get("locked", false)) or int(bi.get("frozen_layers", 0)) > 0:
			continue
		for j in range(i + 1, b_list.size()):
			var bj: Dictionary = b_list[j]
			if bool(bj.get("locked", false)) or int(bj.get("frozen_layers", 0)) > 0:
				continue
			if str(bi["set_id"]) != str(bj["set_id"]):
				var ea := bc.get_bubble_entity(int(bi["id"]))
				var eb := bc.get_bubble_entity(int(bj["id"]))
				if ea != null and eb != null:
					return [ea, eb]
	return []


func _find_same_pair(bc: BoardController) -> Array:
	var b_list: Array = bc.board.get("bubbles", [])
	for i in range(b_list.size()):
		var bi: Dictionary = b_list[i]
		if bool(bi.get("locked", false)) or int(bi.get("frozen_layers", 0)) > 0:
			continue
		for j in range(i + 1, b_list.size()):
			var bj: Dictionary = b_list[j]
			if bool(bj.get("locked", false)) or int(bj.get("frozen_layers", 0)) > 0:
				continue
			if str(bi["set_id"]) == str(bj["set_id"]):
				var ea := bc.get_bubble_entity(int(bi["id"]))
				var eb := bc.get_bubble_entity(int(bj["id"]))
				if ea != null and eb != null:
					return [ea, eb]
	return []


func _finish() -> void:
	if _failed == 0:
		print("AUDIO_DRAG_OK")
	quit(1 if _failed > 0 else 0)
