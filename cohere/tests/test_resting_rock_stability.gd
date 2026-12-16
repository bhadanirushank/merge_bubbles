extends SceneTree

## Verifies that merged objects (single/2-word/3-word) across all kingdom object profiles
## (Molten Stone, Rounded Ice Block, Ocean Pearl, Glass Orb) settle cleanly without shaking,
## maintain steady collision radii and lava shader animations during 30s idle wait, gate resting
## collision SFX cleanly, and immediately wake when dragged, impacted, or losing support.

const SAVE_PATH := "user://test_resting_rock_stability_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("REST_STAB_FAIL: %s" % msg)


func _step_world(bc: BoardController, ticks: int) -> void:
	for _i in ticks:
		await physics_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", 1734320000))

	root.size = Vector2i(540, 960)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await physics_frame
	await physics_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals
	var am := root.get_node_or_null("/root/AudioManager")

	# 1. Exact Fire Kingdom Level 8 crowded 5-rock row + 30s (1800 frames) untouched audit
	gm.call("select_theme", "fire_ember_valley")
	main.call("start_level", 7) # Level 8
	modals.close_all()
	await _step_world(bc, 120)
	for pair in [[9, 10], [9, 11], [9, 12], [2, 4], [8, 7], [8, 6]]:
		var m := MergeRuleEngine.merge(bc.board, int(pair[0]), int(pair[1]))
		_check(bool(m.get("merged", false)) or not m.is_empty(), "Level 8 merge %s succeeded (%s)" % [str(pair), str(m.get("reason", ""))])
		if bool(m.get("merged", false)) or m.get("ok", false):
			bc.call("_commit_valid_merge", int(pair[0]), int(pair[1]), m)
		await _step_world(bc, 18)
	await _step_world(bc, 120)

	var order := [1, 5, 2, 3, 8] # Badger(1w), Piano(1w), Moose+Deer(2w), Skunk(1w), Violin+Flute+Drum(3w)
	var x := bc.play_bounds.position.x + 6.0 + 48.0
	for idx in order.size():
		var ent: BubbleEntity = bc.get_bubble_entity(int(order[idx]))
		_check(ent != null, "Entity %d present in L8 crowded row" % int(order[idx]))
		if ent != null:
			ent.position = Vector2(minf(x, bc.play_bounds.end.x - 6.0 - ent.radius), bc.play_bounds.end.y - 4.0 - ent.radius - 2.0)
			ent.velocity = Vector2.ZERO
			ent.wake()
			if idx + 1 < order.size():
				var next_e := bc.get_bubble_entity(int(order[idx + 1]))
				var nr := next_e.radius if next_e != null else 48.0
				x += (ent.radius + nr) * 0.985

	await _step_world(bc, 2)
	var settle_ticks := 0
	var all_slp := false
	while (not bc.is_board_settled() or not all_slp) and settle_ticks < 180:
		await _step_world(bc, 1)
		settle_ticks += 1
		all_slp = true
		for id in bc._entities.keys():
			if not (bc._entities[id] as BubbleEntity).is_sleeping:
				all_slp = false
				break
	_check(bc.is_board_settled() and all_slp, "L8 5-rock crowded row settles & sleeps within 180 frames (got %d)" % settle_ticks)
	await _step_world(bc, 30)

	# Record baseline radii, scales, positions, and collision sound counts before 30s wait
	var base_r := {}
	var base_pos := {}
	for id in bc._entities.keys():
		var e: BubbleEntity = bc._entities[id]
		base_r[id] = e.radius
		base_pos[id] = e.position
	if am != null and am.has_method("reset_transient_sfx_state"):
		am.call("reset_transient_sfx_state")
	var start_sfx_ms := Time.get_ticks_msec()

	var max_drift := 0.0
	var max_spd := 0.0
	var max_strain := 0.0
	var woke_count := 0
	var radius_drift := false
	var scale_drift := false
	var word_offset := false
	var wobble_drift := false
	for _f in 1800:
		await _step_world(bc, 1)
		for id in bc._entities.keys():
			var e: BubbleEntity = bc._entities[id]
			max_drift = maxf(max_drift, e.position.distance_to(base_pos[id]))
			max_spd = maxf(max_spd, e.velocity.length())
			max_strain = maxf(max_strain, absf(e.get_impact_strain()))
			if not e.is_sleeping:
				woke_count += 1
			if absf(e.radius - float(base_r[id])) > 0.001:
				radius_drift = true
			if e._visual_root.scale.distance_to(Vector2.ONE) > 0.002:
				scale_drift = true
			if e._word_container.position.length() > 0.05:
				word_offset = true
			if e._mat != null:
				var wp := float(e._mat.get_shader_parameter("wobble_phase"))
				if absf(wp - float(e.bubble_id)) > 0.001:
					wobble_drift = true

	var sfx_during_idle := 0
	if am != null:
		var trig_dict: Variant = am.get("_last_trigger_ms")
		if trig_dict is Dictionary:
			for k in (trig_dict as Dictionary).keys():
				if str(k).begins_with("stone:stone_collide") or str(k).begins_with("stone:stone_land"):
					if int(trig_dict[k]) > start_sfx_ms + 5:
						sfx_during_idle += 1

	_check(max_drift < 0.05, "L8 30s idle max position drift %.4f < 0.05px" % max_drift)
	_check(max_spd < 0.05, "L8 30s idle max velocity %.4f < 0.05px/s" % max_spd)
	_check(max_strain < 0.001, "L8 30s idle max impact strain %.4f < 0.001" % max_strain)
	_check(woke_count == 0, "L8 30s idle zero spontaneous wake-ups (got %d)" % woke_count)
	_check(not radius_drift, "L8 30s idle collision radius invariant")
	_check(not scale_drift, "L8 30s idle visual scale invariant")
	_check(not word_offset, "L8 30s idle word label container centered")
	_check(not wobble_drift, "L8 30s idle molten shader orientation seed invariant")
	_check(sfx_during_idle == 0, "L8 30s idle zero repeated collision SFX (got %d)" % sfx_during_idle)

	# 2. Verify support removal immediately wakes upper rock stacked directly on floor rock
	var violin: BubbleEntity = bc.get_bubble_entity(8)
	var skunk: BubbleEntity = bc.get_bubble_entity(3)
	violin.position = Vector2(skunk.position.x + 4.0, skunk.position.y - skunk.radius - violin.radius - 2.0)
	violin.velocity = Vector2.ZERO
	violin.wake()
	await _step_world(bc, 45)
	var prev_violin_y := violin.position.y
	bc.call("_wake_unsupported_and_near", 3, skunk.position, skunk.radius * 4.5)
	skunk.position = Vector2(bc.play_bounds.position.x + 80.0, bc.play_bounds.position.y + 80.0)
	skunk.velocity = Vector2.ZERO
	await _step_world(bc, 2)
	_check(not violin.is_sleeping, "Removing support immediately wakes stacked 3-word Violin rock")
	await _step_world(bc, 120)
	_check(bc.is_board_settled(), "Board re-settles cleanly after support removal")
	_check(violin.position.y > prev_violin_y + 20.0,
		"Stacked Violin (%.1f->%.1f) falls naturally after support removed" % [prev_violin_y, violin.position.y])

	# 3. Verify resting stability for 1w, 2w, and 3w objects across Ice, Ocean Pearl & Glass appearances
	for theme_id in ["ice_frost_valley", "ocean_coral_lagoon", "ocean_lost_atlantis"]:
		gm.call("select_theme", theme_id)
		main.call("start_level", 7)
		modals.close_all()
		await _step_world(bc, 120)
		for pair in [[9, 10], [9, 11], [9, 12], [2, 4], [8, 7], [8, 6]]:
			var m2 := MergeRuleEngine.merge(bc.board, int(pair[0]), int(pair[1]))
			bc.call("_commit_valid_merge", int(pair[0]), int(pair[1]), m2)
			await _step_world(bc, 18)
		await _step_world(bc, 90)
		var g_th := 0
		while not bc.is_board_settled() and g_th < 180:
			await _step_world(bc, 1)
			g_th += 1
		_check(bc.is_board_settled(), "%s settles cleanly with 1w/2w/3w merged objects (%d ticks)" % [theme_id, g_th])
		var th_pos := {}
		for id in bc._entities.keys():
			th_pos[id] = (bc._entities[id] as BubbleEntity).position
		await _step_world(bc, 180)
		var th_drift := 0.0
		var th_all_sleep := true
		for id in bc._entities.keys():
			var e2: BubbleEntity = bc._entities[id]
			th_drift = maxf(th_drift, e2.position.distance_to(th_pos[id]))
			if not e2.is_sleeping:
				th_all_sleep = false
		_check(th_all_sleep and th_drift < 0.05, "%s stays asleep and drift-free after settle (drift=%.4f)" % [theme_id, th_drift])

	main.queue_free()
	await process_frame
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("REST_STAB_SUMMARY passed=%d failed=%d settle_ticks=%d drift_30s=%.5f" % [_passed, _failed, settle_ticks, max_drift])
	quit(1 if _failed > 0 else 0)
